import '../../../core/utils/date_utils.dart';

class ChallengeProgress {
  const ChallengeProgress({
    required this.totalDays,
    required this.daysElapsed,
    required this.currentWeek,
    required this.totalWeeks,
  });

  final int totalDays;

  /// Days completed so far, clamped to `[0, totalDays]`.
  final int daysElapsed;

  /// 1-based week the user is currently in (clamped to [totalWeeks]),
  /// or 0 if the challenge starts in the future.
  final int currentWeek;
  final int totalWeeks;

  double get fraction => totalDays == 0 ? 0 : daysElapsed / totalDays;
  bool get isFinished => daysElapsed >= totalDays;
  bool get hasStarted => currentWeek > 0;
}

/// Calendar-based progress of a challenge that starts on [start] (day 1) and
/// lasts [weeks] weeks.
ChallengeProgress challengeProgress({
  required DateTime start,
  required int weeks,
  required DateTime now,
}) {
  final totalDays = weeks * 7;
  final dayIndex = calendarDaysBetween(start, now); // 0 on the start day
  if (dayIndex < 0) {
    return ChallengeProgress(
      totalDays: totalDays,
      daysElapsed: 0,
      currentWeek: 0,
      totalWeeks: weeks,
    );
  }
  final elapsed = (dayIndex).clamp(0, totalDays);
  final week = (dayIndex ~/ 7 + 1).clamp(1, weeks);
  return ChallengeProgress(
    totalDays: totalDays,
    daysElapsed: elapsed,
    currentWeek: week,
    totalWeeks: weeks,
  );
}

/// First day (inclusive) of challenge [week] (1-based) for a challenge that
/// starts on [start].
DateTime challengeWeekStart(DateTime start, int week) =>
    DateTime(start.year, start.month, start.day + 7 * (week - 1));

/// Whether [date] falls inside challenge [week].
bool isInChallengeWeek(DateTime start, int week, DateTime date) {
  final from = challengeWeekStart(start, week);
  final to = challengeWeekStart(start, week + 1);
  return !date.isBefore(from) && date.isBefore(to);
}
