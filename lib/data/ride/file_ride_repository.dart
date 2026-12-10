import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'ride.dart';
import 'ride_repository.dart';

/// [RideRepository] as JSON files in the app's documents folder: `<id>.json` (ride) and `<id>.track.json` (GPS track).
class FileRideRepository implements RideRepository {
  int _tmpSeq = 0;

  Future<Directory> get _dir async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/rides');
    return d.create(recursive: true);
  }

  @override
  Future<List<Ride>> list() async {
    final rides = <Ride>[];
    await for (final f in (await _dir).list()) {
      if (f is! File || !f.path.endsWith('.json') || f.path.endsWith('.track.json')) continue;
      try {
        rides.add(Ride.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>));
      } catch (_) {
        // A half-written or old-format file must not hide every other ride.
      }
    }
    return rides..sort((a, b) => b.start.compareTo(a.start));
  }

  @override
  Future<Ride?> load(String id) async {
    final dir = await _dir;
    final meta = File('${dir.path}/$id.json');
    if (!await meta.exists()) return null;
    final track = File('${dir.path}/$id.track.json');
    return Ride.fromJson(
      jsonDecode(await meta.readAsString()) as Map<String, dynamic>,
      await track.exists() ? jsonDecode(await track.readAsString()) as List : null,
    );
  }

  @override
  Future<void> save(Ride ride) async {
    final dir = await _dir;
    // A ride from the list has no track loaded; saving it must not wipe the track on disk.
    final trackless = ride.points.isEmpty && ride.preview.isNotEmpty;
    // Track first: a ride file is only listed once its track is on disk.
    if (!trackless) {
      await _write(File('${dir.path}/${ride.id}.track.json'), jsonEncode([for (final p in ride.points) p.toJson()]));
    }
    await _write(File('${dir.path}/${ride.id}.json'), jsonEncode(ride.metaJson()));
  }

  /// Write to a temp file and rename, so a crash never leaves a half-written ride.
  Future<void> _write(File f, String text) async {
    final tmp = File('${f.path}.${_tmpSeq++}.tmp'); // own name per save: two saves at once must not share one temp file
    await tmp.writeAsString(text, flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<void> delete(String id) async {
    final dir = await _dir;
    for (final name in ['$id.json', '$id.track.json']) {
      final f = File('${dir.path}/$name');
      if (await f.exists()) await f.delete();
    }
  }
}
