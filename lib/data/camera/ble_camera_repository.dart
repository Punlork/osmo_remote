import 'dart:async';
import 'dart:math';

import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../dji/dji_protocol.dart';
import '../location/gps_fix.dart';
import 'camera_repository.dart';

/// [CameraRepository] over Bluetooth LE, using DJI's published Osmo protocol.
class BleCameraRepository implements CameraRepository {
  final _statuses = StreamController<CameraStatus>.broadcast();
  final _disconnects = StreamController<void>.broadcast();
  final _frames = StreamController<Frame>.broadcast();
  final _parser = FrameParser();
  final _subs = <StreamSubscription>[];
  BluetoothCharacteristic? _write;
  List<int> _cameraId = defaultCameraId;
  int _seq = 0;
  DateTime _lastFrame = DateTime.now();

  BluetoothDevice? _device;

  @override
  Stream<CameraStatus> get statuses => _statuses.stream;
  @override
  Stream<void> get disconnects => _disconnects.stream;
  @override
  bool get isConnected => _device?.isConnected ?? false;

  // DJI cameras advertise manufacturer data starting AA 08 .. .. FA (ble/ble.c in the DJI demo).
  static bool _isDji(ScanResult r) =>
      r.advertisementData.msd.any((m) => m.length >= 5 && m[0] == 0xAA && m[1] == 0x08 && m[4] == 0xFA);

  @override
  Future<String?> find() async {
    final found = <ScanResult>[];
    final scan = FlutterBluePlus.onScanResults.listen(
      (rs) => found
        ..clear()
        ..addAll(rs.where(_isDji)),
    );
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 6));
    await FlutterBluePlus.isScanning.where((s) => !s).first;
    await scan.cancel();
    if (found.isEmpty) return null;
    found.sort((a, b) => b.rssi.compareTo(a.rssi));
    return found.first.device.remoteId.str;
  }

  @override
  Future<void> attach(String cameraId, {void Function(ConnectStep step)? onStep}) async {
    final d = _device = BluetoothDevice.fromId(cameraId);
    try {
      onStep?.call(ConnectStep.connecting);
      // License: personal use is free; a for-profit company needs a paid FlutterBluePlus licence.
      await d.connect(license: License.nonprofit);
      _subs.add(
        d.connectionState.listen((s) {
          if (s == BluetoothConnectionState.disconnected) _onDisconnected();
        }),
      );

      final service = (await d.discoverServices()).firstWhere((s) => s.uuid == Guid('fff0'));
      final notify = service.characteristics.firstWhere((c) => c.uuid == Guid('fff4'));
      _write = service.characteristics.firstWhere((c) => c.uuid == Guid('fff5'));
      _subs.add(notify.onValueReceived.listen((v) => _parser.add(v).forEach(_onFrame)));
      await notify.setNotifyValue(true);

      onStep?.call(ConnectStep.pairing);
      final cameraAsk = _frames.stream
          .firstWhere((f) => f.cmdSet == 0x00 && f.cmdId == 0x19 && !f.isAck)
          .timeout(const Duration(seconds: 30));
      cameraAsk.ignore(); // still awaited below; stops an unhandled timeout if an earlier step throws
      await _send(0x00, 0x19, cmdWaitResult, connectRequest(Random().nextInt(10000)));
      final ask = await cameraAsk;
      // verify_mode (offset 26) must be 2; verify_data (offset 27) 0 = allowed.
      if (ask.payload.length < 29 || ask.payload[26] != 2 || ask.payload[27] != 0) {
        throw CameraException(CameraError.rejected);
      }
      _cameraId = ask.payload.sublist(0, 4);
      await _send(0x00, 0x19, ackNoResponse, connectAccept(), seq: ask.seq);
      await _send(0x1D, 0x05, cmdNoResponse, subscribeStatus);
      // Fast link intervals only matter for pairing; low power wakes the radio ~5x less. Android-only, best effort.
      await d.requestConnectionPriority(connectionPriorityRequest: ConnectionPriority.lowPower).catchError((_) {});
    } catch (_) {
      await d.disconnect();
      rethrow;
    }
  }

  /// Broadcasts the wake packet for 2 s.
  @override
  Future<void> wake(String cameraId) async {
    // DJI's wake broadcast. Needs a public advertiser address, which Android apps can't use, so it rarely works.
    final peripheral = FlutterBlePeripheral();
    await peripheral.requestPermission();
    await peripheral.start(
      advertiseData: AdvertiseDataCore(
        manufacturerId: wakeManufacturerId,
        manufacturerData: wakeManufacturerData(cameraId),
      ),
      // Match the DJI remote: connectable (ADV_IND) and fast. The plugin default is non-connectable at ~1 packet/s.
      androidSettings: const AndroidAdvertiseSettings(advertiseSettings: AdvertiseSettings(connectable: true)),
    );
    await Future<void>.delayed(const Duration(seconds: 2));
    await peripheral.stop();
  }

  @override
  Future<void> setRecording(bool on) => _send(0x1D, 0x03, cmdResponseOrNot, recordControl(_cameraId, start: on));
  @override
  Future<void> quickSwitch() => _send(0x00, 0x11, cmdResponseOrNot, quickSwitchKeyPress);
  @override
  Future<void> switchMode(int mode) => _send(0x1D, 0x04, cmdResponseOrNot, modeSwitch(_cameraId, mode));
  @override
  Future<void> sleep() => _send(0x00, 0x1A, cmdResponseOrNot, sleepMode);
  @override
  Future<void> disconnect() async => _device?.disconnect();

  @override
  Future<void> pushGps(GpsFix f) => _send(
    0x00,
    0x17,
    cmdNoResponse,
    gpsPush(
      utc: DateTime.now().toUtc(),
      lat: f.lat,
      lon: f.lon,
      altitudeM: f.altitudeM,
      speedMps: f.speedMps,
      headingDeg: f.headingDeg,
      hAccuracyM: f.hAccuracyM,
      vAccuracyM: f.vAccuracyM,
      speedAccuracyMps: f.speedAccuracyMps,
      satellites: f.satellites,
    ),
  );

  void _onFrame(Frame f) {
    // Silence then traffic = the camera woke (e.g. its power button) on the link we kept; it needs re-subscribing.
    final now = DateTime.now();
    if (now.difference(_lastFrame) > const Duration(seconds: 3)) _send(0x1D, 0x05, cmdNoResponse, subscribeStatus);
    _lastFrame = now;
    if (f.cmdSet == 0x1D && f.cmdId == 0x02 && f.payload.length >= 38) _statuses.add(CameraStatus(f.payload));
    _frames.add(f);
  }

  void _onDisconnected() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _write = null;
    _disconnects.add(null);
  }

  Future<void> _send(int cmdSet, int cmdId, int cmdType, List<int> payload, {int? seq}) async {
    final w = _write;
    if (w == null) return;
    seq ??= _seq = (_seq + 1) & 0xFFFF;
    // DJI demo rule: only "no response" frames skip the write ack, but the 5 Pro's fff5 has no acked write at all.
    final noAck = w.properties.writeWithoutResponse && ((cmdType & 0x1F) == 0 || !w.properties.write);
    await w.write(buildFrame(cmdSet, cmdId, cmdType, seq, payload), withoutResponse: noAck);
  }
}
