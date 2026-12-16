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

class ExerciseRepository {
  ExerciseRepository(this._db);

  final AppDatabase _db;

  /// Full library ordered by name, with secondary muscles attached.
  Stream<List<ExerciseDetails>> watchAll() {
    final query = _db.select(_db.exercises).join([
      leftOuterJoin(
        _db.exerciseSecondaryMuscles,
        _db.exerciseSecondaryMuscles.exerciseId.equalsExp(_db.exercises.id),
      ),
    ])..orderBy([OrderingTerm.asc(_db.exercises.name.collate(Collate.noCase))]);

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
}

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => ExerciseRepository(ref.watch(databaseProvider)),
);

final exerciseLibraryProvider = StreamProvider<List<ExerciseDetails>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchAll(),
);
