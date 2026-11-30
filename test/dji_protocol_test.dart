import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/dji_protocol.dart';

List<int> hex(String s) => [for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16)];

void main() {
  // Mode-switch example from docs/protocol_data_segment.md
  final modeSwitch = hex('AA1B0001000000000500' '57EE' '1D04000033FF0A01473936' 'F4FAE1D0');
  // Connect frame from test/connect_cmd_frame_builder/connect_cmd_frame.txt (verify_data 0x1FFE)
  final connect = hex('AA330002000000000100982F001978563412063834' '56789ABC${'00' * 16}FE1F00000000796C667C');

  test('CRCs match DJI examples', () {
    expect(crc16(modeSwitch.sublist(0, 10)), 0xEE57);
    expect(crc32(modeSwitch.sublist(0, 23)), 0xD0E1FAF4);
  });

  test('buildFrame reproduces DJI frames byte for byte', () {
    expect(buildFrame(0x1D, 0x04, cmdResponseOrNot, 5, hex('000033FF0A01473936')), modeSwitch);
    expect(buildFrame(0x00, 0x19, cmdWaitResult, 1, connectRequest(0x1FFE)), connect);
  });

  test('parser handles split chunks and skips junk', () {
    final p = FrameParser();
    expect(p.add([0x55, 0x01, ...modeSwitch.sublist(0, 9)]), isEmpty);
    final frames = p.add([...modeSwitch.sublist(9), ...connect]);
    expect(frames.map((f) => f.cmdId), [0x04, 0x19]);
    expect(frames.first.seq, 5);
    expect(frames.first.payload, hex('000033FF0A01473936'));
  });

  test('parser drops a corrupted frame', () {
    final bad = [...modeSwitch]..[20] ^= 0xFF;
    expect(FrameParser().add([...bad, ...connect]).map((f) => f.cmdId), [0x19]);
  });
}
