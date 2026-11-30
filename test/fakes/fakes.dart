import 'dart:async';
import 'dart:typed_data';

import 'package:osmo_remote/data/camera/camera_repository.dart';
import 'package:osmo_remote/data/dji/dji_protocol.dart';
import 'package:osmo_remote/data/location/gps_fix.dart';
import 'package:osmo_remote/data/location/location_repository.dart';
import 'package:osmo_remote/data/notification/notification_repository.dart';
import 'package:osmo_remote/features/remote/remote_contract.dart';

class FakeCamera implements CameraRepository {
  final statusCtl = StreamController<CameraStatus>.broadcast(sync: true);
  final dropCtl = StreamController<void>.broadcast(sync: true);
  final sent = <String>[];
  bool connected = false;
  String? nearby = 'AA:BB:CC:DD:EE:FF';

  @override
  Stream<CameraStatus> get statuses => statusCtl.stream;
  @override
  Stream<void> get disconnects => dropCtl.stream;
  @override
  bool get isConnected => connected;
  @override
  Future<String?> find() async => nearby;
  @override
  Future<void> attach(String cameraId, {void Function(ConnectStep)? onStep}) async => connected = true;
  @override
  Future<void> wake(String cameraId) async => sent.add('wake');
  @override
  Future<void> toggleRecord() async => sent.add('rec');
  @override
  Future<void> quickSwitch() async => sent.add('qs');
  @override
  Future<void> switchMode(int mode) async => sent.add('mode $mode');
  @override
  Future<void> sleep() async => sent.add('sleep');
  @override
  Future<void> pushGps(GpsFix fix) async {}
  @override
  Future<void> disconnect() async {}
}

class FakeLocation implements LocationRepository {
  @override
  Future<bool> get permitted async => true;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> start() async {}
  @override
  Future<void> stop() async {}
  @override
  GpsFix? get freshFix => null;
}

class FakeNotifications implements NotificationRepository {
  final alerts = <String>[];
  String? shown;
  @override
  Stream<String> get buttonPresses => const Stream.empty();
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> show(String title, String text, Map<String, String> buttons, {required bool withLocation}) async =>
      shown = '$title | $text | ${buttons.values.join(',')}';
  @override
  Future<void> hide() async => shown = null;
  @override
  Future<void> alert(int id, String title, String body) async => alerts.add(title);
}

class FakeView implements RemoteView {
  FakeView({this.isActive = true});
  @override
  bool isActive;
  final shown = <AlertKind>[];
  final hints = <String>[];
  @override
  void showAlert(CameraAlert alert) => shown.add(alert.kind);
  @override
  void showHint(String text) => hints.add(text);
}

CameraStatus status({int battery = 80, bool recording = false, int seconds = 0, int remain = 6120}) {
  final p = Uint8List(38);
  final b = ByteData.sublistView(p);
  p[0] = 1;
  p[1] = recording ? 3 : 1;
  p[2] = 45;
  p[3] = 6;
  b.setUint16(5, seconds, Endian.little);
  b.setUint32(23, remain, Endian.little);
  p[37] = battery;
  return CameraStatus(p);
}
