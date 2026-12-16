import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voidfit/app/app.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/core/database/database_providers.dart';
import 'package:voidfit/features/nutrition/presentation/widgets/macro_meter.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 16, 9);

  /// Scrolls [scrollable] (default: the first vertical one) until [finder]
  /// is built and visible.
  Future<void> scrollTo(
    WidgetTester tester,
    Finder finder, {
    Finder? scrollable,
  }) async {
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable:
          scrollable ??
          find
              .byWidgetPredicate(
                (w) =>
                    w is Scrollable &&
                    axisDirectionToAxis(w.axisDirection) == Axis.vertical,
              )
              .first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    db = testDatabase();
    addTearDown(() async {
      // Unmount first so stream subscriptions are cancelled before closing.
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const VoidFitApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('dashboard shows real baseline data and empty states', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('VOIDFIT'), findsOneWidget);
    expect(find.text('Start Workout'), findsOneWidget);
    expect(
      find.text('64 kg', findRichText: true),
      findsOneWidget,
    ); // profile starting weight
    expect(find.textContaining('no weigh-ins yet'), findsOneWidget);
    expect(find.text('0-day streak'), findsOneWidget);
    await scrollTo(tester, find.text('No workouts yet'));
    await tester.pumpAndSettle();
    expect(find.text('No personal records yet'), findsOneWidget);
  });

  testWidgets('all five destinations navigate', (tester) async {
    await pumpApp(tester);
    final nav = find.byType(NavigationBar);
    for (final (label, marker) in [
      ('Train', 'Bodyweight squat'),
      ('Progress', 'No weigh-ins yet'),
      ('Nutrition', 'Carbohydrates'),
      ('Profile', 'Primary objective'),
      ('Home', 'Start Workout'),
    ]) {
      await tester.tap(find.descendant(of: nav, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(find.text(marker), findsWidgets, reason: label);
    }
  });

  testWidgets('logging weight updates the dashboard and persists', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Log weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '65,2');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('65.2 kg', findRichText: true), findsOneWidget);
    final rows = await db.select(db.bodyMetrics).get();
    expect(rows.single.weightKg, 65.2);
  });

  testWidgets('invalid weight is rejected', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Log weight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('between 20 and 400'), findsOneWidget);
    expect(await db.select(db.bodyMetrics).get(), isEmpty);
  });

  testWidgets('quick water add records intake', (tester) async {
    await pumpApp(tester);
    await scrollTo(tester, find.text('+250 ml'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+250 ml'));
    await tester.pumpAndSettle();
    final rows = await db.select(db.waterLogs).get();
    expect(rows.single.amountMl, 250);
    expect(find.text('Added 250 ml water'), findsOneWidget);
  });

  testWidgets('logging a meal fills the meters and the meal list', (
    tester,
  ) async {
    await pumpApp(tester);
    final nav = find.byType(NavigationBar);
    await tester.tap(
      find.descendant(of: nav, matching: find.text('Nutrition')),
    );
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('No meals logged today'));
    await tester.tap(find.widgetWithText(FilledButton, 'Log meal'));
    await tester.pumpAndSettle();

    // 9 AM defaults to breakfast.
    expect(find.widgetWithText(TextFormField, 'Breakfast'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Protein'), '30');
    await tester.enterText(find.widgetWithText(TextFormField, 'Carbs'), '50');
    await tester.enterText(find.widgetWithText(TextFormField, 'Fat'), '10');
    await tester.pump();
    // Calories left empty: estimated as 30*4 + 50*4 + 10*9 = 410.
    expect(find.text('≈ 410 from macros'), findsOneWidget);
    await tester.tap(find.text('Save meal'));
    await tester.pumpAndSettle();

    final row = (await db.select(db.nutritionLogs).get()).single;
    expect(row.mealName, 'Breakfast');
    expect(row.calories, 410);
    expect(row.proteinG, 30);
    expect(find.text('Logged Breakfast · 410 kcal'), findsOneWidget);
    expect(find.text('Breakfast  ·  09:00'), findsOneWidget);
    expect(find.text('410 kcal', findRichText: true), findsWidgets);

    await tester.tap(find.descendant(of: nav, matching: find.text('Home')));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Protein'));
    expect(
      find.byWidgetPredicate(
        (w) => w is MacroMeter && w.label == 'Protein' && w.value == 30,
      ),
      findsOneWidget,
    );
  });

  testWidgets('empty meal is rejected', (tester) async {
    await pumpApp(tester);
    await scrollTo(tester, find.text('Log meal'));
    await tester.tap(find.text('Log meal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save meal'));
    await tester.pumpAndSettle();
    expect(find.text('Enter calories or at least one macro.'), findsOneWidget);
    expect(await db.select(db.nutritionLogs).get(), isEmpty);
  });

  testWidgets('starting the transformation challenge', (tester) async {
    await pumpApp(tester);
    await scrollTo(tester, find.text('Start 7-week challenge'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start 7-week challenge'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Week 1 of 7'), findsOneWidget);
  });

  testWidgets('profile edit persists', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Name (optional)'),
      'Void',
    );
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(find.text('Void'), findsOneWidget);
    final profile = await db.select(db.userProfiles).getSingle();
    expect(profile.displayName, 'Void');
  });

  testWidgets('exercise library filters by muscle', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    await scrollTo(
      tester,
      find.widgetWithText(ChoiceChip, 'Calves'),
      scrollable: find.descendant(
        of: find.byKey(const Key('muscle-filter')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Calves'));
    await tester.pumpAndSettle();
    expect(find.text('Calf raise'), findsOneWidget);
    expect(find.text('Pull-up'), findsNothing);
  });
}
