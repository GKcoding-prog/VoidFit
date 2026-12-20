import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voidfit/app/app.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/core/database/database_providers.dart';
import 'package:voidfit/features/nutrition/presentation/widgets/macro_meter.dart';
import 'package:voidfit/features/progress/data/body_metrics_repository.dart';
import 'package:voidfit/features/reminders/data/reminder_scheduler.dart';
import 'package:voidfit/features/workouts/presentation/active/active_workout_screen.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late FakeReminderScheduler scheduler;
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

  Future<void> pumpApp(
    WidgetTester tester, {
    bool notificationsGranted = true,
  }) async {
    db = testDatabase();
    scheduler = FakeReminderScheduler(granted: notificationsGranted);
    SharedPreferences.setMockInitialValues({});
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
          reminderSchedulerProvider.overrideWithValue(scheduler),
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
      ('Train', 'Exercise library'),
      ('Progress', 'No measurements yet'),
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

  testWidgets('progress tab charts weigh-ins and offers photos', (
    tester,
  ) async {
    await pumpApp(tester);
    final repo = BodyMetricsRepository(db);
    for (final (days, kg) in [(20, 66.0), (10, 65.0), (2, 64.0)]) {
      await repo.logWeight(kg, now.subtract(Duration(days: days)));
    }
    final nav = find.byType(NavigationBar);
    await tester.tap(find.descendant(of: nav, matching: find.text('Progress')));
    await tester.pumpAndSettle();

    expect(find.text('WEIGHT TREND'), findsOneWidget);
    expect(find.text('7-day average'), findsOneWidget);
    expect(find.text('−2 kg'), findsOneWidget);

    await tester.tap(find.text('1M'));
    await tester.pumpAndSettle();
    expect(find.text('7-day average'), findsOneWidget);

    await scrollTo(tester, find.text('No photos yet'));
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add progress photo'), findsOneWidget);
    expect(find.text('Side relaxed'), findsOneWidget);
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
    await tester.tap(find.text('Exercise library'));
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

  testWidgets('gym filter and an illustrated how-to on the detail screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exercise library'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Gym'));
    await tester.pumpAndSettle();
    expect(find.text('Barbell bench press'), findsOneWidget);
    expect(find.text('Pull-up'), findsNothing);

    await tester.tap(find.text('Barbell bench press'));
    // The illustration loops, so pump frames instead of settling.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('exercise-illustration')), findsOneWidget);
    expect(find.byKey(const Key('illustration-credit')), findsOneWidget);
    expect(find.text('HOW TO PERFORM'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(
      find.textContaining('Lie on the bench with your eyes under the bar'),
      findsOneWidget,
    );
  });

  testWidgets('plan Monday as chest day, customise it, and it is remembered', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan your week'));
    await tester.pumpAndSettle();
    expect(find.text('Rest day'), findsNWidgets(7));

    await tester.tap(find.text('Monday'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Chest'));
    await tester.pumpAndSettle();
    expect(find.text('SUGGESTED FOR CHEST'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsWidgets);

    // Untick the first suggestion, then save.
    final firstName =
        (tester
                    .widget<CheckboxListTile>(
                      find.byType(CheckboxListTile).first,
                    )
                    .title!
                as Text)
            .data!;
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Chest · 4 exercises'), findsOneWidget);
    final day = await db.select(db.workoutDays).getSingle();
    expect(day.weekday, 1);
    expect(day.name, 'Chest');
    final saved = await db.select(db.workoutDayExercises).get();
    expect(saved, hasLength(4));

    // Reopen Monday: what was saved is loaded back, with the first one unticked.
    await tester.tap(find.text('Monday'));
    await tester.pumpAndSettle();
    final ticked = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .where((c) => c.value ?? false)
        .length;
    expect(ticked, 4);
    expect(find.text(firstName), findsOneWidget);
  });

  testWidgets('weekly check-in is saved and shown in the journal', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('TRANSFORMATION JOURNAL'), findsNothing); // no challenge

    await db
        .into(db.challenges)
        .insert(
          ChallengesCompanion.insert(
            name: '7-week',
            startDate: DateTime(2026, 12, 14),
            durationWeeks: 7,
          ),
        );
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Check in for week 1'));
    await tester.tap(find.text('Check in for week 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Good'));
    await tester.enterText(
      find.byType(TextField),
      'Strong start, sleep better',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final row = await db.select(db.challengeCheckIns).getSingle();
    expect(row.weekNumber, 1);
    expect(row.feeling, 4);
    expect(row.notes, 'Strong start, sleep better');
    expect(find.text('Week 1 check-in'), findsOneWidget);
    expect(find.textContaining('Strong start'), findsOneWidget);
  });

  testWidgets('turning on workout reminders asks permission and schedules', (
    tester,
  ) async {
    await pumpApp(tester);
    // Plan Monday so there is a workout day to remind about.
    final planId = await db
        .into(db.workoutPlans)
        .insert(
          WorkoutPlansCompanion.insert(
            name: 'P',
            isActive: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
        );
    final dayId = await db
        .into(db.workoutDays)
        .insert(
          WorkoutDaysCompanion.insert(
            workoutPlanId: planId,
            name: 'Chest',
            dayOrder: 0,
            weekday: const Value(1),
          ),
        );
    final ex = (await db.select(db.exercises).get()).first;
    await db
        .into(db.workoutDayExercises)
        .insert(
          WorkoutDayExercisesCompanion.insert(
            workoutDayId: dayId,
            exerciseId: ex.id,
            exerciseOrder: 0,
          ),
        );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Workouts, water, weigh-ins, check-ins'));
    await tester.tap(find.text('Workouts, water, weigh-ins, check-ins'));
    await tester.pumpAndSettle();
    expect(scheduler.scheduled, isEmpty);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Workout days'));
    await tester.pumpAndSettle();
    expect(scheduler.permissionRequests, 0); // already granted, no prompt
    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.scheduled.single.weekday, 1);
    expect(scheduler.scheduled.single.body, contains('Chest today'));

    await tester.tap(find.widgetWithText(SwitchListTile, 'Workout days'));
    await tester.pumpAndSettle();
    expect(scheduler.scheduled, isEmpty);
  });

  testWidgets('refused notification permission keeps reminders off', (
    tester,
  ) async {
    await pumpApp(tester, notificationsGranted: false);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Workouts, water, weigh-ins, check-ins'));
    await tester.tap(find.text('Workouts, water, weigh-ins, check-ins'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(SwitchListTile, 'Water'));
    await tester.pumpAndSettle();
    expect(scheduler.permissionRequests, 1);
    expect(find.textContaining('Notifications are blocked'), findsOneWidget);
    final water = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Water'),
    );
    expect(water.value, isFalse);
    expect(scheduler.scheduled, isEmpty);
  });

  testWidgets('build a plan, schedule today, and start it from Home', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    expect(find.text('No plans yet'), findsOneWidget);

    // Create the plan.
    await tester.tap(find.text('New plan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Calisthenics split');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Calisthenics split'), findsOneWidget);

    // Add a day on today's weekday (2026-12-16 is a Wednesday).
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add day'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Pull');
    await tester.tap(find.byKey(const Key('weekday-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Pull'), findsOneWidget); // day editor title

    // Add an exercise and set its targets.
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add exercise'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Pull-up');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pull-up').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('target-sets')), '4');
    await tester.enterText(find.byKey(const Key('target-min')), '5');
    await tester.enterText(find.byKey(const Key('target-max')), '8');
    await tester.enterText(find.byKey(const Key('target-rest')), '90');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('4 sets · 5–8 reps · 1m 30s rest'), findsOneWidget);

    final entry = await db.select(db.workoutDayExercises).getSingle();
    expect(entry.targetSets, 4);
    expect(entry.targetRepsMin, 5);
    expect(entry.targetRepsMax, 8);
    expect(entry.restSeconds, 90);
    final plan = await db.select(db.workoutPlans).getSingle();
    expect(plan.isActive, isTrue); // first plan becomes active

    // Home shows today's session and starts it directly.
    final nav = find.byType(NavigationBar);
    await tester.tap(find.descendant(of: nav, matching: find.text('Home')));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('UP NEXT · TODAY'));
    expect(find.text('Pull'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Start'));
    // Drift's stream-backed reads need real async time to complete.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(ActiveWorkoutScreen), findsOneWidget);
    final session = await db.select(db.workoutSessions).getSingle();
    expect(session.name, 'Pull');
    expect(session.workoutDayId, isNotNull);
    expect(await db.select(db.exerciseSets).get(), hasLength(4));
  });
}
