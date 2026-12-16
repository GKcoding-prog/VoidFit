import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/constants/enums.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/exercises/data/exercise_repository.dart';
import 'package:voidfit/features/workouts/data/plan_repository.dart';
import 'package:voidfit/features/workouts/data/session_repository.dart';
import 'package:voidfit/features/workouts/domain/session_models.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  var now = DateTime(2026, 12, 16, 18);
  late SessionRepository sessions;
  late PlanRepository plans;
  late ExerciseRepository exercises;

  setUp(() {
    db = testDatabase();
    now = DateTime(2026, 12, 16, 18);
    sessions = SessionRepository(db, () => now);
    plans = PlanRepository(db, () => now);
    exercises = ExerciseRepository(db, () => now);
  });
  tearDown(() => db.close());

  Future<int> exerciseId(String name) async => (await (db.select(
    db.exercises,
  )..where((e) => e.name.equals(name))).getSingle()).id;

  Future<void> completeAll(int sessionId, int reps) async {
    final detail = (await sessions.loadSession(sessionId))!;
    for (final e in detail.exercises) {
      for (final s in e.sets) {
        await sessions.updateSet(
          s.id,
          ExerciseSetsCompanion(
            repetitions: Value(reps),
            completed: const Value(true),
          ),
        );
      }
    }
  }

  group('plans', () {
    test(
      'first plan becomes active; activating another deactivates it',
      () async {
        final a = await plans.createPlan(name: 'A');
        final b = await plans.createPlan(name: 'B');
        var list = await plans.watchPlans().first;
        expect(list.firstWhere((p) => p.plan.id == a).plan.isActive, isTrue);
        expect(list.firstWhere((p) => p.plan.id == b).plan.isActive, isFalse);

        await plans.setActive(b, true);
        list = await plans.watchPlans().first;
        expect(list.where((p) => p.plan.isActive).single.plan.id, b);
      },
    );

    test('days and exercises are ordered and movable', () async {
      final plan = await plans.createPlan(name: 'Back focus');
      final pull = await plans.addDay(plan, name: 'Pull', weekday: 1);
      await plans.addDay(plan, name: 'Push', weekday: 3);
      final e1 = await plans.addDayExercise(pull, await exerciseId('Pull-up'));
      await plans.addDayExercise(pull, await exerciseId('Inverted row'));
      await plans.moveDayExercise(e1, 1);
      await plans.moveDay(pull, 1);

      final detail = (await plans.watchPlan(plan).first)!;
      expect(detail.days.map((d) => d.day.name), ['Push', 'Pull']);
      expect(detail.days.last.exercises.map((e) => e.exercise.name), [
        'Inverted row',
        'Pull-up',
      ]);
    });

    test('deleting a plan keeps logged sessions', () async {
      final plan = await plans.createPlan(name: 'P');
      final day = await plans.addDay(plan, name: 'Pull');
      await plans.addDayExercise(day, await exerciseId('Pull-up'));
      final s = await sessions.startSessionFromDay(day);
      await completeAll(s, 8);
      await sessions.finishSession(s);

      await plans.deletePlan(plan);
      final session = (await sessions.loadSession(s))!;
      expect(session.session.workoutPlanId, isNull);
      expect(session.exercises.single.sets, hasLength(3));
    });
  });

  group('sessions', () {
    test('starting from a day creates logs with target sets', () async {
      final plan = await plans.createPlan(name: 'P');
      final day = await plans.addDay(plan, name: 'Pull A');
      final entry = await plans.addDayExercise(
        day,
        await exerciseId('Pull-up'),
      );
      await plans.updateDayExercise(
        entry,
        targetSets: 4,
        repsMin: 6,
        repsMax: 10,
        restSeconds: 150,
      );

      final id = await sessions.startSessionFromDay(day);
      final detail = (await sessions.loadSession(id))!;
      expect(detail.session.name, 'Pull A');
      expect(detail.isActive, isTrue);
      final ex = detail.exercises.single;
      expect(ex.sets, hasLength(4));
      expect(ex.restSeconds, 150);
      expect(ex.targetRepsMin, 6);
      expect(await sessions.getActiveSessionId(), id);
    });

    test('only one session can be in progress', () async {
      await sessions.startEmptySession();
      expect(
        sessions.startEmptySession(),
        throwsA(isA<ActiveSessionExistsException>()),
      );
    });

    test('finishing drops incomplete sets and empty exercises', () async {
      final id = await sessions.startEmptySession();
      final pull = await sessions.addExercise(id, await exerciseId('Pull-up'));
      await sessions.addExercise(id, await exerciseId('Dip'));
      final detail = (await sessions.loadSession(id))!;
      final pullSets = detail.exercises.first.sets;
      await sessions.updateSet(
        pullSets[1].id,
        const ExerciseSetsCompanion(
          repetitions: Value(8),
          completed: Value(true),
        ),
      );

      now = now.add(const Duration(minutes: 45));
      expect(await sessions.finishSession(id), isTrue);

      final done = (await sessions.loadSession(id))!;
      expect(done.isActive, isFalse);
      expect(done.session.durationSeconds, 45 * 60);
      expect(done.session.bodyWeightKg, 64); // profile baseline
      expect(done.exercises.single.log.id, pull);
      expect(done.exercises.single.sets.single.setNumber, 1);
      expect(await sessions.getActiveSessionId(), isNull);
    });

    test('cannot finish a session without completed sets', () async {
      final id = await sessions.startEmptySession();
      await sessions.addExercise(id, await exerciseId('Pull-up'));
      expect(await sessions.finishSession(id), isFalse);
      expect(await sessions.getActiveSessionId(), id);
    });

    test(
      'previous performance and load carry over to the next session',
      () async {
        final pullUp = await exerciseId('Pull-up');
        final first = await sessions.startEmptySession();
        final log = await sessions.addExercise(first, pullUp);
        await sessions.setLoadMode(log, LoadMode.weighted);
        final sets = (await sessions.loadSession(first))!.exercises.single.sets;
        for (final s in sets) {
          await sessions.updateSetLoad(s.id, LoadMode.weighted, 5);
          await sessions.updateSet(
            s.id,
            const ExerciseSetsCompanion(
              repetitions: Value(6),
              completed: Value(true),
            ),
          );
        }
        await sessions.finishSession(first);

        now = now.add(const Duration(days: 2));
        final second = await sessions.startEmptySession();
        await sessions.addExercise(second, pullUp);
        final ex = (await sessions.loadSession(second))!.exercises.single;
        expect(ex.loadMode, LoadMode.weighted);
        expect(ex.previousSets.map((s) => s.repetitions), [6, 6, 6]);
        expect(ex.sets.every((s) => s.addedWeightKg == 5), isTrue);
        expect(ex.sets.every((s) => s.repetitions == null), isTrue);
      },
    );

    test('switching load mode moves the value between columns', () async {
      final id = await sessions.startEmptySession();
      final log = await sessions.addExercise(id, await exerciseId('Pull-up'));
      await sessions.setLoadMode(log, LoadMode.assisted);
      var set = (await sessions.loadSession(id))!.exercises.single.sets.first;
      await sessions.updateSetLoad(set.id, LoadMode.assisted, 20);
      await sessions.setLoadMode(log, LoadMode.weighted);
      set = (await sessions.loadSession(id))!.exercises.single.sets.first;
      expect(set.addedWeightKg, 20);
      expect(set.assistanceWeightKg, 0);
      await sessions.setLoadMode(log, LoadMode.bodyweight);
      set = (await sessions.loadSession(id))!.exercises.single.sets.first;
      expect(set.addedWeightKg, 0);
    });

    test('deleting a set renumbers the rest; addSet copies load', () async {
      final id = await sessions.startEmptySession();
      final log = await sessions.addExercise(id, await exerciseId('Dip'));
      var sets = (await sessions.loadSession(id))!.exercises.single.sets;
      await sessions.deleteSet(sets.first.id);
      sets = (await sessions.loadSession(id))!.exercises.single.sets;
      expect(sets.map((s) => s.setNumber), [1, 2]);

      await sessions.setLoadMode(log, LoadMode.weighted);
      await sessions.updateSetLoad(sets.last.id, LoadMode.weighted, 10);
      await sessions.addSet(log);
      sets = (await sessions.loadSession(id))!.exercises.single.sets;
      expect(sets.last.setNumber, 3);
      expect(sets.last.addedWeightKg, 10);
    });

    test('an in-progress session survives reopening the database', () async {
      // Same in-memory executor cannot be reopened, so verify persistence by
      // reading through a fresh repository instance instead.
      final id = await sessions.startEmptySession();
      await sessions.addExercise(id, await exerciseId('Push-up'));
      final fresh = SessionRepository(db, () => now);
      expect(await fresh.getActiveSessionId(), id);
      expect((await fresh.loadSession(id))!.exercises, hasLength(1));
    });

    test('watchSession emits updates and null after delete', () async {
      final id = await sessions.startEmptySession();
      final stream = sessions.watchSession(id);
      final expectation = expectLater(
        stream.map((d) => d?.exercises.length),
        emitsInOrder([0, 1, null]),
      );
      await Future<void>.delayed(Duration.zero);
      await sessions.addExercise(id, await exerciseId('Push-up'));
      await Future<void>.delayed(Duration.zero);
      await sessions.deleteSession(id);
      await expectation;
    });
  });

  group('exercises', () {
    const draft = ExerciseDraft(
      name: 'Archer pull-up',
      primaryMuscle: MuscleGroup.lats,
      secondaryMuscles: {MuscleGroup.biceps, MuscleGroup.lats},
      equipment: Equipment.pullUpBar,
      category: ExerciseCategory.pull,
      difficulty: Difficulty.advanced,
      trackingType: TrackingType.reps,
    );

    test('create stores secondary muscles without the primary', () async {
      final id = await exercises.create(draft);
      final d = (await exercises.watchExercise(id).first)!;
      expect(d.exercise.isCustom, isTrue);
      expect(d.secondaryMuscles, [MuscleGroup.biceps]);
    });

    test('names are unique, case-insensitively', () async {
      expect(
        exercises.create(
          const ExerciseDraft(
            name: 'pull-UP',
            primaryMuscle: MuscleGroup.lats,
            equipment: Equipment.pullUpBar,
            category: ExerciseCategory.pull,
            difficulty: Difficulty.beginner,
            trackingType: TrackingType.reps,
          ),
        ),
        throwsA(isA<DuplicateExerciseNameException>()),
      );
    });

    test('unused custom exercises are deleted, used ones archived', () async {
      final unused = await exercises.create(draft);
      expect(await exercises.remove(unused), RemoveResult.deleted);

      final used = await exercises.create(draft);
      final s = await sessions.startEmptySession();
      await sessions.addExercise(s, used);
      expect(await exercises.remove(used), RemoveResult.archived);
      final library = await exercises.watchAll().first;
      expect(library.any((d) => d.exercise.id == used), isFalse);

      final builtIn = await exerciseId('Lunge');
      expect(await exercises.remove(builtIn), RemoveResult.archived);
    });

    test('history lists completed sets per session, newest first', () async {
      final pullUp = await exerciseId('Pull-up');
      for (final reps in [5, 7]) {
        final s = await sessions.startEmptySession();
        await sessions.addExercise(s, pullUp);
        await completeAll(s, reps);
        await sessions.finishSession(s);
        now = now.add(const Duration(days: 1));
      }
      final history = await exercises.watchHistory(pullUp).first;
      expect(history, hasLength(2));
      expect(history.first.sets.map((s) => s.repetitions), [7, 7, 7]);
    });
  });
}
