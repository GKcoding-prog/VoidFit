import '../../../core/constants/enums.dart';
import '../../exercises/data/exercise_repository.dart';

/// What a training day concentrates on ("chest day", "push day", …).
enum WorkoutFocus {
  chest('Chest', muscles: {MuscleGroup.chest}),
  back(
    'Back',
    muscles: {
      MuscleGroup.lats,
      MuscleGroup.upperBack,
      MuscleGroup.back,
      MuscleGroup.lowerBack,
      MuscleGroup.rearDelts,
    },
  ),
  shoulders(
    'Shoulders',
    muscles: {MuscleGroup.shoulders, MuscleGroup.rearDelts},
  ),
  arms(
    'Arms',
    muscles: {MuscleGroup.biceps, MuscleGroup.triceps, MuscleGroup.forearms},
  ),
  legs(
    'Legs',
    muscles: {
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.glutes,
      MuscleGroup.calves,
    },
    category: ExerciseCategory.legs,
  ),
  core('Core', muscles: {MuscleGroup.abs}, category: ExerciseCategory.core),
  push('Push', category: ExerciseCategory.push),
  pull('Pull', category: ExerciseCategory.pull),
  fullBody('Full body');

  const WorkoutFocus(this.label, {this.muscles = const {}, this.category});

  final String label;

  /// Muscles that count as this focus's primary targets.
  final Set<MuscleGroup> muscles;

  /// For category-based days (push/pull) — and as a fallback for legs/core.
  final ExerciseCategory? category;

  /// The focus whose [label] equals [name] (case-insensitive), if any.
  static WorkoutFocus? fromName(String name) {
    final n = name.trim().toLowerCase();
    for (final f in values) {
      if (f.label.toLowerCase() == n) return f;
    }
    return null;
  }
}

/// Exercises worth doing on a [focus] day, best first.
///
/// Ranking: direct matches first (primary muscle / category), then exercises
/// that only train the focus as a secondary muscle; within a tier, exercises
/// closest to the lifter's [level] come first, with harder-than-level ones
/// penalised more than easier ones. A full-body day takes the best exercise of
/// each movement pattern before any second pick. Archived exercises are never
/// suggested. Deterministic (ties break on name).
List<ExerciseDetails> recommendExercises(
  WorkoutFocus focus,
  Iterable<ExerciseDetails> library,
  ExperienceLevel level, {
  int limit = 8,
}) {
  final levelIndex = level.index;
  int cost(ExerciseDetails d) {
    final delta = d.exercise.difficulty.index - levelIndex;
    return delta > 0 ? delta * 2 : -delta;
  }

  int compare(ExerciseDetails a, ExerciseDetails b) {
    final c = cost(a).compareTo(cost(b));
    return c != 0 ? c : a.exercise.name.compareTo(b.exercise.name);
  }

  final pool = library.where((d) => !d.exercise.isArchived).toList();

  if (focus == WorkoutFocus.fullBody) {
    const patterns = [
      ExerciseCategory.push,
      ExerciseCategory.pull,
      ExerciseCategory.legs,
      ExerciseCategory.core,
    ];
    final byPattern = [
      for (final p in patterns)
        pool.where((d) => d.exercise.category == p).toList()..sort(compare),
    ];
    final result = <ExerciseDetails>[];
    for (var round = 0; result.length < limit; round++) {
      var added = false;
      for (final list in byPattern) {
        if (round < list.length && result.length < limit) {
          result.add(list[round]);
          added = true;
        }
      }
      if (!added) break;
    }
    return result;
  }

  int tier(ExerciseDetails d) {
    final e = d.exercise;
    if (focus.muscles.contains(e.primaryMuscle)) return 0;
    if (focus.category != null && e.category == focus.category) return 0;
    if (d.secondaryMuscles.any(focus.muscles.contains)) return 1;
    return 2;
  }

  final ranked =
      [
        for (final d in pool)
          if (tier(d) < 2) d,
      ]..sort((a, b) {
        final t = tier(a).compareTo(tier(b));
        return t != 0 ? t : compare(a, b);
      });
  return ranked.take(limit).toList();
}
