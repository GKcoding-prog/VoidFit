import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/constants/enums.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/goals/data/goals_repository.dart';
import 'package:voidfit/features/nutrition/data/nutrition_repository.dart';
import 'package:voidfit/features/profile/data/profile_repository.dart';
import 'package:voidfit/features/progress/data/body_metrics_repository.dart';
import 'package:voidfit/features/transformation/data/challenge_repository.dart';
import 'package:voidfit/features/workouts/data/workout_stats_repository.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 16, 12);

  setUp(() => db = testDatabase());
  tearDown(() => db.close());

  test('profile edits persist and keep createdAt', () async {
    final repo = ProfileRepository(db, () => now);
    final original = await repo.getProfile();
    await repo.saveProfile(
      original.copyWith(displayName: const Value('Void'), heightCm: 178),
    );
    final saved = await repo.getProfile();
    expect(saved.displayName, 'Void');
    expect(saved.heightCm, 178);
    expect(saved.createdAt, original.createdAt);
    expect(saved.updatedAt, now);
  });

  test('setting a target replaces the active one and keeps history', () async {
    final repo = GoalsRepository(db, () => now);
    await repo.setTarget(GoalType.dailyProtein, 130);
    var targets = await repo.watchActiveTargets().first;
    expect(targets[GoalType.dailyProtein], 130);

    await repo.setTarget(GoalType.dailyProtein, null);
    targets = await repo.watchActiveTargets().first;
    expect(targets.containsKey(GoalType.dailyProtein), isFalse);

    final history = await (db.select(
      db.goals,
    )..where((g) => g.goalType.equalsValue(GoalType.dailyProtein))).get();
    expect(history, hasLength(2));
    expect(history.every((g) => !g.isActive), isTrue);
  });

  test('daily nutrition totals only include the given day', () async {
    final repo = NutritionRepository(db);
    expect((await repo.watchDailyTotals(now).first).waterMl, 0);

    await repo.addWater(250, now);
    await repo.addWater(500, now.add(const Duration(hours: 2)));
    await repo.addWater(1000, now.subtract(const Duration(days: 1)));
    await db
        .into(db.nutritionLogs)
        .insert(
          NutritionLogsCompanion.insert(
            recordedAt: now,
            mealName: 'Lunch',
            proteinG: const Value(40.5),
            calories: const Value(650),
          ),
        );

    final totals = await repo.watchDailyTotals(now).first;
    expect(totals.waterMl, 750);
    expect(totals.proteinG, 40.5);
    expect(totals.calories, 650);
    expect(totals.mealCount, 1);

    expect(await repo.removeLastWater(now), isTrue);
    expect((await repo.watchDailyTotals(now).first).waterMl, 250);
  });

  test('meals feed daily totals and can be deleted and restored', () async {
    final repo = NutritionRepository(db);
    await repo.addMeal(
      name: ' Breakfast ',
      at: now.subtract(const Duration(hours: 4)),
      calories: 400,
      proteinG: 30,
      carbsG: 45,
      fatG: 10,
    );
    final lunchId = await repo.addMeal(
      name: 'Lunch',
      description: 'Chicken and rice',
      at: now,
      calories: 650,
      proteinG: 50,
    );
    await repo.addMeal(
      name: 'Late snack',
      at: now.subtract(const Duration(days: 1)),
      calories: 300,
    );

    final meals = await repo.watchMealsForDay(now).first;
    expect(meals.map((m) => m.mealName), ['Breakfast', 'Lunch']);
    expect(meals.last.foodDescription, 'Chicken and rice');

    var totals = await repo.watchDailyTotals(now).first;
    expect(totals.calories, 1050);
    expect(totals.proteinG, 80);
    expect(totals.carbsG, 45);
    expect(totals.fatG, 10);
    expect(totals.mealCount, 2);

    final lunch = meals.last;
    await repo.deleteMeal(lunchId);
    totals = await repo.watchDailyTotals(now).first;
    expect(totals.proteinG, 30);

    await repo.restoreMeal(lunch);
    totals = await repo.watchDailyTotals(now).first;
    expect(totals.proteinG, 80);
    expect((await repo.watchMealsForDay(now).first).last.id, lunchId);
  });

  test('weight entries are returned oldest first', () async {
    final repo = BodyMetricsRepository(db);
    await repo.logWeight(64.4, now);
    await repo.logWeight(64.0, now.subtract(const Duration(days: 3)));
    final entries = await repo.watchWeightEntries().first;
    expect(entries.map((e) => e.weightKg), [64.0, 64.4]);
  });

  test('only one challenge is active at a time', () async {
    final repo = ChallengeRepository(db);
    await repo.startChallenge(name: 'A', weeks: 7, startDate: now);
    await repo.startChallenge(name: 'B', weeks: 4, startDate: now);
    final active = await repo.watchActiveChallenge().first;
    expect(active!.name, 'B');
    expect(active.startDate, DateTime(2026, 12, 16));
    final all = await db.select(db.challenges).get();
    expect(all.where((c) => c.isActive), hasLength(1));
  });

  test('workout stats summarise only completed sessions and sets', () async {
    final repo = WorkoutStatsRepository(db);
    expect(await repo.watchLatestCompletedSession().first, isNull);

    final sessionId = await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            name: 'Pull A',
            startedAt: now,
            completedAt: Value(now.add(const Duration(minutes: 50))),
            durationSeconds: const Value(3000),
          ),
        );
    // An in-progress session must not be counted.
    await db
        .into(db.workoutSessions)
        .insert(WorkoutSessionsCompanion.insert(name: 'Open', startedAt: now));
    final logId = await db
        .into(db.exerciseLogs)
        .insert(
          ExerciseLogsCompanion.insert(
            workoutSessionId: sessionId,
            exerciseId: 1,
            exerciseOrder: 0,
          ),
        );
    for (final (n, reps, done) in [(1, 8, true), (2, 7, true), (3, 6, false)]) {
      await db
          .into(db.exerciseSets)
          .insert(
            ExerciseSetsCompanion.insert(
              exerciseLogId: logId,
              setNumber: n,
              repetitions: Value(reps),
              completed: Value(done),
            ),
          );
    }

    final latest = (await repo.watchLatestCompletedSession().first)!;
    expect(latest.name, 'Pull A');
    expect(latest.duration, const Duration(minutes: 50));
    expect(latest.exerciseCount, 1);
    expect(latest.completedSets, 2);
    expect(latest.totalReps, 15);

    expect(await repo.watchCompletedSessionTimes().first, hasLength(1));
    final perfs = await repo.watchCompletedSetPerformances().first;
    expect(perfs, hasLength(2));
    expect(perfs.first.addedWeightKg, 0);
  });

  test(
    'active schedule lists weekday-assigned days of the active plan',
    () async {
      final repo = WorkoutStatsRepository(db);
      final planId = await db
          .into(db.workoutPlans)
          .insert(
            WorkoutPlansCompanion.insert(
              name: 'Back focus',
              isActive: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db
          .into(db.workoutDays)
          .insert(
            WorkoutDaysCompanion.insert(
              workoutPlanId: planId,
              name: 'Pull',
              dayOrder: 0,
              weekday: const Value(1),
            ),
          );
      await db
          .into(db.workoutDays)
          .insert(
            WorkoutDaysCompanion.insert(
              workoutPlanId: planId,
              name: 'Flex',
              dayOrder: 1,
            ),
          );
      final schedule = await repo.watchActiveSchedule().first;
      expect(schedule.map((d) => d.name), ['Pull']);
    },
  );
}
