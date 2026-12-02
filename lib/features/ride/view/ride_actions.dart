import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/ride/gpx.dart';
import '../../../data/ride/ride.dart';

/// Opens the phone's share sheet with the ride as a .gpx file (Strava, Organic Maps, OsmAnd…).
Future<void> shareGpx(Ride ride) async {
  final t = ride.start;
  String two(int v) => v.toString().padLeft(2, '0');
  final file = File(
    '${(await getTemporaryDirectory()).path}/ride-${t.year}-${two(t.month)}-${two(t.day)}-${two(t.hour)}${two(t.minute)}.gpx',
  );
  await file.writeAsString(rideToGpx(ride));
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'application/gpx+xml')]));
}

/// Opens Google Maps (app if installed, else the browser) at one position. False if nothing could open it.
Future<bool> openInGoogleMaps(double lat, double lon) => launchUrl(
  Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$lat,$lon'}),
  mode: LaunchMode.externalApplication,
);
