import 'package:flutter/foundation.dart';

import '../../data/ride/place_repository.dart';
import '../../data/ride/ride.dart';
import '../../data/ride/ride_repository.dart';

/// Pure Dart: saved rides for the history list and the summary (tags, place names).
class RidesPresenter extends ChangeNotifier {
  RidesPresenter(this._rides, this._places);
  final RideRepository _rides;
  final PlaceRepository _places;

  /// Newest first, without tracks. Empty until [refresh] finishes.
  List<Ride> rides = const [];
  bool loaded = false;

  Future<void> refresh() async {
    try {
      rides = await _rides.list();
    } catch (_) {
      // Folder unreadable: show what we have instead of a blank screen forever.
    }
    loaded = true;
    notifyListeners();
  }

  /// The full ride with its track, for the summary and map.
  Future<Ride?> load(String id) => _rides.load(id);

  /// Tapping the selected tag again clears it.
  Future<void> tag(Ride ride, Mark mark, String tag) async {
    mark.tag = mark.tag == tag ? null : tag;
    notifyListeners();
    await _rides.save(ride);
  }

  /// Looks up place names for marks that have none, one per second (Nominatim's limit), and saves them with the ride.
  Future<void> fillPlaces(Ride ride) async {
    var asked = false, found = false;
    for (final m in ride.marks) {
      if (m.place != null || m.lat == null || m.lon == null) continue;
      if (asked) await Future<void>.delayed(const Duration(milliseconds: 1100));
      asked = true;
      final name = await _places.nameAt(m.lat!, m.lon!);
      if (name == null) break; // offline: the next time the summary opens tries again
      m.place = name;
      found = true;
      notifyListeners();
    }
    if (found) await _rides.save(ride);
  }
}
