import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/features/transformation/domain/challenge_progress.dart';

void main() {
  final start = DateTime(2026, 12, 1);
  ChallengeProgress at(DateTime now) =>
      challengeProgress(start: start, weeks: 7, now: now);

  test('start day is week 1 with nothing elapsed', () {
    final p = at(DateTime(2026, 12, 1, 20));
    expect(p.currentWeek, 1);
    expect(p.daysElapsed, 0);
    expect(p.totalDays, 49);
    expect(p.isFinished, isFalse);
  });

  test('day 8 is week 2', () {
    expect(at(DateTime(2026, 12, 8)).currentWeek, 2);
  });

  test('finishes after 49 days and clamps', () {
    final p = at(DateTime(2027, 3, 1));
    expect(p.isFinished, isTrue);
    expect(p.currentWeek, 7);
    expect(p.fraction, 1);
  });

  test('future start has not started', () {
    final p = at(DateTime(2026, 11, 30));
    expect(p.hasStarted, isFalse);
    expect(p.daysElapsed, 0);
  });
}
