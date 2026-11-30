import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/core/utils/format.dart';
import 'package:osmo_remote/features/remote/remote_contract.dart';
import 'package:osmo_remote/features/remote/remote_presenter_impl.dart';
import 'package:osmo_remote/features/remote/remote_state.dart';

import 'fakes/fakes.dart';

void main() {
  late FakeCamera camera;
  late FakeNotifications notes;
  late RemotePresenterImpl p;

  setUp(() async {
    camera = FakeCamera();
    notes = FakeNotifications();
    p = RemotePresenterImpl(camera, FakeLocation(), notes);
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
    expect(notes.shown, 'Video · Ready | Battery 80% · Card 1h 42m · GPS off | Record,Sleep');
  });

  test('recording shows timer and Stop button, blocks mode switch', () async {
    camera.statusCtl.add(status(recording: true, seconds: 65));
    expect(p.state.recording, isTrue);
    expect(p.state.keyLabel, '01:05');
    expect(p.state.canSwitchMode, isFalse);
    expect(notes.shown, startsWith('Recording 01:05'));
    expect(notes.shown, endsWith('Stop,Sleep'));
    await p.switchMode(0x0A);
    expect(camera.sent, isEmpty);
  });

  test('no view attached: alerts go to notifications, once per connection', () {
    camera.statusCtl.add(status(battery: 12, remain: 300));
    camera.statusCtl.add(status(battery: 11, remain: 290));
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

  test('sleep survives the link drop; unexpected drop alerts', () async {
    await p.sleep();
    expect(camera.sent, ['sleep']);
    camera.dropCtl.add(null);
    expect(p.state.phase, Phase.asleep);
    expect(notes.shown, contains('Wake'));

    final q = RemotePresenterImpl(camera, FakeLocation(), notes);
    await q.connect();
    camera.dropCtl.add(null);
    expect(q.state.phase, Phase.idle);
    expect(q.state.statusLine, 'Not connected');
    expect(q.state.message, 'Connection lost');
    expect(notes.alerts, contains('Camera disconnected'));
    q.dispose();
  });

  test('wake reattaches when the link dropped', () async {
    await p.sleep();
    camera.connected = false;
    camera.dropCtl.add(null);
    await p.wake();
    expect(camera.sent, ['sleep', 'wake']);
    expect(p.state.phase, Phase.ready);
  });

  test('no camera: header stays short, full error goes to the message line', () async {
    final cam = FakeCamera()..nearby = null;
    final q = RemotePresenterImpl(cam, FakeLocation(), FakeNotifications());
    expect(q.state.message, isNull);
    await q.connect();
    expect(q.state.statusLine, 'Not connected');
    expect(q.state.message, 'No camera found. Is it on, with Bluetooth enabled?');
    q.dispose();
  });

  test('unavailable buttons explain why instead of doing nothing', () async {
    final cam = FakeCamera();
    final q = RemotePresenterImpl(cam, FakeLocation(), FakeNotifications());
    final view = FakeView();
    q.attachView(view);
    await q.toggleRecord(); // not connected
    await q.connect();
    cam.statusCtl.add(status(recording: true));
    await q.switchMode(0x00);
    await q.quickSwitch();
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
