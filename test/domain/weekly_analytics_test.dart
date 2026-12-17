import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/features/workouts/domain/personal_records.dart';
import 'package:voidfit/features/workouts/domain/weekly_analytics.dart';

SetPerformance set(int session, DateTime at, {int reps = 10, double kg = 0}) =>
    SetPerformance(
      sessionId: session,
      exerciseId: 1,
      exerciseName: 'Pull-up',
      performedAt: at,
      repetitions: reps,
      addedWeightKg: kg,
    );

void main() {
  // Wednesday 16 Dec 2026; its week starts Monday 14 Dec.
  final now = DateTime(2026, 12, 16, 12);

  test('returns the requested number of weeks, oldest first, zero-filled', () {
    final weeks = weeklyBuckets([], now, weeks: 4);
    expect(weeks.map((w) => w.weekStart), [
      DateTime(2026, 11, 23),
      DateTime(2026, 11, 30),
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 14),
    ]);
    expect(weeks.every((w) => w.sets == 0 && w.sessions == 0), isTrue);
  });

  test('groups by week, counts distinct sessions, sums reps and load', () {
    final weeks = weeklyBuckets(
      [
        set(1, DateTime(2026, 12, 14, 8), reps: 8, kg: 10),
        set(1, DateTime(2026, 12, 14, 8, 5), reps: 6, kg: 10),
        set(2, DateTime(2026, 12, 15, 8)),
        set(3, DateTime(2026, 12, 13, 20), reps: 5), // Sunday, previous week
      ],
      now,
      weeks: 2,
    );
    expect(weeks[1].sessions, 2);
    expect(weeks[1].sets, 3);
    expect(weeks[1].reps, 24);
    expect(weeks[1].loadKgReps, 140);
    expect(weeks[0].sessions, 1);
    expect(weeks[0].reps, 5);
  });

  test('ignores sets outside the window', () {
    final weeks = weeklyBuckets(
      [
        set(1, DateTime(2026, 1, 5)),
        set(2, DateTime(2026, 12, 21, 9)), // next week
      ],
      now,
      weeks: 3,
    );
    expect(weeks.fold<int>(0, (a, w) => a + w.sets), 0);
  });

  test('percentChange needs a baseline', () {
    expect(percentChange(5, 0), isNull);
    expect(percentChange(6, 4), 50);
    expect(percentChange(2, 4), -50);
  });
}
