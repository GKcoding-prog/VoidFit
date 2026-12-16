import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../domain/session_models.dart';

/// Reads and writes workout sessions. Every mutation is persisted
/// immediately, so an in-progress session survives the app being closed.
class SessionRepository {
  SessionRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  // ---------------------------------------------------------------- queries

  /// Id of the in-progress session, if any.
  Stream<int?> watchActiveSessionId() {
    final s = _db.workoutSessions;
    final query = _db.selectOnly(s)
      ..addColumns([s.id])
      ..where(s.completedAt.isNull())
      ..orderBy([OrderingTerm.desc(s.startedAt)])
      ..limit(1);
    return query.watchSingleOrNull().map((r) => r?.read(s.id));
  }

  Future<int?> getActiveSessionId() => watchActiveSessionId().first;

  /// Full session with exercises, sets and previous performance. Re-emits on
  /// any change to the involved tables. Emits null once the session is gone.
  Stream<SessionDetail?> watchSession(int sessionId) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.workoutSessions,
            _db.exerciseLogs,
            _db.exerciseSets,
            _db.exercises,
            _db.workoutDayExercises,
          },
        )
        .watch()
        .asyncMap((_) => loadSession(sessionId));
  }

  Future<SessionDetail?> loadSession(int sessionId) async {
    final session = await (_db.select(
      _db.workoutSessions,
    )..where((s) => s.id.equals(sessionId))).getSingleOrNull();
    if (session == null) return null;

    final logRows =
        await (_db.select(_db.exerciseLogs).join([
                innerJoin(
                  _db.exercises,
                  _db.exercises.id.equalsExp(_db.exerciseLogs.exerciseId),
                ),
              ])
              ..where(_db.exerciseLogs.workoutSessionId.equals(sessionId))
              ..orderBy([OrderingTerm.asc(_db.exerciseLogs.exerciseOrder)]))
            .get();
    final logIds = [for (final r in logRows) r.readTable(_db.exerciseLogs).id];
    final sets = logIds.isEmpty
        ? <ExerciseSet>[]
        : await (_db.select(_db.exerciseSets)
                ..where((s) => s.exerciseLogId.isIn(logIds))
                ..orderBy([(s) => OrderingTerm.asc(s.setNumber)]))
              .get();

    final planned = <int, WorkoutDayExercise>{};
    if (session.workoutDayId != null) {
      final rows = await (_db.select(
        _db.workoutDayExercises,
      )..where((x) => x.workoutDayId.equals(session.workoutDayId!))).get();
      for (final r in rows) {
        planned.putIfAbsent(r.exerciseId, () => r);
      }
    }

    final exercises = <LoggedExercise>[];
    for (final row in logRows) {
      final log = row.readTable(_db.exerciseLogs);
      final exercise = row.readTable(_db.exercises);
      final plan = planned[exercise.id];
      exercises.add(
        LoggedExercise(
          log: log,
          exercise: exercise,
          sets: [
            for (final s in sets)
              if (s.exerciseLogId == log.id) s,
          ],
          previousSets: await previousSets(
            exercise.id,
            excludeSessionId: sessionId,
          ),
          restSeconds: plan?.restSeconds ?? defaultRestSeconds,
          targetRepsMin: plan?.targetRepsMin,
          targetRepsMax: plan?.targetRepsMax,
        ),
      );
    }
    return SessionDetail(session: session, exercises: exercises);
  }

  /// Completed sets of [exerciseId] from the most recent finished session
  /// other than [excludeSessionId].
  Future<List<ExerciseSet>> previousSets(
    int exerciseId, {
    int? excludeSessionId,
  }) async {
    final l = _db.exerciseLogs;
    final s = _db.workoutSessions;
    final lastLog =
        await (_db.select(l).join([
                innerJoin(s, s.id.equalsExp(l.workoutSessionId)),
              ])
              ..where(l.exerciseId.equals(exerciseId))
              ..where(s.completedAt.isNotNull())
              ..where(
                excludeSessionId == null
                    ? const Constant(true)
                    : s.id.equals(excludeSessionId).not(),
              )
              ..orderBy([
                OrderingTerm.desc(s.completedAt),
                OrderingTerm.desc(l.exerciseOrder),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (lastLog == null) return const [];
    final logId = lastLog.readTable(l).id;
    return (_db.select(_db.exerciseSets)
          ..where(
            (x) => x.exerciseLogId.equals(logId) & x.completed.equals(true),
          )
          ..orderBy([(x) => OrderingTerm.asc(x.setNumber)]))
        .get();
  }

  Future<LoadMode> _lastLoadMode(int exerciseId) async {
    final l = _db.exerciseLogs;
    final s = _db.workoutSessions;
    final row =
        await (_db.select(l).join([
                innerJoin(s, s.id.equalsExp(l.workoutSessionId)),
              ])
              ..where(l.exerciseId.equals(exerciseId))
              ..orderBy([OrderingTerm.desc(s.startedAt)])
              ..limit(1))
            .getSingleOrNull();
    return row?.readTable(l).loadMode ?? LoadMode.bodyweight;
  }

  // -------------------------------------------------------------- lifecycle

  Future<void> _ensureNoActiveSession() async {
    final active = await getActiveSessionId();
    if (active != null) throw ActiveSessionExistsException(active);
  }

  /// Starts an empty session.
  Future<int> startEmptySession({String name = 'Workout'}) {
    return _db.transaction(() async {
      await _ensureNoActiveSession();
      return _db
          .into(_db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(name: name, startedAt: _clock()),
          );
    });
  }

  /// Starts a session from a plan day, creating one log per planned exercise
  /// with its target number of empty sets.
  Future<int> startSessionFromDay(int dayId) {
    return _db.transaction(() async {
      await _ensureNoActiveSession();
      final day = await (_db.select(
        _db.workoutDays,
      )..where((d) => d.id.equals(dayId))).getSingle();
      final planned =
          await (_db.select(_db.workoutDayExercises)
                ..where((x) => x.workoutDayId.equals(dayId))
                ..orderBy([(x) => OrderingTerm.asc(x.exerciseOrder)]))
              .get();
      final sessionId = await _db
          .into(_db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              name: day.name,
              startedAt: _clock(),
              workoutPlanId: Value(day.workoutPlanId),
              workoutDayId: Value(day.id),
            ),
          );
      for (final (i, p) in planned.indexed) {
        await _insertLog(sessionId, p.exerciseId, i, setCount: p.targetSets);
      }
      return sessionId;
    });
  }

  Future<int> _insertLog(
    int sessionId,
    int exerciseId,
    int order, {
    required int setCount,
  }) async {
    final mode = await _lastLoadMode(exerciseId);
    final previous = await previousSets(exerciseId);
    final logId = await _db
        .into(_db.exerciseLogs)
        .insert(
          ExerciseLogsCompanion.insert(
            workoutSessionId: sessionId,
            exerciseId: exerciseId,
            exerciseOrder: order,
            loadMode: Value(mode),
          ),
        );
    for (var n = 1; n <= setCount; n++) {
      // Carry the previous load forward; reps are left for the user to enter.
      final prev = n <= previous.length
          ? previous[n - 1]
          : (previous.isEmpty ? null : previous.last);
      await _db
          .into(_db.exerciseSets)
          .insert(
            ExerciseSetsCompanion.insert(
              exerciseLogId: logId,
              setNumber: n,
              addedWeightKg: Value(prev?.addedWeightKg ?? 0),
              assistanceWeightKg: Value(prev?.assistanceWeightKg ?? 0),
            ),
          );
    }
    return logId;
  }

  /// Finishes the session: drops sets that were never completed and exercises
  /// left without sets, then stamps completion time, duration and the latest
  /// known body weight. Returns false (and changes nothing) if no set was
  /// completed.
  Future<bool> finishSession(int sessionId) {
    return _db.transaction(() async {
      final logIds =
          await (_db.selectOnly(_db.exerciseLogs)
                ..addColumns([_db.exerciseLogs.id])
                ..where(_db.exerciseLogs.workoutSessionId.equals(sessionId)))
              .map((r) => r.read(_db.exerciseLogs.id)!)
              .get();
      final completedCount = logIds.isEmpty
          ? 0
          : await (_db.select(_db.exerciseSets)..where(
                  (s) =>
                      s.exerciseLogId.isIn(logIds) & s.completed.equals(true),
                ))
                .get()
                .then((l) => l.length);
      if (completedCount == 0) return false;

      await (_db.delete(_db.exerciseSets)..where(
            (s) => s.exerciseLogId.isIn(logIds) & s.completed.equals(false),
          ))
          .go();
      await _db.customStatement(
        'DELETE FROM exercise_logs WHERE workout_session_id = ? AND id NOT IN '
        '(SELECT exercise_log_id FROM exercise_sets)',
        [sessionId],
      );
      for (final logId in logIds) {
        await _renumberSets(logId);
      }

      final session = await (_db.select(
        _db.workoutSessions,
      )..where((s) => s.id.equals(sessionId))).getSingle();
      final now = _clock();
      await (_db.update(
        _db.workoutSessions,
      )..where((s) => s.id.equals(sessionId))).write(
        WorkoutSessionsCompanion(
          completedAt: Value(now),
          durationSeconds: Value(now.difference(session.startedAt).inSeconds),
          bodyWeightKg: Value(await _currentBodyWeight()),
        ),
      );
      return true;
    });
  }

  Future<double?> _currentBodyWeight() async {
    final latest =
        await (_db.select(_db.bodyMetrics)
              ..where((m) => m.weightKg.isNotNull())
              ..orderBy([(m) => OrderingTerm.desc(m.recordedAt)])
              ..limit(1))
            .getSingleOrNull();
    if (latest != null) return latest.weightKg;
    final profile = await _db.select(_db.userProfiles).getSingleOrNull();
    return profile?.startingWeightKg;
  }

  /// Deletes a session and everything logged in it (in progress or finished).
  Future<void> deleteSession(int sessionId) => (_db.delete(
    _db.workoutSessions,
  )..where((s) => s.id.equals(sessionId))).go();

  Future<void> updateSessionDetails(
    int sessionId, {
    String? name,
    String? notes,
  }) {
    return (_db.update(
      _db.workoutSessions,
    )..where((s) => s.id.equals(sessionId))).write(
      WorkoutSessionsCompanion(
        name: name == null ? const Value.absent() : Value(name),
        notes: notes == null ? const Value.absent() : Value(notes),
      ),
    );
  }

  // -------------------------------------------------------------- exercises

  Future<int> addExercise(int sessionId, int exerciseId) {
    return _db.transaction(() async {
      final maxOrder = _db.exerciseLogs.exerciseOrder.max();
      final row =
          await (_db.selectOnly(_db.exerciseLogs)
                ..addColumns([maxOrder])
                ..where(_db.exerciseLogs.workoutSessionId.equals(sessionId)))
              .getSingle();
      final previous = await previousSets(exerciseId);
      return _insertLog(
        sessionId,
        exerciseId,
        (row.read(maxOrder) ?? -1) + 1,
        setCount: previous.isEmpty ? 3 : previous.length,
      );
    });
  }

  Future<void> removeExercise(int logId) =>
      (_db.delete(_db.exerciseLogs)..where((l) => l.id.equals(logId))).go();

  /// Moves an exercise one position up (-1) or down (+1).
  Future<void> moveExercise(int logId, int direction) {
    return _db.transaction(() async {
      final log = await (_db.select(
        _db.exerciseLogs,
      )..where((l) => l.id.equals(logId))).getSingle();
      final siblings =
          await (_db.select(_db.exerciseLogs)
                ..where((l) => l.workoutSessionId.equals(log.workoutSessionId))
                ..orderBy([(l) => OrderingTerm.asc(l.exerciseOrder)]))
              .get();
      final i = siblings.indexWhere((l) => l.id == logId);
      final j = i + direction;
      if (j < 0 || j >= siblings.length) return;
      siblings.insert(j, siblings.removeAt(i));
      for (final (order, l) in siblings.indexed) {
        await (_db.update(_db.exerciseLogs)..where((x) => x.id.equals(l.id)))
            .write(ExerciseLogsCompanion(exerciseOrder: Value(order)));
      }
    });
  }

  Future<void> updateExerciseNotes(int logId, String notes) =>
      (_db.update(_db.exerciseLogs)..where((l) => l.id.equals(logId))).write(
        ExerciseLogsCompanion(notes: Value(notes)),
      );

  /// Changes how loads are interpreted, moving each set's existing load value
  /// into the matching column so nothing typed is lost.
  Future<void> setLoadMode(int logId, LoadMode mode) {
    return _db.transaction(() async {
      final log = await (_db.select(
        _db.exerciseLogs,
      )..where((l) => l.id.equals(logId))).getSingle();
      if (log.loadMode == mode) return;
      final sets = await (_db.select(
        _db.exerciseSets,
      )..where((s) => s.exerciseLogId.equals(logId))).get();
      for (final s in sets) {
        final value = loadOf(s, log.loadMode);
        await (_db.update(
          _db.exerciseSets,
        )..where((x) => x.id.equals(s.id))).write(
          ExerciseSetsCompanion(
            addedWeightKg: Value(mode == LoadMode.weighted ? value : 0),
            assistanceWeightKg: Value(mode == LoadMode.assisted ? value : 0),
          ),
        );
      }
      await (_db.update(_db.exerciseLogs)..where((l) => l.id.equals(logId)))
          .write(ExerciseLogsCompanion(loadMode: Value(mode)));
    });
  }

  // ------------------------------------------------------------------- sets

  /// Appends a set, copying the load of the last set.
  Future<int> addSet(int logId) {
    return _db.transaction(() async {
      final last =
          await (_db.select(_db.exerciseSets)
                ..where((s) => s.exerciseLogId.equals(logId))
                ..orderBy([(s) => OrderingTerm.desc(s.setNumber)])
                ..limit(1))
              .getSingleOrNull();
      return _db
          .into(_db.exerciseSets)
          .insert(
            ExerciseSetsCompanion.insert(
              exerciseLogId: logId,
              setNumber: (last?.setNumber ?? 0) + 1,
              addedWeightKg: Value(last?.addedWeightKg ?? 0),
              assistanceWeightKg: Value(last?.assistanceWeightKg ?? 0),
            ),
          );
    });
  }

  Future<void> updateSet(int setId, ExerciseSetsCompanion changes) =>
      (_db.update(
        _db.exerciseSets,
      )..where((s) => s.id.equals(setId))).write(changes);

  /// Writes the set's load into the column matching [mode].
  Future<void> updateSetLoad(int setId, LoadMode mode, double kg) => updateSet(
    setId,
    ExerciseSetsCompanion(
      addedWeightKg: Value(mode == LoadMode.weighted ? kg : 0),
      assistanceWeightKg: Value(mode == LoadMode.assisted ? kg : 0),
    ),
  );

  Future<void> deleteSet(int setId) {
    return _db.transaction(() async {
      final set = await (_db.select(
        _db.exerciseSets,
      )..where((s) => s.id.equals(setId))).getSingleOrNull();
      if (set == null) return;
      await (_db.delete(
        _db.exerciseSets,
      )..where((s) => s.id.equals(setId))).go();
      await _renumberSets(set.exerciseLogId);
    });
  }

  Future<void> _renumberSets(int logId) async {
    final sets =
        await (_db.select(_db.exerciseSets)
              ..where((s) => s.exerciseLogId.equals(logId))
              ..orderBy([(s) => OrderingTerm.asc(s.setNumber)]))
            .get();
    for (final (i, s) in sets.indexed) {
      if (s.setNumber != i + 1) {
        await (_db.update(_db.exerciseSets)..where((x) => x.id.equals(s.id)))
            .write(ExerciseSetsCompanion(setNumber: Value(i + 1)));
      }
    }
  }
}

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) =>
      SessionRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final activeSessionIdProvider = StreamProvider<int?>(
  (ref) => ref.watch(sessionRepositoryProvider).watchActiveSessionId(),
);

final sessionDetailProvider = StreamProvider.family<SessionDetail?, int>(
  (ref, id) => ref.watch(sessionRepositoryProvider).watchSession(id),
);
