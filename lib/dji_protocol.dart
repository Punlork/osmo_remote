// DJI Osmo BLE frame format, ported from github.com/dji-sdk/Osmo-GPS-Controller-Demo
// (docs/protocol.md, docs/protocol_data_segment.md, utils/crc).
import 'dart:typed_data';

const cmdNoResponse = 0x00;
const cmdResponseOrNot = 0x01;
const cmdWaitResult = 0x02;
const ackNoResponse = 0x20;

// DJI's CRCs are reflected tables with a non-standard seed (0x3AA3) and no final XOR.
final _crc16Table = _table(0xA001, 0xFFFF);
final _crc32Table = _table(0xEDB88320, 0xFFFFFFFF);

List<int> _table(int poly, int mask) => List.generate(256, (i) {
      var c = i;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (c >> 1) ^ poly : c >> 1;
      }
      return c & mask;
    });

int _crc(List<int> table, int mask, List<int> data) {
  var crc = 0x3AA3;
  for (final b in data) {
    crc = (table[(crc ^ b) & 0xFF] ^ (crc >> 8)) & mask;
  }
  return crc;
}

int crc16(List<int> d) => _crc(_crc16Table, 0xFFFF, d);
int crc32(List<int> d) => _crc(_crc32Table, 0xFFFFFFFF, d);

class Frame {
  final int cmdType, seq, cmdSet, cmdId;
  final Uint8List payload;
  Frame(this.cmdType, this.seq, this.cmdSet, this.cmdId, this.payload);
  bool get isAck => cmdType & 0x20 != 0;
}

Uint8List buildFrame(int cmdSet, int cmdId, int cmdType, int seq, List<int> payload) {
  final len = 12 + 2 + payload.length + 4;
  final b = BytesBuilder()
    ..add([0xAA, len & 0xFF, (len >> 8) & 0x03, cmdType, 0, 0, 0, 0, seq & 0xFF, seq >> 8]);
  final c16 = crc16(b.toBytes());
  b
    ..add([c16 & 0xFF, c16 >> 8, cmdSet, cmdId])
    ..add(payload);
  final c32 = crc32(b.toBytes());
  b.add(_u32(c32));
  return b.toBytes();
}

List<int> _u32(int v) => [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF];

/// Reassembles frames from BLE notification chunks; skips garbage (e.g. the 0x55 frames the 5 Pro sends).
class FrameParser {
  final _buf = <int>[];

  List<Frame> add(List<int> chunk) {
    _buf.addAll(chunk);
    final out = <Frame>[];
    while (true) {
      final start = _buf.indexOf(0xAA);
      if (start < 0) {
        _buf.clear();
        return out;
      }
      _buf.removeRange(0, start);
      if (_buf.length < 12) return out;
      final len = _buf[1] | ((_buf[2] & 0x03) << 8);
      final c16 = _buf[10] | (_buf[11] << 8);
      if (len < 18 || crc16(_buf.sublist(0, 10)) != c16) {
        _buf.removeAt(0);
        continue;
      }
      if (_buf.length < len) return out;
      final f = _buf.sublist(0, len);
      final c32 = ByteData.sublistView(Uint8List.fromList(f), len - 4).getUint32(0, Endian.little);
      if (crc32(f.sublist(0, len - 4)) != c32) {
        _buf.removeAt(0);
        continue;
      }
      _buf.removeRange(0, len);
      out.add(Frame(f[3], f[8] | (f[9] << 8), f[12], f[13], Uint8List.fromList(f.sublist(14, len - 4))));
    }
  }
}

// Payload builders. Values copied from the DJI demo (logic/key_logic.c, command_logic.c).
const remoteDeviceId = 0x12345678;
const _fakeMac = [0x38, 0x34, 0x56, 0x78, 0x9A, 0xBC]; // phones don't expose their MAC; any stable value works

List<int> connectRequest(int verifyData) => [
      ..._u32(remoteDeviceId),
      _fakeMac.length,
      ..._fakeMac,
      ...List.filled(16 - _fakeMac.length, 0),
      ..._u32(0), // fw_version 0 = no upgrade prompt
      0, // conidx
      0, // verify_mode (demo uses 0; camera still asks to confirm the first time)
      verifyData & 0xFF, verifyData >> 8,
      0, 0, 0, 0,
    ];

List<int> connectAccept() => [..._u32(remoteDeviceId), 0, 0, 0, 0, 0];

/// Short press of the camera's own Record button: toggles recording without tracking state.
const recordKeyPress = [0x01, 0x01, 0x00, 0x00];

/// Periodic status push (2 Hz) plus a push on every change.
const subscribeStatus = [3, 20, 0, 0, 0, 0];

class CameraStatus {
  final int mode, status, resolution, fpsIdx, recordSeconds, remainMb, remainSeconds, battery;
  CameraStatus(Uint8List p)
      : mode = p[0],
        status = p[1],
        resolution = p[2],
        fpsIdx = p[3],
        recordSeconds = ByteData.sublistView(p).getUint16(5, Endian.little),
        remainMb = ByteData.sublistView(p).getUint32(15, Endian.little),
        remainSeconds = ByteData.sublistView(p).getUint32(23, Endian.little),
        battery = p[37];

  static const _modes = {
    0x00: 'Slow-mo', 0x01: 'Video', 0x02: 'Timelapse', 0x05: 'Photo', 0x0A: 'Hyperlapse',
    0x1A: 'Live', 0x23: 'Webcam', 0x28: 'Night', 0x34: 'Follow',
  };
  static const _res = {
    10: '1080p', 16: '4K', 45: '2.7K', 66: '1080p 9:16', 67: '2.7K 9:16', 95: '2.7K 4:3', 103: '4K 4:3', 109: '4K 9:16',
  };
  static const _fps = {1: 24, 2: 25, 3: 30, 4: 48, 5: 50, 6: 60, 10: 100, 7: 120, 19: 200, 8: 240};

  bool get recording => status == 0x03 || status == 0x05;
  String get modeName => _modes[mode] ?? 'Mode $mode';
  String get videoFormat => '${_res[resolution] ?? '?'} ${_fps[fpsIdx] ?? '?'}fps';
}
