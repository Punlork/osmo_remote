// DJI Osmo BLE frame format, ported from github.com/dji-sdk/Osmo-GPS-Controller-Demo
// (docs/protocol.md, docs/protocol_data_segment.md, utils/crc).
import 'dart:math';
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
  final b = BytesBuilder()..add([0xAA, len & 0xFF, (len >> 8) & 0x03, cmdType, 0, 0, 0, 0, seq & 0xFF, seq >> 8]);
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

/// Record start/stop (1D/03): explicit, so the app can't toggle the wrong way. In Photo mode, start takes a photo.
List<int> recordControl(List<int> cameraId, {required bool start}) => [...cameraId, start ? 0 : 1, 0, 0, 0, 0];

/// Short press of the QS button: cycles through the camera's quick-switch list (incl. custom modes).
const quickSwitchKeyPress = [0x02, 0x01, 0x00, 0x00];

/// Periodic status push (2 Hz) plus a push on every change.
const subscribeStatus = [3, 20, 0, 0, 0, 0];

const sleepMode = [3];

/// Camera device_id as sent in mode switch; the camera's own id from pairing replaces this.
const defaultCameraId = [0x00, 0x00, 0x33, 0xFF];

List<int> modeSwitch(List<int> cameraId, int mode) => [...cameraId, mode, 0x01, 0x47, 0x39, 0x36];

// No wake broadcast: DJI's "WKP" advert only wakes the camera from a public BLE address, which Android apps
// can't use (tested here, and in retweakeverything/osmo-action-remote). The camera's power button wakes it.

/// GPS push (0017). Time is UTC hour + 8, exactly as the DJI demo sends it.
Uint8List gpsPush({
  required DateTime utc,
  required double lat,
  required double lon,
  required double altitudeM,
  required double speedMps,
  required double headingDeg,
  required double hAccuracyM,
  required double vAccuracyM,
  required double speedAccuracyMps,
  required int satellites,
}) {
  final rad = headingDeg * pi / 180;
  final b = ByteData(48)
    ..setInt32(0, utc.year * 10000 + utc.month * 100 + utc.day, Endian.little)
    ..setInt32(4, (utc.hour + 8) * 10000 + utc.minute * 100 + utc.second, Endian.little)
    ..setInt32(8, (lon * 1e7).round(), Endian.little)
    ..setInt32(12, (lat * 1e7).round(), Endian.little)
    ..setInt32(16, (altitudeM * 1000).round(), Endian.little)
    ..setFloat32(20, speedMps * 100 * cos(rad), Endian.little)
    ..setFloat32(24, speedMps * 100 * sin(rad), Endian.little)
    ..setFloat32(28, 0, Endian.little)
    ..setUint32(32, (vAccuracyM * 1000).round(), Endian.little)
    ..setUint32(36, (hAccuracyM * 1000).round(), Endian.little)
    ..setUint32(40, (speedAccuracyMps * 100).round(), Endian.little)
    ..setUint32(44, satellites, Endian.little);
  return b.buffer.asUint8List();
}

/// Modes offered as one-tap buttons, in camera_mode values.
const quickModes = {
  'Video': 0x01,
  'Slow-mo': 0x00,
  'Timelapse': 0x02,
  'Hyperlapse': 0x0A,
  'Night': 0x28,
  'Photo': 0x05,
};

class CameraStatus {
  final int mode, status, resolution, fpsIdx, eis, recordSeconds, photoRatio, timelapseTenths;
  final int remainMb, remainPhotos, remainSeconds, userMode, powerMode, nextFlag, temp, battery;
  // Field layout: DJI protocol_data_segment.md, "Camera Status Push" (1D02).
  CameraStatus(Uint8List p)
    : mode = p[0],
      status = p[1],
      resolution = p[2],
      fpsIdx = p[3],
      eis = p[4],
      recordSeconds = ByteData.sublistView(p).getUint16(5, Endian.little),
      photoRatio = p[8],
      timelapseTenths = ByteData.sublistView(p).getUint16(11, Endian.little),
      remainMb = ByteData.sublistView(p).getUint32(15, Endian.little),
      remainPhotos = ByteData.sublistView(p).getUint32(19, Endian.little),
      remainSeconds = ByteData.sublistView(p).getUint32(23, Endian.little),
      userMode = p[27],
      powerMode = p[28],
      nextFlag = p[29],
      temp = p[30],
      battery = p[37];

  static const _modes = {
    0x00: 'Slow-mo',
    0x01: 'Video',
    0x02: 'Timelapse',
    0x05: 'Photo',
    0x0A: 'Hyperlapse',
    0x1A: 'Live',
    0x23: 'Webcam',
    0x28: 'Night',
    0x34: 'Follow',
  };
  static const _res = {
    10: '1080p',
    16: '4K',
    45: '2.7K',
    66: '1080p 9:16',
    67: '2.7K 9:16',
    95: '2.7K 4:3',
    103: '4K 4:3',
    109: '4K 9:16',
  };
  static const _fps = {1: 24, 2: 25, 3: 30, 4: 48, 5: 50, 6: 60, 10: 100, 7: 120, 19: 200, 8: 240};
  static const _photoSize = {4: 'L', 3: 'M'};
  static const _eis = {0: 'Off', 1: 'RockSteady', 2: 'HorizonSteady', 3: 'RockSteady+', 4: 'HorizonBalancing'};
  static const _eisShort = {1: 'RS', 2: 'HS', 3: 'RS+', 4: 'HB'};
  static const _temp = {0: 'Normal', 1: 'Warm, can record', 2: 'Hot, cannot record', 3: 'Overheating, shutting down'};

  bool get recording => status == 0x03 || status == 0x05;
  // Free space, not minutes left: minutes are video-only and read 0 in other modes (false "card full").
  bool get cardLow => remainMb < 4096;
  bool get photo => mode == 0x05;
  String get modeName => userMode != 0 ? 'Custom $userMode' : baseModeName;
  String get baseModeName => _modes[mode] ?? 'Mode $mode';
  String get videoFormat => photo ? '$photoSize ${photoRatio == 1 ? '16:9' : '4:3'}' : '$resolutionName ${fpsName}fps';
  String get resolutionName => _res[resolution] ?? '?';
  String get fpsName => '${_fps[fpsIdx] ?? '?'}';
  String get photoSize => _photoSize[resolution] ?? '?';
  String get eisName => _eis[eis] ?? '?';
  String get tempName => _temp[temp] ?? '?';

  /// Short heat warning, or null at normal temperature.
  String? get heat => const {1: 'Warm', 2: 'Too hot to record', 3: 'Overheating'}[temp];
  bool get timelapse => mode == 0x02 || mode == 0x0A;

  /// Short settings label, e.g. "4K 30 HB" or "Slow-mo 1080p 240". Used to name custom presets.
  String get spec {
    final base = mode == 0x01 ? '' : '$baseModeName ';
    final tag = !photo && eis != 0 ? ' ${_eisShort[eis] ?? ''}' : '';
    return '$base${videoFormat.replaceAll('fps', '')}$tag'.trim();
  }

  /// False while the camera shows a quick-switch pick it hasn't applied yet (settings are stale then).
  bool get settled => nextFlag == 0;
}
