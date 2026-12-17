import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/features/progress/domain/weight_goal.dart';

WeightGoalProgress g(double start, double now, double target) =>
    WeightGoalProgress(startKg: start, currentKg: now, targetKg: target);

void main() {
  test('gaining: partway there', () {
    final p = g(64, 67, 70);
    expect(p.isGain, isTrue);
    expect(p.fraction, closeTo(0.5, 1e-9));
    expect(p.remainingKg, 3);
    expect(p.reached, isFalse);
  });

  test('losing: remaining is negative', () {
    final p = g(90, 85, 80);
    expect(p.isGain, isFalse);
    expect(p.fraction, closeTo(0.5, 1e-9));
    expect(p.remainingKg, -5);
  });

  test('reached or overshot clamps to done', () {
    expect(g(64, 70, 70).reached, isTrue);
    final over = g(64, 72, 70);
    expect(over.reached, isTrue);
    expect(over.fraction, 1);
    expect(over.remainingKg, 0);
    final lose = g(90, 78, 80);
    expect(lose.reached, isTrue);
    expect(lose.fraction, 1);
  });

  test('moving the wrong way is 0 progress, never negative', () {
    expect(g(64, 62, 70).fraction, 0);
    expect(g(90, 93, 80).fraction, 0);
    expect(g(64, 62, 70).remainingKg, 8);
  });

  test('target within 0.5 kg of the start is maintenance', () {
    final p = g(64, 64.3, 64.2);
    expect(p.isMaintenance, isTrue);
    expect(p.reached, isFalse);
    expect(p.fraction, 1);
    expect(p.remainingKg, 0);
  });
}
