/// Progress from a starting weight towards a target weight, in either
/// direction (losing or gaining) — the app doesn't assume which is the goal.
class WeightGoalProgress {
  const WeightGoalProgress({
    required this.startKg,
    required this.currentKg,
    required this.targetKg,
  });

  final double startKg;
  final double currentKg;
  final double targetKg;

  /// Within half a kilo of the starting weight there is no meaningful
  /// distance to travel, so the goal counts as maintaining.
  bool get isMaintenance => (targetKg - startKg).abs() < 0.5;

  bool get isGain => targetKg > startKg;

  /// Signed kilograms still to go: positive = gain, negative = lose.
  /// Zero once the target has been reached or passed.
  double get remainingKg {
    if (isMaintenance) return 0;
    final remaining = targetKg - currentKg;
    if (isGain ? remaining <= 0 : remaining >= 0) return 0;
    return remaining;
  }

  bool get reached => !isMaintenance && remainingKg == 0;

  /// 0..1 share of the distance from start to target covered so far. Moving
  /// the wrong way counts as 0, never negative.
  double get fraction {
    if (isMaintenance) return 1;
    final done = (currentKg - startKg) / (targetKg - startKg);
    return done.clamp(0.0, 1.0);
  }
}
