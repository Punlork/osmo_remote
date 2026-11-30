import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/format.dart';
import '../../core/utils/strings.dart';
import '../../data/camera/camera_repository.dart';
import '../../data/dji/dji_protocol.dart';
import '../../data/location/location_repository.dart';
import '../../data/notification/notification_repository.dart';
import 'remote_contract.dart';
import 'remote_state.dart';

/// Pure Dart: no widgets. Talks to the view only through [RemoteView] and [state].
class RemotePresenterImpl extends ChangeNotifier implements RemotePresenter {
  RemotePresenterImpl(this._camera, this._location, this._notifications) {
    _subs = [
      _camera.statuses.listen(_onStatus),
      _camera.disconnects.listen((_) => _onDisconnect()),
      _notifications.buttonPresses.listen(_onButton),
    ];
  }

  final CameraRepository _camera;
  final LocationRepository _location;
  final NotificationRepository _notifications;
  late final List<StreamSubscription> _subs;
  RemoteView? _view;
  Timer? _gpsTimer;

  Phase _phase = Phase.idle;
  String _note = S.notConnected;
  CameraStatus? _status;
  String? _cameraId;
  bool _gpsOn = false, _locationOk = false, _warnedBattery = false, _warnedCard = false;
  String _lastNotification = '';

  @override
  RemoteState state = const RemoteState();

  @override
  void attachView(RemoteView view) => _view = view;

  @override
  void detachView() => _view = null;

  // ---- User actions ----
  @override
  Future<void> connect() => _work(() async {
    await _notifications.requestPermission();
    _locationOk = await _location.requestPermission();
    _step(S.searching);
    final id = await _camera.find();
    if (id == null) throw CameraException(CameraError.notFound);
    _cameraId = id;
    await _camera.attach(id, onStep: _onStep);
    _onReady();
  });

  @override
  Future<void> wake() => _work(() async {
    final id = _cameraId;
    if (id == null) throw CameraException(CameraError.nothingToWake);
    _step(S.waking);
    await _camera.wake(id);
    if (!_camera.isConnected) await _camera.attach(id, onStep: _onStep);
    _onReady();
  }, failNote: S.wakeFailed);

  @override
  Future<void> sleep() async {
    if (_blocked(whileRecording: S.stopToSleep)) return;
    await _guard(_camera.sleep);
    _goAsleep();
  }

  @override
  Future<void> toggleRecord() async {
    if (!_blocked()) await _guard(_camera.toggleRecord);
  }

  @override
  Future<void> quickSwitch() async {
    if (!_blocked(whileRecording: S.stopToChangeMode)) await _guard(_camera.quickSwitch);
  }

  @override
  Future<void> switchMode(int mode) async {
    if (!_blocked(whileRecording: S.stopToChangeMode)) await _guard(() => _camera.switchMode(mode));
  }

  /// True (and tells the user why) when the camera can't take this command right now.
  bool _blocked({String? whileRecording}) {
    final st = state;
    final why = switch (st.phase) {
      Phase.working => S.stillConnecting,
      Phase.asleep => S.wakeFirst,
      Phase.idle => S.connectFirst,
      Phase.ready => whileRecording != null && st.recording ? whileRecording : null,
    };
    if (why != null) _view?.showHint(why);
    return why != null;
  }

  // ---- Model events ----
  void _onStatus(CameraStatus s) {
    _status = s;
    if (s.powerMode == 3 && _phase == Phase.ready) return _goAsleep();
    if (s.battery <= 15 && !_warnedBattery) {
      _warnedBattery = true;
      _alert(CameraAlert(AlertKind.battery, S.batteryLowTitle, S.batteryLowBody(s.battery)));
    }
    if (s.remainSeconds < 600 && !_warnedCard) {
      _warnedCard = true;
      _alert(CameraAlert(AlertKind.card, S.cardLowTitle, S.cardLowBody(formatDuration(s.remainSeconds))));
    }
    _emit();
  }

  void _onDisconnect() {
    if (_phase == Phase.asleep || _phase == Phase.working) return; // sleep drops the link; _work reports failures
    final wasReady = _phase == Phase.ready;
    _stopGps();
    _phase = Phase.idle;
    _note = S.connectionLost;
    _status = null;
    if (wasReady) _alert(const CameraAlert(AlertKind.disconnected, S.disconnectedTitle, S.disconnectedBody));
    _emit();
  }

  void _onButton(String id) => switch (id) {
    'rec' => toggleRecord(),
    'sleep' => sleep(),
    'wake' => wake(),
    _ => null,
  };

