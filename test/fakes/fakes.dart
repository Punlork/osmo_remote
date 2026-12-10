import 'dart:async';
import 'dart:typed_data';

import 'package:osmo_remote/data/camera/camera_repository.dart';
import 'package:osmo_remote/data/dji/dji_protocol.dart';
import 'package:osmo_remote/data/location/gps_fix.dart';
import 'package:osmo_remote/data/location/location_repository.dart';
import 'package:osmo_remote/data/notification/notification_repository.dart';
import 'package:osmo_remote/data/ride/place_repository.dart';
import 'package:osmo_remote/data/ride/ride.dart';
import 'package:osmo_remote/data/ride/ride_repository.dart';
import 'package:osmo_remote/data/settings/settings_repository.dart';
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
  Object? findError; // thrown by find(), like Bluetooth being off
  @override
  Future<String?> find() async => findError == null ? nearby : throw findError!;
  int failAttaches = 0; // next N attaches throw, like a camera that is still off
  @override
  Future<void> attach(String cameraId, {void Function(ConnectStep)? onStep}) async {
    if (failAttaches > 0) {
      failAttaches--;
      throw Exception('camera off');
    }
    connected = true;
  }

  @override
  Future<void> setRecording(bool on) async => sent.add(on ? 'rec on' : 'rec off');
  void Function()? onQuickSwitch;
  @override
  Future<void> quickSwitch() async {
    sent.add('qs');
    onQuickSwitch?.call();
  }

  @override
  Future<void> switchMode(int mode) async => sent.add('mode $mode');
  @override
  Future<void> sleep() async => sent.add('sleep');
  @override
  Future<void> pushGps(GpsFix fix) async => sent.add('gps');
  @override
  Future<void> disconnect() async {
    sent.add('disconnect');
    connected = false;
  }
}

class FakeSettings implements SettingsRepository {
  final saved = <String, String>{};
  @override
  Future<Map<String, String>> load() async => {...saved};
  @override
  Future<void> save(String key, String value) async => value.isEmpty ? saved.remove(key) : saved[key] = value;
}

class FakeLocation implements LocationRepository {
  bool running = false;
  GpsFix? fix;
  @override
  Future<bool> get permitted async => true;
  @override
  Future<bool> requestPermission() async => true;
  int starts = 0;
  @override
  Future<void> start() async {
    starts++;
    running = true;
  }

  @override
  Future<void> stop() async => running = false;
  @override
  GpsFix? get freshFix => running ? fix : null;
}

class FakeNotifications implements NotificationRepository {
  final alerts = <String>[];
  String? shown;
  final buttons = StreamController<String>.broadcast(sync: true);
  @override
  Stream<String> get buttonPresses => buttons.stream;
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
  final summaries = <Ride>[];
  @override
  void showRideSummary(Ride ride) => summaries.add(ride);
}

class FakeRides implements RideRepository {
  final saved = <String, Ride>{};
  @override
  Future<List<Ride>> list() async => saved.values.toList()..sort((a, b) => b.start.compareTo(a.start));
  @override
  Future<Ride?> load(String id) async => saved[id];
  @override
  Future<void> save(Ride ride) async => saved[ride.id] = ride;
  @override
  Future<void> delete(String id) async => saved.remove(id);
}

/// Answers from [names] in order; null once they run out (as if offline).
class FakePlaces implements PlaceRepository {
  FakePlaces([List<String?>? names]) : names = names ?? [];
  final List<String?> names;
  int asked = 0;
  @override
  Future<String?> nameAt(double lat, double lon) async => names.length > asked ? names[asked++] : null;
}

CameraStatus status({
  int battery = 80,
  bool recording = false,
  int seconds = 0,
  int remain = 6120,
  int mb = 48000,
  int power = 0,
  int user = 0,
  int mode = 1,
  int eis = 0,
  int next = 0,
  int temp = 0,
}) {
  final p = Uint8List(38);
  final b = ByteData.sublistView(p);
  p[0] = mode;
  p[4] = eis;
  p[29] = next;
  p[30] = temp;
  p[1] = recording ? 3 : 1;
  p[2] = 45;
  p[3] = 6;
  b.setUint16(5, seconds, Endian.little);
  b.setUint32(15, mb, Endian.little);
  b.setUint32(23, remain, Endian.little);
  p[27] = user;
  p[28] = power;
  p[37] = battery;
  return CameraStatus(p);
}
