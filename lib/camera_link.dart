import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'dji_protocol.dart';

/// One BLE connection to an Osmo Action camera: scan, pair, status, record.
class CameraLink extends ChangeNotifier {
  String state = 'Not connected';
  bool connected = false;
  CameraStatus? status;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _write;
  final _frames = StreamController<Frame>.broadcast();
  final _parser = FrameParser();
  final _subs = <StreamSubscription>[];
  int _seq = 0;

  void _set(String s) {
    state = s;
    notifyListeners();
  }

  // DJI cameras advertise manufacturer data starting AA 08 .. .. FA (ble/ble.c in the DJI demo).
  static bool _isDji(ScanResult r) => r.advertisementData.msd
      .any((m) => m.length >= 5 && m[0] == 0xAA && m[1] == 0x08 && m[4] == 0xFA);

  Future<void> connect() async {
    if (connected) return;
    try {
      _set('Searching for camera…');
      final found = <ScanResult>[];
      final scan = FlutterBluePlus.onScanResults.listen((rs) => found
        ..clear()
        ..addAll(rs.where(_isDji)));
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 6));
      await FlutterBluePlus.isScanning.where((s) => !s).first;
      await scan.cancel();
      if (found.isEmpty) return _set('No camera found. Is it on, with Bluetooth enabled?');
      found.sort((a, b) => b.rssi.compareTo(a.rssi));

      final device = _device = found.first.device;
      _set('Connecting to ${found.first.advertisementData.advName}…');
      // License: personal use is free; a for-profit company needs a paid FlutterBluePlus licence.
      await device.connect(license: License.nonprofit);
      _subs.add(device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected) _onDisconnected();
      }));

      final service = (await device.discoverServices()).firstWhere((s) => s.uuid == Guid('fff0'));
      final notify = service.characteristics.firstWhere((c) => c.uuid == Guid('fff4'));
      _write = service.characteristics.firstWhere((c) => c.uuid == Guid('fff5'));
      _subs.add(notify.onValueReceived.listen((v) => _parser.add(v).forEach(_onFrame)));
      await notify.setNotifyValue(true);

      _set('Pairing… confirm on the camera if asked');
      final cameraAsk = _frames.stream
          .firstWhere((f) => f.cmdSet == 0x00 && f.cmdId == 0x19 && !f.isAck)
          .timeout(const Duration(seconds: 30));
      await _send(0x00, 0x19, cmdWaitResult, connectRequest(Random().nextInt(10000)));
      final ask = await cameraAsk;
      // verify_mode (offset 26) must be 2; verify_data (offset 27) 0 = allowed.
      if (ask.payload.length < 29 || ask.payload[26] != 2 || ask.payload[27] != 0) {
        await device.disconnect();
        return _set('Camera rejected the connection');
      }
      await _send(0x00, 0x19, ackNoResponse, connectAccept(), seq: ask.seq);
      await _send(0x1D, 0x05, cmdNoResponse, subscribeStatus);
      connected = true;
      _set('Connected');
    } catch (e) {
      await _device?.disconnect();
      _set('Connection failed: $e');
    }
  }

  Future<void> toggleRecord() => _send(0x00, 0x11, cmdResponseOrNot, recordKeyPress);

  Future<void> disconnect() async => _device?.disconnect();

  void _onFrame(Frame f) {
    if (f.cmdSet == 0x1D && f.cmdId == 0x02 && f.payload.length >= 38) {
      status = CameraStatus(f.payload);
      notifyListeners();
    }
    _frames.add(f);
  }

  void _onDisconnected() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    connected = false;
    status = null;
    _set('Disconnected');
  }

  Future<void> _send(int cmdSet, int cmdId, int cmdType, List<int> payload, {int? seq}) async {
    final w = _write;
    if (w == null) return;
    seq ??= _seq = (_seq + 1) & 0xFFFF;
    // Same rule as the DJI demo: only "no response" frames go out without a write ack.
    final noAck = (cmdType & 0x1F) == 0 && w.properties.writeWithoutResponse;
    await w.write(buildFrame(cmdSet, cmdId, cmdType, seq, payload), withoutResponse: noAck);
  }
}
