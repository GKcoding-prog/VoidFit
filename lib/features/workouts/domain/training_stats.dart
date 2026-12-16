import '../../../core/utils/date_utils.dart';

/// Consecutive calendar days with at least one completed workout, ending
/// today — or yesterday, so an unfinished day doesn't break the streak.
int trainingStreak(Iterable<DateTime> completedAt, DateTime now) {
  final days = completedAt.map((d) => d.startOfDay).toSet();
  var cursor = now.startOfDay;
  if (!days.contains(cursor)) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    if (!days.contains(cursor)) return 0;
  }
  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return streak;
}

/// Number of completed sessions in the ISO week (Mon–Sun) containing [now].
int sessionsThisWeek(Iterable<DateTime> completedAt, DateTime now) {
  final start = now.startOfWeek;
  final end = DateTime(start.year, start.month, start.day + 7);
  return completedAt.where((d) => !d.isBefore(start) && d.isBefore(end)).length;
}

/// A training day that has a weekday assigned in the active plan.
class ScheduledDay {
  const ScheduledDay({
    required this.dayId,
    required this.name,
    required this.weekday,
    required this.exerciseCount,
  });

  final int dayId;
  final String name;

  /// ISO weekday, 1 = Monday.
  final int weekday;
  final int exerciseCount;
}

class UpcomingSession {
  const UpcomingSession(this.day, this.date);
  final ScheduledDay day;
  final DateTime date;
}

/// Next scheduled day on or after today. Today's day is skipped if it was
/// already completed ([completedTodayDayIds]).
UpcomingSession? nextScheduledSession(
  List<ScheduledDay> schedule,
  DateTime now, {
  Set<int> completedTodayDayIds = const {},
}) {
  if (schedule.isEmpty) return null;
  final today = now.startOfDay;
  for (var offset = 0; offset < 8; offset++) {
    final date = DateTime(today.year, today.month, today.day + offset);
    final candidates = schedule
        .where((d) => d.weekday == date.weekday)
        .where((d) => offset != 0 || !completedTodayDayIds.contains(d.dayId))
        .toList();
    if (candidates.isNotEmpty) return UpcomingSession(candidates.first, date);
  }
  return null;
}