  void _onStep(ConnectStep step) => _step(switch (step) {
    ConnectStep.connecting => S.connecting,
    ConnectStep.pairing => S.pairing,
  });

  // ---- State ----
  void _onReady() {
    _phase = Phase.ready;
    _warnedBattery = _warnedCard = false;
    _location.start();
    // DJI: push GPS at 10 Hz from connection on, not only while recording.
    _gpsTimer ??= Timer.periodic(const Duration(milliseconds: 100), (_) {
      final fix = _location.freshFix;
      if (fix != null) _guard(() => _camera.pushGps(fix));
      if (_gpsOn != (fix != null)) {
        _gpsOn = fix != null;
        _emit();
      }
    });
  }

  void _goAsleep() {
    _stopGps();
    _phase = Phase.asleep;
    _emit();
  }

  void _stopGps() {
    _gpsTimer?.cancel();
    _gpsTimer = null;
    _location.stop();
    _gpsOn = false;
  }

  void _step(String note) {
    _note = note;
    _emit(syncNotification: false);
  }

  RemoteState _build() {
    final s = _status;
    final ready = _phase == Phase.ready;
    final recording = ready && (s?.recording ?? false);
    final photo = s?.photo ?? false;
    return RemoteState(
      phase: _phase,
      statusLine: recording
          ? S.recording
          : switch (_phase) {
              Phase.ready => S.ready(s?.modeName ?? S.camera),
              Phase.asleep => S.asleep,
              Phase.working => S.connecting,
              Phase.idle => S.notConnected,
            },
      message: (_phase == Phase.idle || _phase == Phase.working) && _note != S.notConnected ? _note : null,
      recording: recording,
      photoMode: photo,
      gpsOn: _gpsOn,
      battery: s == null ? S.empty : '${s.battery}%',
      batteryLow: s != null && s.battery <= 15,
      cardLeft: s == null ? S.empty : formatDuration(s.remainSeconds),
      cardLow: s != null && s.remainSeconds < 600,
      videoFormat: s?.videoFormat.replaceAll('fps', '') ?? S.empty,
      keyLabel: recording ? formatClock(s!.recordSeconds) : (photo ? S.photo : S.rec),
      currentMode: s == null || s.userMode != 0 ? null : s.mode,
    );
  }

  /// Rebuilds [state], tells listeners, and mirrors it to the persistent notification.
  void _emit({bool syncNotification = true}) {
    state = _build();
    notifyListeners();
    if (syncNotification) _syncNotification();
  }

  // ---- Helpers ----
  void _alert(CameraAlert a) =>
      (_view?.isActive ?? false) ? _view!.showAlert(a) : _notifications.alert(a.kind.index + 1, a.title, a.body);

  Future<void> _work(Future<void> Function() job, {String? failNote}) async {
    if (_phase == Phase.working) return _view?.showHint(S.stillConnecting);
    _phase = Phase.working;
    _emit();
    try {
      await job();
    } catch (e) {
      _phase = Phase.idle;
      _status = null;
      _note = failNote ?? _errorText(e);
    }
    _emit();
  }

  static String _errorText(Object e) => e is CameraException
      ? switch (e.error) {
          CameraError.notFound => S.noCamera,
          CameraError.rejected => S.rejected,
          CameraError.nothingToWake => S.nothingToWake,
        }
      : S.connectFailed(e);

  Future<void> _guard(Future<void> Function() send) async {
    try {
      await send();
    } catch (_) {
      // A failed write means the link dropped; the disconnect event updates the screen.
    }
  }

  void _syncNotification() {
    final st = state;
    if (st.working) return;
    if (st.phase == Phase.idle) {
      _lastNotification = '';
      _notifications.hide();
      return;
    }
    final title = st.recording ? S.recordingFor(st.keyLabel) : (st.asleep ? S.asleep : st.statusLine);
    final text = st.asleep ? S.wakeHint : S.summary(st.battery, st.cardLeft, st.gpsOn);
    final buttons = st.asleep
        ? {'wake': S.wake}
        : {'rec': st.recording ? S.stop : (st.photoMode ? S.photo : S.record), 'sleep': S.sleep};
    final key = '$title|$text|$buttons';
    if (key == _lastNotification) return;
    _lastNotification = key;
    _notifications.show(title, text, buttons, withLocation: _locationOk);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _stopGps();
    _view = null;
    _camera.disconnect();
    _notifications.hide();
    super.dispose();
  }
}
