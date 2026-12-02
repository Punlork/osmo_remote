import 'ride.dart';

/// Model: rides saved on this phone.
abstract interface class RideRepository {
  /// All rides, newest first, without their GPS tracks.
  Future<List<Ride>> list();

  /// One ride with its track, or null if it is gone.
  Future<Ride?> load(String id);

  Future<void> save(Ride ride);
  Future<void> delete(String id);
}
