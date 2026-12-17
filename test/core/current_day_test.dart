import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/utils/current_day.dart';

void main() {
  rolloverTests();
  test('untilNextMidnight counts to the next local midnight plus a margin', () {
    expect(
      untilNextMidnight(DateTime(2026, 12, 16, 23, 59, 30)),
      const Duration(seconds: 31),
    );
    expect(
      untilNextMidnight(DateTime(2026, 12, 16, 0, 0, 0)),
      const Duration(hours: 24, seconds: 1),
    );
  });

  test('handles month and year rollover', () {
    expect(
      untilNextMidnight(DateTime(2026, 12, 31, 23, 0)),
      const Duration(hours: 1, seconds: 1),
    );
  });
}

void rolloverTests() {
  testWidgets('currentDay changes at midnight and the clock follows', (
    tester,
  ) async {
    var wall = DateTime(2026, 12, 16, 23, 59, 50);
    final container = ProviderContainer(
      overrides: [wallClockProvider.overrideWithValue(() => wall)],
    );
    addTearDown(container.dispose);
    final days = <DateTime>[];
    container.listen(
      currentDayProvider,
      (_, next) => days.add(next),
      fireImmediately: true,
    );
    expect(days, [DateTime(2026, 12, 16)]);

    // Still the same day just before the timer fires.
    wall = DateTime(2026, 12, 16, 23, 59, 55);
    await tester.pump(const Duration(seconds: 5));
    expect(days, hasLength(1));

    // Midnight passes.
    wall = DateTime(2026, 12, 17, 0, 0, 2);
    await tester.pump(const Duration(seconds: 7));
    expect(days.last, DateTime(2026, 12, 17));
  });

  testWidgets('resuming the app on a new day refreshes it', (tester) async {
    var wall = DateTime(2026, 12, 16, 12);
    final container = ProviderContainer(
      overrides: [wallClockProvider.overrideWithValue(() => wall)],
    );
    addTearDown(container.dispose);
    final days = <DateTime>[];
    container.listen(
      currentDayProvider,
      (_, next) => days.add(next),
      fireImmediately: true,
    );

    wall = DateTime(2026, 12, 18, 7); // phone slept through midnight
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(days.last, DateTime(2026, 12, 18));
  });
}
