import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/features/workouts/domain/training_stats.dart';

void main() {
  // Wednesday 16 Dec 2026, 18:00.
  final now = DateTime(2026, 12, 16, 18);
  DateTime day(int d, [int h = 10]) => DateTime(2026, 12, d, h);

  group('trainingStreak', () {
    test('is zero with no workouts', () {
      expect(trainingStreak([], now), 0);
    });

    test('counts consecutive days ending today', () {
      expect(trainingStreak([day(14), day(15), day(16)], now), 3);
    });

    test('continues from yesterday when today has no workout yet', () {
      expect(trainingStreak([day(14), day(15)], now), 2);
    });

    test('breaks on a missed day', () {
      expect(trainingStreak([day(12), day(14), day(15)], now), 2);
    });

    test('is zero when the last workout was two days ago', () {
      expect(trainingStreak([day(13), day(14)], now), 0);
    });

    test('counts multiple sessions on one day once', () {
      expect(trainingStreak([day(16, 7), day(16, 19), day(15)], now), 2);
    });
  });

  group('sessionsThisWeek', () {
    test('counts only Monday–Sunday of the current week', () {
      final times = [
        day(13), // Sunday of previous week
        day(14, 0), // Monday 00:00
        day(16),
        day(20, 23), // Sunday
        day(21), // next Monday
      ];
      expect(sessionsThisWeek(times, now), 3);
    });
  });

  group('nextScheduledSession', () {
    const mon = ScheduledDay(
      dayId: 1,
      name: 'Pull',
      weekday: 1,
      exerciseCount: 5,
    );
    const wed = ScheduledDay(
      dayId: 2,
      name: 'Push',
      weekday: 3,
      exerciseCount: 4,
    );
    const fri = ScheduledDay(
      dayId: 3,
      name: 'Legs',
      weekday: 5,
      exerciseCount: 4,
    );

    test('returns null without a schedule', () {
      expect(nextScheduledSession([], now), isNull);
    });

    test('returns today when scheduled and not yet done', () {
      final next = nextScheduledSession([mon, wed, fri], now)!;
      expect(next.day.name, 'Push');
      expect(next.date, DateTime(2026, 12, 16));
    });

    test('skips today once completed', () {
      final next = nextScheduledSession(
        [mon, wed, fri],
        now,
        completedTodayDayIds: {2},
      )!;
      expect(next.day.name, 'Legs');
      expect(next.date, DateTime(2026, 12, 18));
    });

    test('wraps around to next week', () {
      final next = nextScheduledSession([mon], now)!;
      expect(next.date, DateTime(2026, 12, 21));
    });
  });
}
