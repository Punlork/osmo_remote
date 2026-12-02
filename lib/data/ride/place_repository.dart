import 'dart:convert';

import 'package:http/http.dart' as http;

/// Model: turns a position into a short place name, e.g. "Riverside Rd, Daun Penh".
abstract interface class PlaceRepository {
  /// Null when offline, rate-limited, or nothing useful is known.
  Future<String?> nameAt(double lat, double lon);
}

/// [PlaceRepository] using OpenStreetMap's Nominatim. Its policy: at most 1 request/s and an identifying User-Agent;
/// the caller spaces requests and caches results in the ride.
class NominatimPlaceRepository implements PlaceRepository {
  @override
  Future<String?> nameAt(double lat, double lon) async {
    try {
      final r = await http
          .get(
            Uri.https('nominatim.openstreetmap.org', '/reverse', {
              'format': 'jsonv2',
              'lat': '$lat',
              'lon': '$lon',
              'zoom': '17',
              'addressdetails': '1',
              'accept-language': 'en', // otherwise names come back in local script (Khmer)
            }),
            headers: {'User-Agent': 'OsmoRemote/1.0 (Android ride logger)'},
          )
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final a = (jsonDecode(r.body) as Map<String, dynamic>)['address'] as Map<String, dynamic>?;
      return a == null ? null : placeName(a);
    } catch (_) {
      return null; // offline or a bad reply: the mark just shows no place
    }
  }
}

/// "Road, District" from a Nominatim address, using the most specific parts that exist.
String? placeName(Map<String, dynamic> a) {
  String? first(List<String> keys) => keys.map((k) => a[k] as String?).firstWhere((v) => v != null, orElse: () => null);
  final road = first(['road', 'pedestrian', 'path', 'cycleway', 'neighbourhood']);
  final area = first(['suburb', 'city_district', 'quarter', 'village', 'town', 'city']);
  final parts = [?road, ?area];
  return parts.isEmpty ? null : parts.join(', ');
}
