import 'package:intl/intl.dart';

/// Formats a number with at most [maxDecimals] decimals, dropping trailing
/// zeros (e.g. 64.0 → "64", 64.25 → "64.3").
String formatNumber(num value, {int maxDecimals = 1}) {
  final fixed = value.toStringAsFixed(maxDecimals);
  if (!fixed.contains('.')) return fixed;
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Signed number, e.g. "+0.4" / "−1.2" / "0".
String formatSigned(num value, {int maxDecimals = 1}) {
  final rounded = double.parse(value.toStringAsFixed(maxDecimals));
  if (rounded == 0) return '0';
  final body = formatNumber(rounded.abs(), maxDecimals: maxDecimals);
  return rounded > 0 ? '+$body' : '−$body';
}

String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
  return '${d.inMinutes}m';
}

/// Compact duration for holds/rest, e.g. "45s", "1m 30s".
String formatSeconds(int seconds) {
  if (seconds < 60) return '${seconds}s';
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return s == 0 ? '${m}m' : '${m}m ${s}s';
}

String formatShortDate(DateTime date) => DateFormat('EEE d MMM').format(date);

String formatLongDate(DateTime date) => DateFormat('EEEE, d MMMM').format(date);

String formatRelativeDay(DateTime date, DateTime now) {
  final a = DateTime(date.year, date.month, date.day);
  final b = DateTime(now.year, now.month, now.day);
  final diff = DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff > 1 && diff < 7) return '$diff days ago';
  return formatShortDate(date);
}

String weekdayName(int isoWeekday) => const [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
][isoWeekday - 1];

/// "1 exercise", "3 exercises".
String pluralExercises(int n) => n == 1 ? '1 exercise' : '$n exercises';
