import 'gps_fix.dart';

/// Model: the phone's GPS.
abstract interface class LocationRepository {
  Future<bool> get permitted;
  Future<bool> requestPermission();
  Future<void> start();
  Future<void> stop();

  /// The latest fix if it is younger than 3 s, otherwise null.
  GpsFix? get freshFix;
}
