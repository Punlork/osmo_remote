import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'gps_fix.dart';
import 'location_repository.dart';

/// [LocationRepository] backed by the geolocator plugin.
class GeolocatorLocationRepository implements LocationRepository {
  StreamSubscription<Position>? _sub;
  Position? _fix;

  @override
  Future<bool> get permitted async {
    final p = await Geolocator.checkPermission();
    return p == LocationPermission.always || p == LocationPermission.whileInUse;
  }

  @override
  Future<bool> requestPermission() async {
    if (await permitted) return true;
    await Geolocator.requestPermission();
    return permitted;
  }

  @override
  Future<void> start() async {
    if (_sub != null || !await permitted) return;
    _sub =
        Geolocator.getPositionStream(
          locationSettings: AndroidSettings(
            accuracy: LocationAccuracy.best,
            intervalDuration: const Duration(seconds: 1),
          ),
        ).listen(
          (p) => _fix = p,
          // A dead stream must not block the next start() (Android can end it, e.g. after the app is swiped away).
          onError: (_) => _drop(),
          onDone: _drop,
        );
  }

  void _drop() {
    _sub = null;
    _fix = null;
  }

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _fix = null;
  }

  @override
  GpsFix? get freshFix {
    final p = _fix;
    if (p == null || DateTime.now().difference(p.timestamp) > const Duration(seconds: 3)) return null;
    return GpsFix(
      time: p.timestamp,
      lat: p.latitude,
      lon: p.longitude,
      altitudeM: p.altitude,
      speedMps: p.speed < 0 ? 0 : p.speed,
      headingDeg: p.heading,
      hAccuracyM: p.accuracy,
      vAccuracyM: p.altitudeAccuracy,
      speedAccuracyMps: p.speedAccuracy,
      satellites: p is AndroidPosition ? p.satellitesUsedInFix.round() : 0,
    );
  }
}
