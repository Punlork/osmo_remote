import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/format.dart';
import '../../core/utils/strings.dart';
import '../../data/camera/camera_repository.dart';
import '../../data/dji/dji_protocol.dart';
import '../../data/location/location_repository.dart';
import '../../data/notification/notification_repository.dart';
import '../../data/settings/settings_repository.dart';
import 'remote_contract.dart';
import 'remote_state.dart';

/// Pure Dart: no widgets. Talks to the view only through [RemoteView] and [state].
class RemotePresenterImpl extends ChangeNotifier implements RemotePresenter {
  RemotePresenterImpl(this._camera, this._location, this._notifications, this._settings) {
    _subs = [
      _camera.statuses.listen(_onStatus),
      _camera.disconnects.listen((_) => _onDisconnect()),
      _notifications.buttonPresses.listen(_onButton),
    ];
    _settings.load().then((stored) {
      _stored = {...stored, ..._stored}; // keep anything learned before the load finished
      _seen.addAll([
        ...(stored['preset_seen'] ?? '').split(',').map(int.tryParse).whereType<int>(),
        // Presets named or learned before the seen list existed.
        for (final k in stored.keys)
          if (RegExp(r'^preset_(name|spec)\d+$').hasMatch(k)) int.parse(k.replaceAll(RegExp(r'\D'), '')),
      ]);
      _gpsWanted = stored['gps_off'] != '1';
      if (!_gpsWanted) _stopGps();
      _emit();
    });
  }

  final CameraRepository _camera;
  final LocationRepository _location;
  final NotificationRepository _notifications;
  final SettingsRepository _settings;
  Map<String, String> _stored = {}; // settings: 'preset_nameN', 'preset_specN', 'preset_seen', 'gps_off'
  bool _gpsWanted = true;
  DateTime? _lastFix;
  final _seen = <int>{}; // presets the camera has shown; it has no command to list them
  bool _switching = false;
  late final List<StreamSubscription> _subs;
  RemoteView? _view;
  Timer? _gpsTimer;

  Phase _phase = Phase.idle;
  String _note = S.notConnected;
  CameraStatus? _status;
  CameraStatus? _applied; // last status outside an open QS menu, whose settings are real
  String? _cameraId;
  bool _gpsOn = false, _locationOk = false, _warnedBattery = false, _warnedCard = false;
  String _lastNotification = '';
  DateTime _asleepAt = DateTime(0);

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
  Future<void> wake() async {
    // Still linked: the camera ignores commands while asleep and Android can't send DJI's wake broadcast,
    // so the power button is the way; the app resumes on its own when status flows again.
    if (_camera.isConnected) return _view?.showHint(S.pressPower);
    await _wake();
  }

