import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../domain/session_models.dart';

class PlanRepository {
  PlanRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<List<PlanSummary>> watchPlans() {
    return _db
        .customSelect(
          'SELECT p.*, '
          '  (SELECT COUNT(*) FROM workout_days d WHERE d.workout_plan_id = p.id) AS day_count, '
          '  (SELECT COUNT(*) FROM workout_days d WHERE d.workout_plan_id = p.id AND d.weekday IS NOT NULL) AS scheduled_count '
          'FROM workout_plans p ORDER BY p.is_active DESC, p.name COLLATE NOCASE',
          readsFrom: {_db.workoutPlans, _db.workoutDays},
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              PlanSummary(
                plan: _db.workoutPlans.map(r.data),
                dayCount: r.read<int>('day_count'),
                scheduledDayCount: r.read<int>('scheduled_count'),
              ),
          ],
        );
  }

  Stream<PlanDetail?> watchPlan(int planId) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.workoutPlans,
            _db.workoutDays,
            _db.workoutDayExercises,
            _db.exercises,
          },
        )
        .watch()
        .asyncMap((_) => _loadPlan(planId));
  }

  /// One-off read of a plan with its days and exercises.
  Future<PlanDetail?> getPlan(int planId) => _loadPlan(planId);

  Future<PlanDetail?> _loadPlan(int planId) async {
    final plan = await (_db.select(
      _db.workoutPlans,
    )..where((p) => p.id.equals(planId))).getSingleOrNull();
    if (plan == null) return null;
    final days =
        await (_db.select(_db.workoutDays)
              ..where((d) => d.workoutPlanId.equals(planId))
              ..orderBy([(d) => OrderingTerm.asc(d.dayOrder)]))
            .get();
    final dayIds = [for (final d in days) d.id];
    final rows = dayIds.isEmpty
        ? const <TypedResult>[]
        : await (_db.select(_db.workoutDayExercises).join([
                  innerJoin(
                    _db.exercises,
                    _db.exercises.id.equalsExp(
                      _db.workoutDayExercises.exerciseId,
                    ),
                  ),
                ])
                ..where(_db.workoutDayExercises.workoutDayId.isIn(dayIds))
                ..orderBy([
                  OrderingTerm.asc(_db.workoutDayExercises.exerciseOrder),
                ]))
              .get();
    return PlanDetail(
      plan: plan,
      days: [
        for (final d in days)
          PlanDayDetail(
            day: d,
            exercises: [
              for (final r in rows)
                if (r.readTable(_db.workoutDayExercises).workoutDayId == d.id)
                  PlannedExercise(
                    entry: r.readTable(_db.workoutDayExercises),
                    exercise: r.readTable(_db.exercises),
                  ),
            ],
          ),
      ],
    );
  }

  /// Days of the active plan (all of them, scheduled or not).
  Stream<PlanDetail?> watchActivePlan() {
    final query = _db.select(_db.workoutPlans)
      ..where((p) => p.isActive.equals(true))
      ..limit(1);
    return query.watchSingleOrNull().asyncExpand(
      (p) => p == null ? Stream.value(null) : watchPlan(p.id),
    );
  }

  // ------------------------------------------------------------------ plans

  Future<int> createPlan({
    required String name,
    String description = '',
    int? durationWeeks,
  }) {
    return _db.transaction(() async {
      final hasActive = await (_db.select(
        _db.workoutPlans,
      )..where((p) => p.isActive.equals(true))).get().then((l) => l.isNotEmpty);
      final now = _clock();
      return _db
          .into(_db.workoutPlans)
          .insert(
            WorkoutPlansCompanion.insert(
              name: name,
              description: Value(description),
              durationWeeks: Value(durationWeeks),
              // The first plan becomes active automatically.
              isActive: Value(!hasActive),
              createdAt: now,
              updatedAt: now,
            ),
          );
    });
  }

  Future<void> updatePlan(
    int planId, {
    required String name,
    required String description,
    required int? durationWeeks,
  }) {
    return (_db.update(
      _db.workoutPlans,
    )..where((p) => p.id.equals(planId))).write(
      WorkoutPlansCompanion(
        name: Value(name),
        description: Value(description),
        durationWeeks: Value(durationWeeks),
        updatedAt: Value(_clock()),
      ),
    );
  }

  /// Makes [planId] the only active plan (or deactivates it).
  Future<void> setActive(int planId, bool active) {
    return _db.transaction(() async {
      if (active) {
        await _db
            .update(_db.workoutPlans)
            .write(const WorkoutPlansCompanion(isActive: Value(false)));
      }
      await (_db.update(_db.workoutPlans)..where((p) => p.id.equals(planId)))
          .write(WorkoutPlansCompanion(isActive: Value(active)));
    });
  }

  /// Deletes the plan and its days. Logged sessions are kept (their plan
  /// reference is cleared by the foreign key).
  Future<void> deletePlan(int planId) =>
      (_db.delete(_db.workoutPlans)..where((p) => p.id.equals(planId))).go();

  // ------------------------------------------------------------------- days

  Future<int> addDay(int planId, {required String name, int? weekday}) {
    return _db.transaction(() async {
      final max = _db.workoutDays.dayOrder.max();
      final row =
          await (_db.selectOnly(_db.workoutDays)
                ..addColumns([max])
                ..where(_db.workoutDays.workoutPlanId.equals(planId)))
              .getSingle();
      return _db
          .into(_db.workoutDays)
          .insert(
            WorkoutDaysCompanion.insert(
              workoutPlanId: planId,
              name: name,
              dayOrder: (row.read(max) ?? -1) + 1,
              weekday: Value(weekday),
            ),
          );
    });
  }

  Future<void> updateDay(int dayId, {required String name, int? weekday}) =>
      (_db.update(_db.workoutDays)..where((d) => d.id.equals(dayId))).write(
        WorkoutDaysCompanion(name: Value(name), weekday: Value(weekday)),
      );

  Future<void> deleteDay(int dayId) =>
      (_db.delete(_db.workoutDays)..where((d) => d.id.equals(dayId))).go();

  Future<void> moveDay(int dayId, int direction) {
    return _db.transaction(() async {
      final day = await (_db.select(
        _db.workoutDays,
      )..where((d) => d.id.equals(dayId))).getSingle();
      final siblings =
          await (_db.select(_db.workoutDays)
                ..where((d) => d.workoutPlanId.equals(day.workoutPlanId))
                ..orderBy([(d) => OrderingTerm.asc(d.dayOrder)]))
              .get();
      final i = siblings.indexWhere((d) => d.id == dayId);
      final j = i + direction;
      if (j < 0 || j >= siblings.length) return;
      siblings.insert(j, siblings.removeAt(i));
      for (final (order, d) in siblings.indexed) {
        await (_db.update(_db.workoutDays)..where((x) => x.id.equals(d.id)))
            .write(WorkoutDaysCompanion(dayOrder: Value(order)));
      }
    });
  }

  // -------------------------------------------------------- day exercises

  Future<int> addDayExercise(int dayId, int exerciseId) {
    return _db.transaction(() async {
      final max = _db.workoutDayExercises.exerciseOrder.max();
      final row =
          await (_db.selectOnly(_db.workoutDayExercises)
                ..addColumns([max])
                ..where(_db.workoutDayExercises.workoutDayId.equals(dayId)))
              .getSingle();
      return _db
          .into(_db.workoutDayExercises)
          .insert(
            WorkoutDayExercisesCompanion.insert(
              workoutDayId: dayId,
              exerciseId: exerciseId,
              exerciseOrder: (row.read(max) ?? -1) + 1,
            ),
          );
    });
  }

  Future<void> updateDayExercise(
    int id, {
    required int targetSets,
    required int? repsMin,
    required int? repsMax,
    required int restSeconds,
  }) => (_db.update(_db.workoutDayExercises)..where((x) => x.id.equals(id)))
      .write(
        WorkoutDayExercisesCompanion(
          targetSets: Value(targetSets),
          targetRepsMin: Value(repsMin),
          targetRepsMax: Value(repsMax),
          restSeconds: Value(restSeconds),
        ),
      );

  Future<void> removeDayExercise(int id) =>
      (_db.delete(_db.workoutDayExercises)..where((x) => x.id.equals(id))).go();

  Future<void> moveDayExercise(int id, int direction) {
    return _db.transaction(() async {
      final entry = await (_db.select(
        _db.workoutDayExercises,
      )..where((x) => x.id.equals(id))).getSingle();
      final siblings =
          await (_db.select(_db.workoutDayExercises)
                ..where((x) => x.workoutDayId.equals(entry.workoutDayId))
                ..orderBy([(x) => OrderingTerm.asc(x.exerciseOrder)]))
              .get();
      final i = siblings.indexWhere((x) => x.id == id);
      final j = i + direction;
      if (j < 0 || j >= siblings.length) return;
      siblings.insert(j, siblings.removeAt(i));
      for (final (order, x) in siblings.indexed) {
        await (_db.update(_db.workoutDayExercises)
              ..where((e) => e.id.equals(x.id)))
            .write(WorkoutDayExercisesCompanion(exerciseOrder: Value(order)));
      }
    });
  }
}

final planRepositoryProvider = Provider<PlanRepository>(
  (ref) =>
      PlanRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final plansProvider = StreamProvider<List<PlanSummary>>(
  (ref) => ref.watch(planRepositoryProvider).watchPlans(),
);

final planDetailProvider = StreamProvider.family<PlanDetail?, int>(
  (ref, id) => ref.watch(planRepositoryProvider).watchPlan(id),
);

final activePlanProvider = StreamProvider<PlanDetail?>(
  (ref) => ref.watch(planRepositoryProvider).watchActivePlan(),
);
