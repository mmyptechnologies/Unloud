import 'package:intl/intl.dart';

/// `42m`, `1h 12m`, `2h 04m`. Hours > 0 pad minutes to two digits.
String formatMinutes(int minutes) {
  final m = minutes < 0 ? 0 : minutes;
  if (m < 60) return '${m}m';
  final h = m ~/ 60;
  final r = m % 60;
  return '${h}h ${r.toString().padLeft(2, '0')}m';
}

/// Signed delta, e.g. `−2h 10m` or `+15m` (uses a real minus sign).
String formatMinutesDelta(int minutes) =>
    '${minutes < 0 ? '−' : '+'}${formatMinutes(minutes.abs())}';

/// `THU · 3 DEC`
String formatDayHeader(DateTime d) =>
    '${DateFormat('EEE').format(d)} · ${d.day} ${DateFormat('MMM').format(d)}'
        .toUpperCase();

/// `THU 3 DEC`
String formatReceiptDate(DateTime d) =>
    '${DateFormat('EEE').format(d)} ${d.day} ${DateFormat('MMM').format(d)}'
        .toUpperCase();

/// Minutes since midnight → `11:00 PM`.
String formatClock(int minutesOfDay) {
  final h = (minutesOfDay ~/ 60) % 24;
  final m = minutesOfDay % 60;
  return DateFormat('h:mm a').format(DateTime(2000, 1, 1, h, m));
}

/// `24:00` from seconds.
String formatCountdown(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:'
      '${(s % 60).toString().padLeft(2, '0')}';
}

/// ISO weekday (1 = Mon … 7 = Sun) sets → `Daily`, `Mon–Fri`, `Mon–Sat`,
/// `Weekends`, or a list like `Mon, Wed, Fri`.
String formatDays(Set<int> days) {
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  if (days.length == 7) return 'Daily';
  if (days.isEmpty) return 'Never';
  if (days.length == 2 && days.containsAll({6, 7})) return 'Weekends';
  final sorted = days.toList()..sort();
  final contiguous = sorted.last - sorted.first == sorted.length - 1;
  if (contiguous && sorted.length >= 3) {
    return '${names[sorted.first - 1]}–${names[sorted.last - 1]}';
  }
  return sorted.map((d) => names[d - 1]).join(', ');
}

/// `11:00 PM – 7:00 AM`, or `7:00 – 9:00 AM` when both share AM/PM.
String formatTimeRange(int start, int end) {
  final a = formatClock(start);
  final b = formatClock(end);
  final sameHalf = (start ~/ 720) == (end ~/ 720) && end > start;
  if (sameHalf) return '${a.substring(0, a.length - 3)} – $b';
  return '$a – $b';
}
