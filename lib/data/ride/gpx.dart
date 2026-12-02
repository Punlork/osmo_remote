import 'ride.dart';

/// The ride as GPX 1.1: the track as one segment, marks as waypoints. Opens in Strava, Organic Maps, OsmAnd.
String rideToGpx(Ride ride) {
  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<gpx version="1.1" creator="Osmo Remote" xmlns="http://www.topografix.com/GPX/1/1">')
    ..writeln('  <metadata><time>${_iso(ride.start)}</time></metadata>');
  for (final m in ride.marks) {
    if (m.lat == null || m.lon == null) continue;
    final name = 'Mark ${m.n}${m.tag == null ? '' : ' · ${m.tag}'}';
    b.writeln('  <wpt lat="${m.lat}" lon="${m.lon}"><time>${_iso(m.time)}</time><name>${_esc(name)}</name></wpt>');
  }
  b
    ..writeln('  <trk><name>Ride ${_iso(ride.start)}</name><trkseg>')
    ..writeAll([for (final p in ride.points) '    <trkpt lat="${p.lat}" lon="${p.lon}"><time>${_iso(p.time)}</time></trkpt>\n'])
    ..writeln('  </trkseg></trk>')
    ..writeln('</gpx>');
  return b.toString();
}

String _iso(DateTime t) => t.toUtc().toIso8601String();

String _esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
