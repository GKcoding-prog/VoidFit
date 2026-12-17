import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/constants/enums.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/exercises/data/exercise_repository.dart';
import 'package:voidfit/features/workouts/domain/workout_focus.dart';

int _id = 0;
ExerciseDetails ex(
  String name,
  MuscleGroup primary,
  ExerciseCategory category,
  Difficulty difficulty, {
  List<MuscleGroup> secondary = const [],
  bool archived = false,
}) => ExerciseDetails(
  Exercise(
    id: ++_id,
    name: name,
    primaryMuscle: primary,
    equipment: Equipment.none,
    category: category,
    difficulty: difficulty,
    trackingType: TrackingType.reps,
    instructions: '',
    isCustom: false,
    isArchived: archived,
    createdAt: DateTime(2026),
  ),
  secondary,
);

void main() {
  final library = [
    ex(
      'Push-up',
      MuscleGroup.chest,
      ExerciseCategory.push,
      Difficulty.beginner,
    ),
    ex(
      'Decline push-up',
      MuscleGroup.chest,
      ExerciseCategory.push,
      Difficulty.intermediate,
    ),
    ex(
      'Archimedean push-up',
      MuscleGroup.chest,
      ExerciseCategory.push,
      Difficulty.advanced,
    ),
    ex(
      'Dip',
      MuscleGroup.triceps,
      ExerciseCategory.push,
      Difficulty.intermediate,
      secondary: [MuscleGroup.chest],
    ),
    ex(
      'Old chest thing',
      MuscleGroup.chest,
      ExerciseCategory.push,
      Difficulty.beginner,
      archived: true,
    ),
    ex(
      'Pull-up',
      MuscleGroup.lats,
      ExerciseCategory.pull,
      Difficulty.intermediate,
    ),
    ex('Squat', MuscleGroup.quads, ExerciseCategory.legs, Difficulty.beginner),
    ex('Plank', MuscleGroup.abs, ExerciseCategory.core, Difficulty.beginner),
  ];
  List<String> names(List<ExerciseDetails> l) => [
    for (final d in l) d.exercise.name,
  ];

  test('chest day: direct matches first, closest to level first', () {
    final r = recommendExercises(
      WorkoutFocus.chest,
      library,
      ExperienceLevel.intermediate,
    );
    expect(names(r), [
      'Decline push-up', // exact level
      'Push-up', // one easier
      'Archimedean push-up', // one harder (penalised x2)
      'Dip', // secondary-only tier comes last
    ]);
  });

  test('beginners get easier exercises first', () {
    final r = recommendExercises(
      WorkoutFocus.chest,
      library,
      ExperienceLevel.beginner,
    );
    expect(names(r).first, 'Push-up');
  });

  test('never suggests archived exercises or other muscles', () {
    final r = recommendExercises(
      WorkoutFocus.chest,
      library,
      ExperienceLevel.beginner,
    );
    expect(names(r), isNot(contains('Old chest thing')));
    expect(names(r), isNot(contains('Squat')));
  });

  test('push day is category based; limit respected', () {
    final r = recommendExercises(
      WorkoutFocus.push,
      library,
      ExperienceLevel.intermediate,
      limit: 2,
    );
    expect(r, hasLength(2));
    expect(
      r.every((d) => d.exercise.category == ExerciseCategory.push),
      isTrue,
    );
  });

  test('full body takes one of each pattern before repeating', () {
    final r = recommendExercises(
      WorkoutFocus.fullBody,
      library,
      ExperienceLevel.intermediate,
      limit: 5,
    );
    expect(r.take(4).map((d) => d.exercise.category).toSet(), {
      ExerciseCategory.push,
      ExerciseCategory.pull,
      ExerciseCategory.legs,
      ExerciseCategory.core,
    });
  });

  test('fromName matches labels case-insensitively', () {
    expect(WorkoutFocus.fromName(' chest '), WorkoutFocus.chest);
    expect(WorkoutFocus.fromName('Leg day'), isNull);
  });
}
