import 'dart:math';

import '../../data/dji/dji_protocol.dart';
import '../../data/location/gps_fix.dart';
import '../../data/ride/ride.dart';

/// Pure Dart: builds the current [Ride] from camera statuses, GPS fixes and marks. Times come from the caller.
class RideTracker {
  Ride? ride;
  DateTime _lastActive = DateTime(0), _openedAt = DateTime(0);
  int? _battery;

  /// A ride ends by itself after this long with no movement and no recording.
  static const idleLimit = Duration(minutes: 30);
  static const _movingMps = 1.5; // walking pace; slower is GPS drift at a standstill
  static const _maxAccuracyM = 30.0; // worse fixes would add fake distance
  static const _sameVideo = Duration(seconds: 5); // start-time jitter between status pushes
  static const _settle = Duration(seconds: 10); // the camera's first pushes after a start can carry a stale timer

  bool get active => ride != null;
  Video? get _openVideo => ride?.videos.where((v) => v.end == null).lastOrNull;

  void status(CameraStatus s, DateTime now) {
    _battery = s.battery;
    if (s.recording) {
      final r = ride ?? _start(now);
      // The camera names files by start time; recordSeconds tells us when this one began.
      final startedAt = now.subtract(Duration(seconds: s.recordSeconds));
      final open = _openVideo;
      if (open == null || startedAt.difference(open.start).abs() > _sameVideo) {
        if (open != null && now.difference(_openedAt) < _settle) {
          r.videos.remove(open); // same start, corrected timer: not a second video
        } else {
          open?.end = now; // a new video started while we weren't watching (e.g. during a dropout)
        }
        r.videos.add(Video(startedAt));
        _openedAt = now;
      }
      _lastActive = now;
    } else if (_openVideo != null) {
      _openVideo!.end = now;
      _lastActive = now; // stopping a video counts as activity: idle time starts here
    }
    ride?.batteryEnd = s.battery;
  }

  void fix(GpsFix f, DateTime now) {
    final r = ride;
    if (r == null || f.hAccuracyM > _maxAccuracyM) return;
    final p = TrackPoint(f.time, f.lat, f.lon, f.speedMps);
    // Standing still, GPS jitter would add fake distance: only count steps made while moving.
    if (r.points.isNotEmpty && f.speedMps >= _movingMps) r.distanceM += distanceM(r.points.last, p);
    r.points.add(p);
    // Standing still, GPS reports a few km/h of noise; only speeds well above its own error count as top speed.
    if (f.speedMps >= _movingMps && f.speedMps > 2 * f.speedAccuracyMps) r.topSpeedMps = max(r.topSpeedMps, f.speedMps);
    if (f.speedMps >= _movingMps) _lastActive = now;
  }

  /// Bookmarks [now]; starts a ride if none is running. Position: [fix] if fresh, else the last track point.
  Mark mark(DateTime now, GpsFix? fix) {
    final r = ride ?? _start(now);
    final last = r.points.lastOrNull;
    final m = Mark(
      n: r.marks.length + 1,
      time: now,
      lat: fix?.lat ?? last?.lat,
      lon: fix?.lon ?? last?.lon,
      videoStart: _openVideo?.start,
    );
    r.marks.add(m);
    _lastActive = now;
    return m;
  }

  /// True once [idleLimit] has passed with no movement, no recording and no mark.
  bool idle(DateTime now) => ride != null && _openVideo == null && now.difference(_lastActive) >= idleLimit;

  /// When the rider was last active; an idle ride ends here, not 30 minutes later.
  DateTime get lastActive => _lastActive;

  Ride end(DateTime at) {
    final r = ride!;
    _openVideo?.end = at;
    r.end = at;
    ride = null;
    return r;
  }

  Ride _start(DateTime now) {
    _lastActive = now;
    return ride = Ride(id: '${now.millisecondsSinceEpoch}', start: now, batteryStart: _battery, batteryEnd: _battery);
  }
}

/// Great-circle distance in metres.
double distanceM(TrackPoint a, TrackPoint b) {
  const r = 6371000.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(b.lat - a.lat), dLon = rad(b.lon - a.lon);
  final h = sin(dLat / 2) * sin(dLat / 2) + cos(rad(a.lat)) * cos(rad(b.lat)) * sin(dLon / 2) * sin(dLon / 2);
  return 2 * r * asin(sqrt(h));
}
