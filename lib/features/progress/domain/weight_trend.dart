/// A single body-weight observation.
class WeightEntry {
  const WeightEntry(this.recordedAt, this.weightKg);
  final DateTime recordedAt;
  final double weightKg;
}

/// Rolling 7-day average comparison.
class WeeklyWeightChange {
  const WeeklyWeightChange({
    required this.currentAverage,
    required this.previousAverage,
  });

  final double currentAverage;
  final double previousAverage;
  double get change => currentAverage - previousAverage;
}

double? _average(Iterable<double> values) {
  if (values.isEmpty) return null;
  return values.reduce((a, b) => a + b) / values.length;
}

/// Compares the average of entries in the last 7 days `(now-7d, now]` with
/// the 7 days before that `(now-14d, now-7d]`. Averages smooth out daily
/// water fluctuations. Returns null when either window has no data, rather
/// than inventing a comparison.
WeeklyWeightChange? weeklyWeightChange(
  List<WeightEntry> entries,
  DateTime now,
) {
  final currentStart = now.subtract(const Duration(days: 7));
  final previousStart = now.subtract(const Duration(days: 14));

  final current = _average(
    entries
        .where(
          (e) =>
              e.recordedAt.isAfter(currentStart) && !e.recordedAt.isAfter(now),
        )
        .map((e) => e.weightKg),
  );
  final previous = _average(
    entries
        .where(
          (e) =>
              e.recordedAt.isAfter(previousStart) &&
              !e.recordedAt.isAfter(currentStart),
        )
        .map((e) => e.weightKg),
  );
  if (current == null || previous == null) return null;
  return WeeklyWeightChange(currentAverage: current, previousAverage: previous);
}

/// Time windows offered by the weight chart.
enum WeightRange {
  month('1M', 30),
  quarter('3M', 90),
  year('1Y', 365),
  all('All', null);

  const WeightRange(this.label, this.days);
  final String label;

  /// Length of the window in days, or null for all data.
  final int? days;
}

/// One point of the weight chart: the raw weigh-in and the trend value
/// (average of all weigh-ins in the 7 days ending at this one).
class WeightTrendPoint {
  const WeightTrendPoint(this.recordedAt, this.weightKg, this.trendKg);
  final DateTime recordedAt;
  final double weightKg;
  final double trendKg;
}

/// Trend points for [entries] (oldest first) that fall inside [range]
/// ending at [now]. The 7-day average is computed over all entries, so the
/// first points of a window still average in the days just before it.
List<WeightTrendPoint> weightTrend(
  List<WeightEntry> entries,
  WeightRange range,
  DateTime now,
) {
  final sorted = [...entries]
    ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  final from = range.days == null
      ? null
      : now.subtract(Duration(days: range.days!));
  final points = <WeightTrendPoint>[];
  var windowStart = 0;
  var windowSum = 0.0;
  for (var i = 0; i < sorted.length; i++) {
    final e = sorted[i];
    windowSum += e.weightKg;
    final cutoff = e.recordedAt.subtract(const Duration(days: 7));
    while (!sorted[windowStart].recordedAt.isAfter(cutoff)) {
      windowSum -= sorted[windowStart].weightKg;
      windowStart++;
    }
    if (e.recordedAt.isAfter(now)) break;
    if (from != null && e.recordedAt.isBefore(from)) continue;
    points.add(
      WeightTrendPoint(
        e.recordedAt,
        e.weightKg,
        windowSum / (i - windowStart + 1),
      ),
    );
  }
  return points;
}