  Future<void> _wake() => _work(() async {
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
    _goAsleep(); // first, so the link drop that sleep causes isn't reported as a lost connection
    await _guard(_camera.sleep);
  }

  @override
  Future<void> toggleRecord() async {
    if (!_blocked()) await _guard(() => _camera.setRecording(!state.recording));
  }

  @override
  Future<void> selectPreset(int preset) async {
    if (_switching || _blocked(whileRecording: S.stopToChangeMode)) return;
    _switching = true;
    try {
      for (var i = 0; i < _maxPresses; i++) {
        if (!await _pressQs()) return;
        if (_status?.userMode == preset && !(_status?.settled ?? true)) break;
      }
    } finally {
      _switching = false;
    }
    if (_status?.userMode != preset) _view?.showHint(S.presetNotReached(_presetName(preset)));
  }

  @override
  Future<void> findPresets() async {
    final start = _status;
    if (start == null || _switching || _blocked(whileRecording: S.stopToChangeMode)) return;
    _switching = true;
    _emit();
    final found = <int>{};
    var looped = false;
    try {
      (int, int)? first;
      for (var i = 0; i < _maxPresses + 2 && !looped; i++) {
        if (!await _pressQs()) return;
        final s = _status!;
        if (s.settled) continue;
        if (s.userMode != 0) found.add(s.userMode);
        first ??= (s.userMode, s.mode);
        looped = i > 0 && (s.userMode, s.mode) == first;
      }
      // Let the camera apply the menu pick, then put it back where it was.
      await _camera.statuses.firstWhere((s) => s.settled).timeout(const Duration(seconds: 3), onTimeout: () => start);
    } finally {
      _switching = false;
    }
    if (looped) {
      _seen
        ..clear()
        ..addAll(found);
      _settings.save('preset_seen', _seen.join(','));
    }
    _emit();
    if (start.userMode != 0) return selectPreset(start.userMode);
    await _guard(() => _camera.switchMode(start.mode));
  }

  /// One QS key press, returning once the camera shows the resulting quick-switch pick. The QS key opens the
  /// camera's menu on its first entry, each press within ~1 s moves one entry on, ~1.2 s idle applies the pick.
  /// No BLE command selects a preset directly, so presets are reached by stepping this menu. False if the link went.
  Future<bool> _pressQs() async {
    final before = _status;
    final shown = _camera.statuses.firstWhere(
      (s) => !s.settled && (before == null || before.settled || s.userMode != before.userMode || s.mode != before.mode),
    );
    await _guard(_camera.quickSwitch);
    try {
      await shown.timeout(const Duration(seconds: 1));
    } on TimeoutException {
      // camera didn't show a pick for this press; caller presses again
    }
    return _phase == Phase.ready;
  }

  @override
  Future<void> renamePreset(int preset, String name) async {
    final n = name.trim();
    n.isEmpty ? _stored.remove('preset_name$preset') : _stored['preset_name$preset'] = n;
    _emit();
    await _settings.save('preset_name$preset', n);
  }

  // shortcut: assumes a quick-switch list under 8 entries (this camera's has 6); widen if a camera has more.
  static const _maxPresses = 8;
  String _presetName(int n) {
    final spec = _stored['preset_spec$n'];
    return _stored['preset_name$n'] ?? (spec == null ? S.preset(n) : S.presetWithSpec(n, spec));
  }

  /// Remembers each preset's settings once the camera has applied it, so presets name themselves.
  void _learnPreset(CameraStatus s) {
    if (s.userMode != 0 && _seen.add(s.userMode)) _settings.save('preset_seen', _seen.join(','));
    if (s.userMode == 0 || !s.settled || _stored['preset_spec${s.userMode}'] == s.spec) return;
    _stored['preset_spec${s.userMode}'] = s.spec;
    _settings.save('preset_spec${s.userMode}', s.spec);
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
    if (s.settled) _applied = s;
    _learnPreset(s);
    if (_phase == Phase.asleep) {
      // Woken by its power button on the kept link. The grace period skips statuses still in flight from before sleep.
      if (s.powerMode == 3 || DateTime.now().difference(_asleepAt) < const Duration(seconds: 3)) return;
      _onReady();
    }
    if (s.powerMode == 3 && _phase == Phase.ready) return _goAsleep();
    if (s.battery <= 15 && !_warnedBattery) {
      _warnedBattery = true;
      _alert(CameraAlert(AlertKind.battery, S.batteryLowTitle, S.batteryLowBody(s.battery)));
    }
    if (s.cardLow && !_warnedCard) {
      _warnedCard = true;
      _alert(CameraAlert(AlertKind.card, S.cardLowTitle, S.cardLowBody(_cardLeft(s))));
    }
    _emit();
  }

  void _onDisconnect() {
    if (_phase != Phase.ready) return; // sleep drops the link; _work reports failures; idle has nothing to lose
    _stopGps();
    _phase = Phase.idle;
    _note = S.connectionLost;
    _status = null;
    _alert(const CameraAlert(AlertKind.disconnected, S.disconnectedTitle, S.disconnectedBody));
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
    if (_gpsWanted) _startGps();
  }

  /// GPS from connection on, not only while recording (DJI), so clips start with a fix.
  void _startGps() {
    _location.start();
    // The phone makes ~1 fix/s. DJI's demo pushes at 10 Hz, but repeating a fix adds nothing and costs radio time,
    // so each new fix goes out once.
    _gpsTimer ??= Timer.periodic(const Duration(milliseconds: 250), (_) {
      final fix = _location.freshFix;
      if (fix != null && fix.time != _lastFix) {
        _lastFix = fix.time;
        _guard(() => _camera.pushGps(fix));
      }
      if (_gpsOn != (fix != null)) {
        _gpsOn = fix != null;
        _emit();
      }
    });
  }

  @override
  Future<void> toggleGps() async {
    _gpsWanted = !_gpsWanted;
    if (!_gpsWanted) {
      _stopGps();
    } else if (_phase == Phase.ready) {
      _startGps();
    }
    _emit();
    await _settings.save('gps_off', _gpsWanted ? '' : '1');
  }

  void _goAsleep() {
    _stopGps();
    _asleepAt = DateTime.now();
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
              Phase.ready => S.ready(s == null ? S.camera : (s.userMode != 0 ? _presetName(s.userMode) : s.modeName)),
              Phase.asleep => S.asleep,
              Phase.working => S.connecting,
              Phase.idle => S.notConnected,
            },
      message: (_phase == Phase.idle || _phase == Phase.working) && _note != S.notConnected ? _note : null,
      recording: recording,
      photoMode: photo,
      gpsOn: _gpsOn,
      gpsEnabled: _gpsWanted,
      battery: s == null ? S.empty : '${s.battery}%',
      batteryLow: s != null && s.battery <= 15,
      cardLeft: s == null ? S.empty : _cardLeft(s),
      cardLow: s?.cardLow ?? false,
      videoFormat: s == null ? S.empty : (_applied ?? s).videoFormat.replaceAll('fps', ''),
      keyLabel: recording ? formatClock(s!.recordSeconds) : (photo ? S.photo : S.rec),
      currentMode: s == null || s.userMode != 0 ? null : s.mode,
      presets: [for (final n in _seen.toList()..sort()) (n, _presetName(n))],
      findingPresets: _switching,
      currentPreset: s == null || s.userMode == 0 ? null : s.userMode,
      details: s == null ? const [] : _details(_applied ?? s),
    );
  }

  /// Rebuilds [state], tells listeners, and mirrors it to the persistent notification.
  void _emit({bool syncNotification = true}) {
    state = _build();
    notifyListeners();
    if (syncNotification) _syncNotification();
  }

  // ---- Helpers ----
  List<(String, String)> _details(CameraStatus s) => [
    (S.dMode, s.baseModeName),
    (S.dPreset, s.userMode == 0 ? S.none : _presetName(s.userMode)),
    if (s.photo) ...[
      (S.dPhotoSize, s.videoFormat),
      (S.dPhotosLeft, '${s.remainPhotos}'),
    ] else ...[
      (S.dResolution, s.resolutionName),
      (S.dFrameRate, '${s.fpsName} fps'),
      (S.dStabilisation, s.eisName),
      (S.dVideoLeft, formatDuration(s.remainSeconds)),
    ],
    if (s.timelapse) (S.dInterval, '${s.timelapseTenths / 10} s'),
    (S.dCardFree, '${(s.remainMb / 1024).toStringAsFixed(1)} GB'),
    (S.battery, '${s.battery}%'),
    (S.dTemperature, s.tempName),
  ];

  static String _cardLeft(CameraStatus s) =>
      s.remainSeconds > 0 ? formatDuration(s.remainSeconds) : '${(s.remainMb / 1024).toStringAsFixed(1)} GB';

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
