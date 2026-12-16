import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/features/progress/domain/weight_trend.dart';

void main() {
  final now = DateTime(2026, 12, 16, 9);
  WeightEntry e(int daysAgo, double kg) =>
      WeightEntry(now.subtract(Duration(days: daysAgo)), kg);

  test('returns null without data in both windows', () {
    expect(weeklyWeightChange([], now), isNull);
    expect(weeklyWeightChange([e(1, 64)], now), isNull);
    expect(weeklyWeightChange([e(10, 64)], now), isNull);
  });

  test('compares 7-day averages', () {
    final change = weeklyWeightChange([
      e(13, 63.0),
      e(9, 63.4),
      e(5, 64.0),
      e(1, 64.4),
    ], now)!;
    expect(change.previousAverage, closeTo(63.2, 1e-9));
    expect(change.currentAverage, closeTo(64.2, 1e-9));
    expect(change.change, closeTo(1.0, 1e-9));
  });

  test('ignores entries older than 14 days and in the future', () {
    final change = weeklyWeightChange([
      e(30, 80),
      e(10, 64),
      e(2, 65),
      e(-1, 90),
    ], now)!;
    expect(change.change, closeTo(1, 1e-9));
  });

  group('weightTrend', () {
    test('averages the 7 days ending at each weigh-in', () {
      final points = weightTrend(
        [e(20, 70), e(6, 64), e(4, 66), e(2, 68)],
        WeightRange.all,
        now,
      );
      expect(points.map((p) => p.trendKg), [70, 64, 65, 66]);
      expect(points.map((p) => p.weightKg), [70, 64, 66, 68]);
    });

    test('window uses earlier data for its first points', () {
      final points = weightTrend(
        [e(33, 60), e(29, 62), e(1, 70)],
        WeightRange.month,
        now,
      );
      expect(points, hasLength(2));
      expect(points.first.trendKg, 61);
      expect(points.last.trendKg, 70);
    });

    test('drops future entries and handles empty input', () {
      expect(weightTrend([], WeightRange.year, now), isEmpty);
      final points = weightTrend([e(1, 64), e(-1, 90)], WeightRange.all, now);
      expect(points, hasLength(1));
    });
  });
}
