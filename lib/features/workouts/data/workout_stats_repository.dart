import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../domain/personal_records.dart';
import '../domain/training_stats.dart';

/// Summary of a finished workout session.
class SessionSummary {
  const SessionSummary({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.completedAt,
    required this.duration,
    required this.exerciseCount,
    required this.completedSets,
    required this.totalReps,
  });

  final int id;
  final String name;
  final DateTime startedAt;
  final DateTime completedAt;
  final Duration duration;
  final int exerciseCount;
  final int completedSets;
  final int totalReps;
}

/// Read-only queries that power workout statistics.
class WorkoutStatsRepository {
  WorkoutStatsRepository(this._db);

  final AppDatabase _db;

  /// Completion timestamps of every finished session.
  Stream<List<DateTime>> watchCompletedSessionTimes() {
    final s = _db.workoutSessions;
    final query = _db.selectOnly(s)
      ..addColumns([s.completedAt])
      ..where(s.completedAt.isNotNull());
    return query.watch().map(
      (rows) => [for (final r in rows) r.read(s.completedAt)!],
    );
  }

  /// The most recently completed session with aggregate set statistics.
  Stream<SessionSummary?> watchLatestCompletedSession() {
    return _db
        .customSelect(
          'SELECT s.id, s.name, s.started_at, s.completed_at, s.duration_seconds, '
          '  (SELECT COUNT(*) FROM exercise_logs l WHERE l.workout_session_id = s.id) AS exercise_count, '
          '  (SELECT COUNT(*) FROM exercise_sets es JOIN exercise_logs l ON es.exercise_log_id = l.id '
          '     WHERE l.workout_session_id = s.id AND es.completed = 1) AS completed_sets, '
          '  (SELECT COALESCE(SUM(es.repetitions), 0) FROM exercise_sets es JOIN exercise_logs l ON es.exercise_log_id = l.id '
          '     WHERE l.workout_session_id = s.id AND es.completed = 1) AS total_reps '
          'FROM workout_sessions s WHERE s.completed_at IS NOT NULL '
          'ORDER BY s.completed_at DESC LIMIT 1',
          readsFrom: {_db.workoutSessions, _db.exerciseLogs, _db.exerciseSets},
        )
        .watchSingleOrNull()
        .map((row) {
          if (row == null) return null;
          final started = row.read<DateTime>('started_at');
          final completed = row.read<DateTime>('completed_at');
          final seconds = row.readNullable<int>('duration_seconds');
          return SessionSummary(
            id: row.read<int>('id'),
            name: row.read<String>('name'),
            startedAt: started,
            completedAt: completed,
            duration: seconds != null
                ? Duration(seconds: seconds)
                : completed.difference(started),
            exerciseCount: row.read<int>('exercise_count'),
            completedSets: row.read<int>('completed_sets'),
            totalReps: row.read<int>('total_reps'),
          );
        });
  }

  /// Weekday-scheduled days of the active plan (if any).
  Stream<List<ScheduledDay>> watchActiveSchedule() {
    return _db
        .customSelect(
          'SELECT d.id, d.name, d.weekday, '
          '  (SELECT COUNT(*) FROM workout_day_exercises x WHERE x.workout_day_id = d.id) AS exercise_count '
          'FROM workout_days d JOIN workout_plans p ON d.workout_plan_id = p.id '
          'WHERE p.is_active = 1 AND d.weekday IS NOT NULL '
          'ORDER BY d.weekday, d.day_order',
          readsFrom: {
            _db.workoutDays,
            _db.workoutPlans,
            _db.workoutDayExercises,
          },
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              ScheduledDay(
                dayId: r.read<int>('id'),
                name: r.read<String>('name'),
                weekday: r.read<int>('weekday'),
                exerciseCount: r.read<int>('exercise_count'),
              ),
          ],
        );
  }

  /// Plan-day ids whose session was completed at or after [since].
  Stream<Set<int>> watchCompletedDayIdsSince(DateTime since) {
    final s = _db.workoutSessions;
    final query = _db.selectOnly(s)
      ..addColumns([s.workoutDayId])
      ..where(s.completedAt.isBiggerOrEqualValue(since))
      ..where(s.workoutDayId.isNotNull());
    return query.watch().map(
      (rows) => {for (final r in rows) r.read(s.workoutDayId)!},
    );
  }

  /// Every completed set of every completed session, oldest first.
  Stream<List<SetPerformance>> watchCompletedSetPerformances() {
    return _db
        .customSelect(
          'SELECT s.id AS session_id, s.completed_at, e.id AS exercise_id, e.name, '
          '  es.repetitions, es.duration_seconds, es.added_weight_kg, es.assistance_weight_kg '
          'FROM exercise_sets es '
          'JOIN exercise_logs l ON es.exercise_log_id = l.id '
          'JOIN workout_sessions s ON l.workout_session_id = s.id '
          'JOIN exercises e ON l.exercise_id = e.id '
          'WHERE es.completed = 1 AND s.completed_at IS NOT NULL '
          'ORDER BY s.completed_at, l.exercise_order, es.set_number',
          readsFrom: {
            _db.exerciseSets,
            _db.exerciseLogs,
            _db.workoutSessions,
            _db.exercises,
          },
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              SetPerformance(
                sessionId: r.read<int>('session_id'),
                exerciseId: r.read<int>('exercise_id'),
                exerciseName: r.read<String>('name'),
                performedAt: r.read<DateTime>('completed_at'),
                repetitions: r.readNullable<int>('repetitions'),
                durationSeconds: r.readNullable<int>('duration_seconds'),
                addedWeightKg: r.read<double>('added_weight_kg'),
                assistanceWeightKg: r.read<double>('assistance_weight_kg'),
              ),
          ],
        );
  }
}

final workoutStatsRepositoryProvider = Provider<WorkoutStatsRepository>(
  (ref) => WorkoutStatsRepository(ref.watch(databaseProvider)),
);
