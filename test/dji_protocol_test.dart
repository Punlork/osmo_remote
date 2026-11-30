import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/data/dji/dji_protocol.dart';

List<int> hex(String s) => [for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)];

void main() {
  // Mode-switch example from docs/protocol_data_segment.md
  final modeSwitchFrame = hex(
    'AA1B0001000000000500'
    '57EE'
    '1D04000033FF0A01473936'
    'F4FAE1D0',
  );
  // Connect frame from test/connect_cmd_frame_builder/connect_cmd_frame.txt (verify_data 0x1FFE)
  final connect = hex(
    'AA330002000000000100982F001978563412063834'
    '56789ABC${'00' * 16}FE1F00000000796C667C',
  );

  test('CRCs match DJI examples', () {
    expect(crc16(modeSwitchFrame.sublist(0, 10)), 0xEE57);
    expect(crc32(modeSwitchFrame.sublist(0, 23)), 0xD0E1FAF4);
  });

  test('buildFrame reproduces DJI frames byte for byte', () {
    expect(buildFrame(0x1D, 0x04, cmdResponseOrNot, 5, hex('000033FF0A01473936')), modeSwitchFrame);
    expect(buildFrame(0x00, 0x19, cmdWaitResult, 1, connectRequest(0x1FFE)), connect);
  });

  test('parser handles split chunks and skips junk', () {
    final p = FrameParser();
    expect(p.add([0x55, 0x01, ...modeSwitchFrame.sublist(0, 9)]), isEmpty);
    final frames = p.add([...modeSwitchFrame.sublist(9), ...connect]);
    expect(frames.map((f) => f.cmdId), [0x04, 0x19]);
    expect(frames.first.seq, 5);
    expect(frames.first.payload, hex('000033FF0A01473936'));
  });

  test('parser drops a corrupted frame', () {
    final bad = [...modeSwitchFrame]..[20] ^= 0xFF;
    expect(FrameParser().add([...bad, ...connect]).map((f) => f.cmdId), [0x19]);
  });

  test('mode switch matches the DJI hyperlapse example', () {
    expect(buildFrame(0x1D, 0x04, cmdResponseOrNot, 5, modeSwitch(defaultCameraId, 0x0A)), modeSwitchFrame);
  });

  test('wake data is P + camera MAC reversed', () {
    expect(wakeManufacturerData('AA:BB:CC:DD:EE:0F'), [0x50, 0x0F, 0xEE, 0xDD, 0xCC, 0xBB, 0xAA]);
  });

  test('gps payload layout', () {
    final p = gpsPush(
      utc: DateTime.utc(2026, 11, 30, 23, 5, 9),
      lat: 11.5564,
      lon: 104.9282,
      altitudeM: 12.5,
      speedMps: 10,
      headingDeg: 90,
      hAccuracyM: 3,
      vAccuracyM: 5,
      speedAccuracyMps: 0.5,
      satellites: 14,
    );
    final b = ByteData.sublistView(p);
    expect(p.length, 48);
    expect(b.getInt32(0, Endian.little), 20261130);
    expect(b.getInt32(4, Endian.little), 310509); // DJI demo adds 8h without wrapping
    expect(b.getInt32(8, Endian.little), 1049282000);
    expect(b.getInt32(12, Endian.little), 115564000);
    expect(b.getInt32(16, Endian.little), 12500);
    expect(b.getFloat32(20, Endian.little).abs(), lessThan(0.01)); // heading east: no north speed
    expect(b.getFloat32(24, Endian.little), closeTo(1000, 0.01));
    expect(b.getUint32(36, Endian.little), 3000);
    expect(b.getUint32(44, Endian.little), 14);
  });
}
