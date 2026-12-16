/// Calendar helpers. All functions operate in local time.
extension DateOnly on DateTime {
  /// Midnight at the start of this date.
  DateTime get startOfDay => DateTime(year, month, day);

  /// Midnight at the start of the following date (DST-safe).
  DateTime get startOfNextDay => DateTime(year, month, day + 1);

  /// Monday 00:00 of the ISO week containing this date.
  DateTime get startOfWeek => DateTime(year, month, day - (weekday - 1));

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}

/// Whole calendar days between two dates (ignores time of day and DST).
int calendarDaysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}
