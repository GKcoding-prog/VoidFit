import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';

/// An exercise together with its secondary muscle groups.
class ExerciseDetails {
  const ExerciseDetails(this.exercise, this.secondaryMuscles);
  final Exercise exercise;
  final List<MuscleGroup> secondaryMuscles;

  /// Every muscle this exercise trains, primary first.
  Iterable<MuscleGroup> get allMuscles => [
    exercise.primaryMuscle,
    ...secondaryMuscles,
  ];
}

/// Editable fields of an exercise.
class ExerciseDraft {
  const ExerciseDraft({
    required this.name,
    required this.primaryMuscle,
    this.secondaryMuscles = const {},
    required this.equipment,
    required this.category,
    required this.difficulty,
    required this.trackingType,
    this.instructions = '',
  });

  final String name;
  final MuscleGroup primaryMuscle;
  final Set<MuscleGroup> secondaryMuscles;
  final Equipment equipment;
  final ExerciseCategory category;
  final Difficulty difficulty;
  final TrackingType trackingType;
  final String instructions;
}

enum RemoveResult { deleted, archived }

class DuplicateExerciseNameException implements Exception {
  const DuplicateExerciseNameException(this.name);
  final String name;
}

/// One finished session's sets for a single exercise.
class ExerciseSessionHistory {
  const ExerciseSessionHistory({
    required this.sessionId,
    required this.sessionName,
    required this.completedAt,
    required this.loadMode,
    required this.sets,
  });

  final int sessionId;
  final String sessionName;
  final DateTime completedAt;
  final LoadMode loadMode;
  final List<ExerciseSet> sets;
}

class ExerciseRepository {
  ExerciseRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Library ordered by name, with secondary muscles attached.
  Stream<List<ExerciseDetails>> watchAll({bool includeArchived = false}) {
    final query =
        _db.select(_db.exercises).join([
            leftOuterJoin(
              _db.exerciseSecondaryMuscles,
              _db.exerciseSecondaryMuscles.exerciseId.equalsExp(
                _db.exercises.id,
              ),
            ),
          ])
          ..where(
            includeArchived
                ? const Constant(true)
                : _db.exercises.isArchived.equals(false),
          )
          ..orderBy([
            OrderingTerm.asc(_db.exercises.name.collate(Collate.noCase)),
          ]);

    return query.watch().map((rows) {
      final byId = <int, Exercise>{};
      final secondary = <int, List<MuscleGroup>>{};
      for (final row in rows) {
        final e = row.readTable(_db.exercises);
        byId[e.id] = e;
        final s = row.readTableOrNull(_db.exerciseSecondaryMuscles);
        final list = secondary.putIfAbsent(e.id, () => []);
        if (s != null) list.add(s.muscle);
      }
      return [
        for (final e in byId.values)
          ExerciseDetails(e, secondary[e.id] ?? const []),
      ];
    });
  }

  Stream<ExerciseDetails?> watchExercise(int id) =>
      watchAll(includeArchived: true)
          .map((all) => all.where((d) => d.exercise.id == id).firstOrNull);

  Future<void> _checkUniqueName(String name, {int? exceptId}) async {
    final clash =
        await (_db.select(_db.exercises)..where(
              (e) =>
                  e.name.lower().equals(name.trim().toLowerCase()) &
                  (exceptId == null
                      ? const Constant(true)
                      : e.id.equals(exceptId).not()),
            ))
            .getSingleOrNull();
    if (clash != null) throw DuplicateExerciseNameException(clash.name);
  }

  Future<int> create(ExerciseDraft d) {
    return _db.transaction(() async {
      await _checkUniqueName(d.name);
      final id = await _db
          .into(_db.exercises)
          .insert(
            ExercisesCompanion.insert(
              name: d.name.trim(),
              primaryMuscle: d.primaryMuscle,
              equipment: d.equipment,
              category: d.category,
              difficulty: d.difficulty,
              trackingType: Value(d.trackingType),
              instructions: Value(d.instructions.trim()),
              isCustom: const Value(true),
              createdAt: _clock(),
            ),
          );
      await _writeSecondary(id, d);
      return id;
    });
  }

