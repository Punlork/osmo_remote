import 'dart:math';

/// One GPS point of a ride's track.
class TrackPoint {
  const TrackPoint(this.time, this.lat, this.lon, this.speedMps);
  final DateTime time;
  final double lat, lon, speedMps;

  List<Object> toJson() => [time.millisecondsSinceEpoch, lat, lon, speedMps];
  static TrackPoint fromJson(List<dynamic> j) =>
      TrackPoint(DateTime.fromMillisecondsSinceEpoch(j[0] as int), _d(j[1]), _d(j[2]), _d(j[3]));
}

/// A recording the camera made during the ride, by wall-clock time (the camera names its files by start time).
class Video {
  Video(this.start, [this.end]);
  final DateTime start;
  DateTime? end;

  Map<String, Object?> toJson() => {'start': start.millisecondsSinceEpoch, 'end': end?.millisecondsSinceEpoch};
  static Video fromJson(Map<String, dynamic> j) => Video(_t(j['start'])!, _t(j['end']));
}

/// A moment the rider bookmarked. [videoStart] is set when a video was recording at the time.
class Mark {
  Mark({required this.n, required this.time, this.lat, this.lon, this.videoStart, this.tag, this.place});
  final int n;
  final DateTime time;
  final double? lat, lon;
  final DateTime? videoStart;
  String? tag, place;

  /// How far into its video the mark is, or null when nothing was recording.
  Duration? get offset => videoStart == null ? null : time.difference(videoStart!);

  Map<String, Object?> toJson() => {
    'n': n,
    'time': time.millisecondsSinceEpoch,
    'lat': lat,
    'lon': lon,
    'videoStart': videoStart?.millisecondsSinceEpoch,
    'tag': tag,
    'place': place,
  };
  static Mark fromJson(Map<String, dynamic> j) => Mark(
    n: j['n'] as int,
    time: _t(j['time'])!,
    lat: (j['lat'] as num?)?.toDouble(),
    lon: (j['lon'] as num?)?.toDouble(),
    videoStart: _t(j['videoStart']),
    tag: j['tag'] as String?,
    place: j['place'] as String?,
  );
}

/// A ride: from the first recording (or mark) after connecting until End ride or 30 idle minutes.
class Ride {
  Ride({
    required this.id,
    required this.start,
    this.end,
    List<TrackPoint>? points,
    List<Mark>? marks,
    List<Video>? videos,
    this.distanceM = 0,
    this.topSpeedMps = 0,
    this.batteryStart,
    this.batteryEnd,
    List<(double, double)>? preview,
  }) : _preview = preview,
       points = points ?? [],
       marks = marks ?? [],
       videos = videos ?? [];

  final String id;
  final DateTime start;
  DateTime? end;
  final List<TrackPoint> points;
  final List<Mark> marks;
  final List<Video> videos;
  double distanceM, topSpeedMps;
  int? batteryStart, batteryEnd;
  final List<(double, double)>? _preview;

  /// Up to ~48 track positions for the history thumbnail; kept in the ride file so the list needs no track.
  List<(double, double)> get preview {
    if (points.isEmpty) return _preview ?? const [];
    final step = max(1, points.length ~/ 48);
    return [for (var i = 0; i < points.length; i += step) (points[i].lat, points[i].lon), (points.last.lat, points.last.lon)];
  }

  /// End time; a ride saved mid-way (app killed) ends at its last point or mark.
  DateTime get endOrLast =>
      end ??
      [start, if (points.isNotEmpty) points.last.time, if (marks.isNotEmpty) marks.last.time].reduce((a, b) => a.isAfter(b) ? a : b);

  Duration get duration => endOrLast.difference(start);

  /// Total time recorded; a video still running counts up to [at].
  Duration recorded(DateTime at) =>
      videos.fold(Duration.zero, (sum, v) => sum + (v.end ?? at).difference(v.start));

  /// Everything but the track, which is stored apart so the history list stays cheap to load.
  Map<String, Object?> metaJson() => {
    'id': id,
    'start': start.millisecondsSinceEpoch,
    'end': end?.millisecondsSinceEpoch,
    'distanceM': distanceM,
    'topSpeedMps': topSpeedMps,
    'batteryStart': batteryStart,
    'batteryEnd': batteryEnd,
    'marks': [for (final m in marks) m.toJson()],
    'videos': [for (final v in videos) v.toJson()],
    'preview': [for (final (lat, lon) in preview) [lat, lon]],
  };

  static Ride fromJson(Map<String, dynamic> j, [List<dynamic>? points]) => Ride(
    id: j['id'] as String,
    start: _t(j['start'])!,
    end: _t(j['end']),
    distanceM: _d(j['distanceM']),
    topSpeedMps: _d(j['topSpeedMps']),
    batteryStart: j['batteryStart'] as int?,
    batteryEnd: j['batteryEnd'] as int?,
    marks: [for (final m in j['marks'] as List) Mark.fromJson(m as Map<String, dynamic>)],
    videos: [for (final v in j['videos'] as List) Video.fromJson(v as Map<String, dynamic>)],
    points: [for (final p in points ?? const []) TrackPoint.fromJson(p as List)],
    preview: [for (final p in (j['preview'] as List?) ?? const []) (_d((p as List)[0]), _d(p[1]))],
  );
}

double _d(Object? v) => (v as num).toDouble();
DateTime? _t(Object? v) => v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
