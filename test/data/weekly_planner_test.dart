import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/workouts/data/plan_repository.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late PlanRepository repo;
  late List<int> ids; // three seeded exercise ids

  setUp(() async {
    db = testDatabase();
    repo = PlanRepository(db, () => DateTime(2026, 12, 16));
    ids = (await db.select(db.exercises).get())
        .take(3)
        .map((e) => e.id)
        .toList();
  });
  tearDown(() => db.close());

  Future<List<WorkoutDayExercise>> entries(int dayId) =>
      (db.select(db.workoutDayExercises)
            ..where((x) => x.workoutDayId.equals(dayId))
            ..orderBy([(x) => OrderingTerm.asc(x.exerciseOrder)]))
          .get();

  test('creates an active "My week" plan on first save', () async {
    final dayId = await repo.saveWeekdayWorkout(
      weekday: 1,
      name: 'Chest',
      exerciseIds: [ids[0], ids[1]],
    );
    final plan = (await db.select(db.workoutPlans).get()).single;
    expect(plan.name, 'My week');
    expect(plan.isActive, isTrue);
    final day = await (db.select(
      db.workoutDays,
    )..where((d) => d.id.equals(dayId))).getSingle();
    expect(day.weekday, 1);
    expect(day.name, 'Chest');
    expect((await entries(dayId)).map((e) => e.exerciseId), [ids[0], ids[1]]);
  });

  test('re-saving a weekday reuses the day and keeps tuned targets', () async {
    final dayId = await repo.saveWeekdayWorkout(
      weekday: 1,
      name: 'Chest',
      exerciseIds: [ids[0], ids[1]],
    );
    final first = (await entries(dayId)).first;
    await repo.updateDayExercise(
      first.id,
      targetSets: 5,
      repsMin: 3,
      repsMax: 5,
      restSeconds: 180,
    );

    final again = await repo.saveWeekdayWorkout(
      weekday: 1,
      name: 'Chest',
      exerciseIds: [ids[2], ids[0]], // drop ids[1], add ids[2], reorder
    );
    expect(again, dayId);
    expect(await db.select(db.workoutDays).get(), hasLength(1));
    final list = await entries(dayId);
    expect(list.map((e) => e.exerciseId), [ids[2], ids[0]]);
    final kept = list.last;
    expect(kept.id, first.id);
    expect(kept.targetSets, 5);
    expect(kept.restSeconds, 180);
  });

  test('clearWeekday makes it a rest day; other days are untouched', () async {
    await repo.saveWeekdayWorkout(
      weekday: 1,
      name: 'Chest',
      exerciseIds: [ids[0]],
    );
    await repo.saveWeekdayWorkout(
      weekday: 3,
      name: 'Back',
      exerciseIds: [ids[1]],
    );
    await repo.clearWeekday(1);
    final days = await db.select(db.workoutDays).get();
    expect(days.map((d) => d.weekday), [3]);
  });

  test('uses the existing active plan instead of creating one', () async {
    final planId = await repo.createPlan(name: 'Mine');
    await repo.saveWeekdayWorkout(
      weekday: 2,
      name: 'Legs',
      exerciseIds: [ids[0]],
    );
    expect(await db.select(db.workoutPlans).get(), hasLength(1));
    final day = (await db.select(db.workoutDays).get()).single;
    expect(day.workoutPlanId, planId);
  });
}