  Future<void> update(int id, ExerciseDraft d) {
    return _db.transaction(() async {
      await _checkUniqueName(d.name, exceptId: id);
      await (_db.update(_db.exercises)..where((e) => e.id.equals(id))).write(
        ExercisesCompanion(
          name: Value(d.name.trim()),
          primaryMuscle: Value(d.primaryMuscle),
          equipment: Value(d.equipment),
          category: Value(d.category),
          difficulty: Value(d.difficulty),
          trackingType: Value(d.trackingType),
          instructions: Value(d.instructions.trim()),
        ),
      );
      await (_db.delete(
        _db.exerciseSecondaryMuscles,
      )..where((s) => s.exerciseId.equals(id))).go();
      await _writeSecondary(id, d);
    });
  }

  Future<void> _writeSecondary(int id, ExerciseDraft d) async {
    for (final m in d.secondaryMuscles.where((m) => m != d.primaryMuscle)) {
      await _db
          .into(_db.exerciseSecondaryMuscles)
          .insert(
            ExerciseSecondaryMusclesCompanion.insert(exerciseId: id, muscle: m),
          );
    }
  }

  /// Whether any logged session or plan references the exercise.
  Future<bool> isInUse(int id) async {
    final logs =
        await (_db.select(_db.exerciseLogs)
              ..where((l) => l.exerciseId.equals(id))
              ..limit(1))
            .get();
    if (logs.isNotEmpty) return true;
    final planned =
        await (_db.select(_db.workoutDayExercises)
              ..where((x) => x.exerciseId.equals(id))
              ..limit(1))
            .get();
    return planned.isNotEmpty;
  }

  /// Deletes unused custom exercises; archives anything else so history and
  /// plans that reference it stay intact.
  Future<RemoveResult> remove(int id) {
    return _db.transaction(() async {
      final e = await (_db.select(
        _db.exercises,
      )..where((x) => x.id.equals(id))).getSingle();
      if (e.isCustom && !await isInUse(id)) {
        await (_db.delete(_db.exercises)..where((x) => x.id.equals(id))).go();
        return RemoveResult.deleted;
      }
      await setArchived(id, true);
      return RemoveResult.archived;
    });
  }

  Future<void> setArchived(int id, bool archived) =>
      (_db.update(_db.exercises)..where((e) => e.id.equals(id))).write(
        ExercisesCompanion(isArchived: Value(archived)),
      );

  /// Finished sessions that included [exerciseId], newest first.
  Stream<List<ExerciseSessionHistory>> watchHistory(int exerciseId) {
    final l = _db.exerciseLogs;
    final s = _db.workoutSessions;
    final query =
        _db.select(l).join([
            innerJoin(s, s.id.equalsExp(l.workoutSessionId)),
            innerJoin(
              _db.exerciseSets,
              _db.exerciseSets.exerciseLogId.equalsExp(l.id),
            ),
          ])
          ..where(l.exerciseId.equals(exerciseId))
          ..where(s.completedAt.isNotNull())
          ..where(_db.exerciseSets.completed.equals(true))
          ..orderBy([
            OrderingTerm.desc(s.completedAt),
            OrderingTerm.asc(l.exerciseOrder),
            OrderingTerm.asc(_db.exerciseSets.setNumber),
          ]);
    return query.watch().map((rows) {
      final byLog = <int, ExerciseSessionHistory>{};
      for (final r in rows) {
        final log = r.readTable(l);
        final session = r.readTable(s);
        final entry = byLog.putIfAbsent(
          log.id,
          () => ExerciseSessionHistory(
            sessionId: session.id,
            sessionName: session.name,
            completedAt: session.completedAt!,
            loadMode: log.loadMode,
            sets: [],
          ),
        );
        entry.sets.add(r.readTable(_db.exerciseSets));
      }
      return byLog.values.toList();
    });
  }
}

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) =>
      ExerciseRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final exerciseLibraryProvider = StreamProvider<List<ExerciseDetails>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchAll(),
);

final archivedInclusiveLibraryProvider = StreamProvider<List<ExerciseDetails>>(
  (ref) =>
      ref.watch(exerciseRepositoryProvider).watchAll(includeArchived: true),
);

final exerciseDetailsProvider = StreamProvider.family<ExerciseDetails?, int>(
  (ref, id) => ref.watch(exerciseRepositoryProvider).watchExercise(id),
);

final exerciseHistoryProvider =
    StreamProvider.family<List<ExerciseSessionHistory>, int>(
      (ref, id) => ref.watch(exerciseRepositoryProvider).watchHistory(id),
    );
