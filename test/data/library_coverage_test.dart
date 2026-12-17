import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/constants/enums.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/exercises/data/exercise_repository.dart';
import 'package:voidfit/features/workouts/domain/workout_focus.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = testDatabase());
  tearDown(() => db.close());

  test('every focus gets at least 5 suggestions at every level', () async {
    final library = await ExerciseRepository(
      db,
      () => DateTime(2026, 12, 17),
    ).watchAll().first;
    for (final focus in WorkoutFocus.values) {
      for (final level in ExperienceLevel.values) {
        final r = recommendExercises(focus, library, level);
        expect(
          r.length,
          greaterThanOrEqualTo(5),
          reason: '${focus.label} / ${level.name}',
        );
      }
    }
  });

  test('chest day offers chest-primary work, not just secondary', () async {
    final library = await ExerciseRepository(
      db,
      () => DateTime(2026, 12, 17),
    ).watchAll().first;
    final r = recommendExercises(
      WorkoutFocus.chest,
      library,
      ExperienceLevel.intermediate,
    );
    expect(
      r.where((d) => d.exercise.primaryMuscle == MuscleGroup.chest).length,
      greaterThanOrEqualTo(5),
    );
  });
}
