import '../dji/dji_protocol.dart';
import '../location/gps_fix.dart';

enum ConnectStep { connecting, pairing }

enum CameraError { notFound, rejected, nothingToWake }

class CameraException implements Exception {
  CameraException(this.error);
  final CameraError error;
  @override
  String toString() => 'CameraException(${error.name})';
}

/// Model: talks to an Osmo Action camera. Cameras are identified by their Bluetooth address.
abstract interface class CameraRepository {
  Stream<CameraStatus> get statuses;

  Stream<void> get disconnects;
  bool get isConnected;

  /// Scans and returns the nearest camera's id, or null.
  Future<String?> find();

  /// Connects and pairs. [onStep] reports progress.
  Future<void> attach(String cameraId, {void Function(ConnectStep step)? onStep});

  /// Sends the wake broadcast; works up to ~30 min after the camera went to sleep.
  Future<void> wake(String cameraId);

  Future<void> setRecording(bool on);
  Future<void> quickSwitch();
  Future<void> switchMode(int mode);
  Future<void> sleep();
  Future<void> pushGps(GpsFix fix);
  Future<void> disconnect();
}
