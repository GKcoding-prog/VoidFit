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
