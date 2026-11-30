/// One phone GPS reading, independent of the location plugin.
class GpsFix {
  const GpsFix({
    required this.time,
    required this.lat,
    required this.lon,
    required this.altitudeM,
    required this.speedMps,
    required this.headingDeg,
    required this.hAccuracyM,
    required this.vAccuracyM,
    required this.speedAccuracyMps,
    required this.satellites,
  });

  final DateTime time;
  final double lat, lon, altitudeM, speedMps, headingDeg, hAccuracyM, vAccuracyM, speedAccuracyMps;
  final int satellites;
}
