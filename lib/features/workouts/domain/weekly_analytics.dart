import '../../../core/utils/date_utils.dart';
import 'personal_records.dart';

/// Training totals for one ISO week (Mon–Sun).
class WeekBucket {
  const WeekBucket({
    required this.weekStart,
    required this.sessions,
    required this.sets,
    required this.reps,
    required this.loadKgReps,
  });

  final DateTime weekStart;
  final int sessions;
  final int sets;
  final int reps;

  /// Σ (added weight × reps) over weighted sets — external load only; no
  /// bodyweight formula is assumed.
  final double loadKgReps;
}

/// Buckets [sets] into the [weeks] ISO weeks ending with the week of [now],
/// oldest first. Weeks without training are present with zero totals.
List<WeekBucket> weeklyBuckets(
  Iterable<SetPerformance> sets,
  DateTime now, {
  int weeks = 8,
}) {
  final thisWeek = now.startOfWeek;
  final starts = [
    for (var i = weeks - 1; i >= 0; i--)
      DateTime(thisWeek.year, thisWeek.month, thisWeek.day - 7 * i),
  ];
  final sessionIds = [for (final _ in starts) <int>{}];
  final setCounts = List.filled(weeks, 0);
  final reps = List.filled(weeks, 0);
  final load = List.filled(weeks, 0.0);

  for (final s in sets) {
    final index = starts.lastIndexWhere((w) => !s.performedAt.isBefore(w));
    if (index < 0) continue;
    final end = DateTime(
      starts[index].year,
      starts[index].month,
      starts[index].day + 7,
    );
    if (!s.performedAt.isBefore(end)) continue; // in the future
    sessionIds[index].add(s.sessionId);
    setCounts[index]++;
    final r = s.repetitions ?? 0;
    reps[index] += r;
    load[index] += s.addedWeightKg * r;
  }
  return [
    for (var i = 0; i < weeks; i++)
      WeekBucket(
        weekStart: starts[i],
        sessions: sessionIds[i].length,
        sets: setCounts[i],
        reps: reps[i],
        loadKgReps: load[i],
      ),
  ];
}

/// Percentage change of [current] vs [previous]; null when there is no
/// baseline to compare against.
double? percentChange(num current, num previous) =>
    previous == 0 ? null : (current - previous) / previous * 100;
