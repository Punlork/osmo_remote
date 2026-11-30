/// "1h 42m" or "9 min".
String formatDuration(int seconds) {
  final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60;
  return h > 0 ? '${h}h ${m}m' : '$m min';
}

/// Recording timer: "01:05", or "1:02:05" past an hour.
String formatClock(int s) {
  final mmss = '${(s % 3600 ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  return s >= 3600 ? '${s ~/ 3600}:$mmss' : mmss;
}
