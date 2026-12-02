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

/// Wall-clock time, 12-hour: "2:32 PM", or "2:32:28 PM" with [seconds].
String formatTime(DateTime t, {bool seconds = false}) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  String two(int v) => v.toString().padLeft(2, '0');
  return '$h:${two(t.minute)}${seconds ? ':${two(t.second)}' : ''} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// "Tue 2 Dec".
String formatDay(DateTime t) =>
    '${const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][t.weekday - 1]} ${t.day} '
    '${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][t.month - 1]}';

/// Kilometres with one decimal, from metres.
String formatKm(double metres) => (metres / 1000).toStringAsFixed(1);
