import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/core/utils/format.dart';
import 'package:osmo_remote/core/utils/strings.dart';
import 'package:osmo_remote/data/camera/camera_repository.dart';
import 'package:osmo_remote/data/location/gps_fix.dart';
import 'package:osmo_remote/features/remote/remote_contract.dart';
import 'package:osmo_remote/features/remote/remote_presenter_impl.dart';
import 'package:osmo_remote/features/remote/remote_state.dart';

import 'fakes/fakes.dart';

void main() {
  late FakeCamera camera;
  late FakeNotifications notes;
  late FakeSettings names;
  late FakeLocation location;
  late RemotePresenterImpl p;

  setUp(() async {
    camera = FakeCamera();
    notes = FakeNotifications();
    names = FakeSettings();
    location = FakeLocation();
    p = RemotePresenterImpl(camera, location, notes, names, FakeRides());
    await p.connect();
  });

  tearDown(() => p.dispose());

  test('formats', () {
    expect(formatDuration(6120), '1h 42m');
    expect(formatDuration(540), '9 min');
    expect(formatClock(5), '00:05');
    expect(formatClock(3725), '1:02:05');
  });

  test('connect -> ready; status fills state and notification', () {
    expect(p.state.phase, Phase.ready);
    camera.statusCtl.add(status());
    expect(p.state.statusLine, 'Video · Ready');
    expect(p.state.battery, '80%');
    expect(p.state.cardLeft, '1h 42m');
    expect(p.state.videoFormat, '2.7K 60');
    expect(notes.shown, 'Video · Ready | Battery 80% · Card 1h 42m · GPS off | Mark,Record,Sleep');
  });

  test('recording shows timer and Stop button, blocks mode switch', () async {
    camera.statusCtl.add(status(recording: true, seconds: 65));
    expect(p.state.recording, isTrue);
    expect(p.state.keyLabel, '01:05');
    expect(p.state.canSwitchMode, isFalse);
    expect(notes.shown, startsWith('Recording 01:05'));
    expect(notes.shown, endsWith('Mark,Stop,Sleep'));
    await p.switchMode(0x0A);
    expect(camera.sent, isEmpty);
  });

  test('no view attached: alerts go to notifications, once per connection', () {
    camera.statusCtl.add(status(battery: 12, mb: 3000));
    camera.statusCtl.add(status(battery: 11, mb: 2900));
    expect(notes.alerts, ['Camera battery low', 'Camera card almost full']);
  });

  test('active view: alerts go to the view, not notifications', () {
    final view = FakeView();
    p.attachView(view);
    camera.statusCtl.add(status(battery: 10));
    expect(view.shown, [AlertKind.battery]);
    expect(notes.alerts, isEmpty);
  });

  test('inactive (backgrounded) view: alerts go to notifications', () {
    p.attachView(FakeView(isActive: false));
    camera.statusCtl.add(status(battery: 10));
    expect(notes.alerts, ['Camera battery low']);
  });

  test('lost link: alert, reconnect by itself once the camera is back, no auto-record', () async {
    camera.connected = false;
    camera.failAttaches = 1; // still off on the first try
    camera.dropCtl.add(null);
    expect(notes.alerts, contains('Camera disconnected'));
    expect(p.state.working, isTrue);
    expect(p.state.message, S.reconnecting);
    expect(notes.shown, startsWith('Reconnecting to camera'));
    await Future<void>.delayed(const Duration(seconds: 4));
    expect(p.state.phase, Phase.ready);
    expect(camera.sent, isNot(contains('rec on')));
  });

  test('link lost while asleep: no alert, reconnects quietly', () async {
    await p.sleep();
    notes.alerts.clear();
    camera.connected = false;
    camera.dropCtl.add(null);
    expect(p.state.message, S.reconnectAsleep);
    await Future<void>.delayed(Duration.zero);
    expect(p.state.phase, Phase.ready);
    expect(notes.alerts, isEmpty);
  });

  test('Photo mode reports 0 min left: no false card-full alert, tile shows free GB', () {
    camera.statusCtl.add(status(remain: 0, mb: 48887));
    expect(notes.alerts, isEmpty);
    expect(p.state.cardLow, isFalse);
    expect(p.state.cardLeft, '47.7 GB');
  });

  test('selecting a preset presses QS until the camera reports it, then stops', () async {
    final cycle = [1, 2, 3];
    var at = 0;
    camera.statusCtl.add(status(user: 0));
    // Like the camera: first press opens the QS menu on its first entry, each later press moves one on.
    camera.onQuickSwitch = () => camera.statusCtl.add(status(user: cycle[at++ % cycle.length], next: 1));
    await p.selectPreset(2);
    expect(camera.sent, ['qs', 'qs']);
    expect(p.state.currentPreset, 2);
  });

  test('preset the camera never reaches: gives up with a hint', () async {
    final view = FakeView();
    p.attachView(view);
    camera.statusCtl.add(status(user: 1));
    camera.onQuickSwitch = () => camera.statusCtl.add(status(user: 1 + camera.sent.length % 2, next: 1));
    await p.selectPreset(4);
    expect(camera.sent.length, 8);
    expect(view.hints.single, contains('Custom 4'));
  });

  test('renamed preset shows in the status line and list, saved; empty name falls back', () async {
    camera.statusCtl.add(status(user: 1));
    await p.renamePreset(1, '  Ride ');
    expect(p.state.statusLine, 'Ride · Ready');
    expect(p.state.presets.single, (1, 'Ride'));
    expect(names.saved['preset_name1'], 'Ride');
    await p.renamePreset(1, '');
    expect(p.state.presets.single.$2, 'C1 · 2.7K 60'); // back to the learned settings name
    expect(names.saved.containsKey('preset_name1'), isFalse);
  });

  test('presets name themselves from settings once applied; a staged QS pick is not learned', () {
    camera.statusCtl.add(status(user: 2, eis: 4, next: 1)); // staged: settings still belong to the old mode
    expect(p.state.presets.single, (2, 'Custom 2'));
    camera.statusCtl.add(status(user: 2, eis: 4));
    expect(p.state.presets.single, (2, 'C2 · 2.7K 60 HB'));
    expect(p.state.statusLine, 'C2 · 2.7K 60 HB · Ready');
    expect(names.saved['preset_spec2'], '2.7K 60 HB');
  });

  test('details list follows the mode: video rows vs photo rows', () {
    camera.statusCtl.add(status(eis: 1));
    expect(p.state.details, contains((S.dStabilisation, 'RockSteady')));
    camera.statusCtl.add(status(mode: 5));
    expect(p.state.details.map((d) => d.$1), contains(S.dPhotosLeft));
    expect(p.state.details.map((d) => d.$1), isNot(contains(S.dStabilisation)));
  });

  test('while the QS menu is open, format keeps the last applied settings', () {
    camera.statusCtl.add(status());
    camera.statusCtl.add(status(mode: 5, next: 1)); // menu on a Photo entry, settings still the video ones
    expect(p.state.videoFormat, '2.7K 60');
    camera.dropCtl.add(null);
    expect(p.state.videoFormat, S.empty); // nothing stale after a drop
  });

  GpsFix fixAt(int second) => GpsFix(
    time: DateTime(2026, 1, 1, 0, 0, second),
    lat: 1,
    lon: 2,
    altitudeM: 0,
    speedMps: 0,
    headingDeg: 0,
    hAccuracyM: 1,
    vAccuracyM: 1,
    speedAccuracyMps: 1,
    satellites: 9,
  );

  test('each new GPS fix is pushed once, not repeated 10x/s', () async {
    location.fix = fixAt(1);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    location.fix = fixAt(2);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    expect(camera.sent.where((c) => c == 'gps').length, 2);
    expect(p.state.gpsOn, isTrue);
  });

  test('GPS watchdog: no fix for 30 s restarts the location stream', () async {
    final before = location.starts;
    await Future<void>.delayed(const Duration(seconds: 31));
    expect(location.starts, greaterThan(before));
  }, timeout: const Timeout(Duration(seconds: 45)));

  test('GPS switch stops the phone GPS and pushes, and is remembered', () async {
    location.fix = fixAt(1);
    await p.toggleGps();
    expect(location.running, isFalse);
    expect(p.state.gpsEnabled, isFalse);
    expect(names.saved['gps_off'], '1');
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(camera.sent, isNot(contains('gps')));

    final q = RemotePresenterImpl(FakeCamera(), FakeLocation(), FakeNotifications(), names, FakeRides());
    await Future<void>.delayed(Duration.zero);
    expect(q.state.gpsEnabled, isFalse);
    q.dispose();

    await p.toggleGps();
    expect(location.running, isTrue);
    expect(names.saved.containsKey('gps_off'), isFalse);
  });

  test('heat: alert once per level as it rises, again after cooling; shown in notification and state', () {
    camera.statusCtl.add(status(temp: 1));
    camera.statusCtl.add(status(temp: 1));
    expect(notes.alerts, ['Camera: warm']);
    expect(p.state.heat, 'Warm');
    expect(notes.shown, endsWith('GPS off · Warm | Mark,Record,Sleep'));
    camera.statusCtl.add(status(temp: 2));
    expect(notes.alerts, ['Camera: warm', 'Camera: too hot to record']);
    camera.statusCtl.add(status());
    expect(p.state.heat, isNull);
    camera.statusCtl.add(status(temp: 1));
    expect(notes.alerts.length, 3);
  });

  test('heat: an undocumented level above 3 alerts as overheating instead of crashing', () {
    camera.statusCtl.add(status(temp: 4));
    expect(notes.alerts, ['Camera: overheating']);
    expect(p.state.heat, 'Overheating');
  });

  test('only presets the camera has shown are listed', () {
    expect(p.state.presets, isEmpty);
    camera.statusCtl.add(status(user: 3));
    camera.statusCtl.add(status(user: 1));
    expect(p.state.presets.map((e) => e.$1), [1, 3]);
    expect(names.saved['preset_seen'], '3,1');
  });

  test('find presets steps the QS menu once round, keeps what it saw, restores the mode', () async {
    // This camera's menu: C1, C2, C3, Photo, Video, then back to C1.
    final menu = [(1, 1), (2, 1), (3, 1), (0, 5), (0, 1)];
    var at = 0;
    camera.statusCtl.add(status(user: 4)); // stale: seen before, gone from the camera now
    camera.statusCtl.add(status(mode: 1));
    camera.onQuickSwitch = () {
      final (user, mode) = menu[at++ % menu.length];
      camera.statusCtl.add(status(user: user, mode: mode, next: 1));
    };
    await p.findPresets();
    expect(camera.sent.where((c) => c == 'qs').length, 6);
    expect(camera.sent.last, 'mode 1'); // back to Video
    expect(p.state.presets.map((e) => e.$1), [1, 2, 3]);
    expect(names.saved['preset_seen'], '1,2,3');
  });

  test('record sends explicit start/stop from the camera state', () async {
    camera.statusCtl.add(status());
    await p.toggleRecord();
    camera.statusCtl.add(status(recording: true));
    await p.toggleRecord();
    expect(camera.sent, ['rec on', 'rec off']);
  });

  test('asleep on a kept link: awake status after the grace period resumes', () async {
    final view = FakeView();
    p.attachView(view);
    await p.sleep();
    camera.statusCtl.add(status()); // in flight from before sleep: ignored
    expect(p.state.phase, Phase.asleep);
    expect(camera.sent, ['sleep']);
    await Future<void>.delayed(const Duration(seconds: 3));
    camera.statusCtl.add(status(power: 3));
    expect(p.state.phase, Phase.asleep);
    camera.statusCtl.add(status());
    expect(p.state.phase, Phase.ready);
  });

  test('Connect while the link is still up resumes it instead of scanning', () async {
    final cam = FakeCamera()
      ..connected = true
      ..nearby = null; // a connected camera doesn't advertise
    final q = RemotePresenterImpl(cam, FakeLocation(), FakeNotifications(), FakeSettings(), FakeRides());
    await q.connect();
    expect(q.state.phase, Phase.ready);
    q.dispose();
  });

  test('asleep and not waking: Reconnect drops the stale link and connects fresh', () async {
    await p.sleep();
    expect(camera.connected, isTrue); // link kept while asleep
    await p.connect();
    expect(camera.sent, ['sleep', 'disconnect']);
    expect(p.state.phase, Phase.ready);
    expect(notes.alerts, isEmpty); // our own drop, not a lost camera
  });

  test('no camera: header stays short, full error goes to the message line', () async {
    final cam = FakeCamera()..nearby = null;
    final q = RemotePresenterImpl(cam, FakeLocation(), FakeNotifications(), FakeSettings(), FakeRides());
    expect(q.state.message, isNull);
    await q.connect();
    expect(q.state.statusLine, 'Not connected');
    expect(q.state.message, 'No camera found. Is it on, Bluetooth on, and DJI Mimo fully closed?');
    q.dispose();
  });

  test('Bluetooth off: a plain message instead of a raw exception', () async {
    final cam = FakeCamera()..findError = CameraException(CameraError.bluetoothOff);
    final q = RemotePresenterImpl(cam, FakeLocation(), FakeNotifications(), FakeSettings(), FakeRides());
    await q.connect();
    expect(q.state.message, 'Bluetooth is off. Turn it on and try again.');
    q.dispose();
  });

  test('unavailable buttons explain why instead of doing nothing', () async {
    final cam = FakeCamera();
    final q = RemotePresenterImpl(cam, FakeLocation(), FakeNotifications(), FakeSettings(), FakeRides());
    final view = FakeView();
    q.attachView(view);
    await q.toggleRecord(); // not connected
    await q.connect();
    cam.statusCtl.add(status(recording: true));
    await q.switchMode(0x00);
    await q.selectPreset(2);
    await q.sleep();
    expect(view.hints, [
      'Connect the camera first',
      'Stop recording to change mode',
      'Stop recording to change mode',
      'Stop recording before sleep',
    ]);
    expect(cam.sent, isEmpty);
    q.dispose();
  });
}
