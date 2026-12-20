/// Domain enums shared across features.
///
/// These are persisted by *name* (Drift `textEnum`). Renaming a value is a
/// schema change and requires a migration; adding values is safe.
library;

enum MuscleGroup {
  chest('Chest'),
  back('Back'),
  lats('Lats'),
  upperBack('Upper back'),
  shoulders('Shoulders'),
  rearDelts('Rear deltoids'),
  biceps('Biceps'),
  triceps('Triceps'),
  forearms('Forearms'),
  abs('Abdominals'),
  lowerBack('Lower back'),
  quads('Quadriceps'),
  hamstrings('Hamstrings'),
  glutes('Glutes'),
  calves('Calves');

  const MuscleGroup(this.label);
  final String label;
}

enum Equipment {
  none('No equipment'),
  pullUpBar('Pull-up bar'),
  dipStation('Dip station'),
  lowBar('Low bar / table'),
  rings('Gymnastic rings'),
  parallettes('Parallettes'),
  bench('Bench / box'),
  weights('Weights'),
  resistanceBand('Resistance band'),
  other('Other'),
  barbell('Barbell'),
  dumbbell('Dumbbells'),
  kettlebell('Kettlebell'),
  cable('Cable machine'),
  machine('Machine');

  const Equipment(this.label);
  final String label;

  /// Needs a gym (loaded bars, dumbbells, cables, machines).
  bool get isGym => switch (this) {
    barbell || dumbbell || kettlebell || cable || machine || weights => true,
    _ => false,
  };
}

/// Broad split of the library used by the browser filter.
enum ExerciseStyle {
  bodyweight('Bodyweight'),
  gym('Gym');

  const ExerciseStyle(this.label);
  final String label;

  static ExerciseStyle of(Equipment e) => e.isGym ? gym : bodyweight;
}

enum ExerciseCategory {
  push('Push'),
  pull('Pull'),
  legs('Legs'),
  core('Core'),
  other('Other');

  const ExerciseCategory(this.label);
  final String label;
}

enum Difficulty {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  const Difficulty(this.label);
  final String label;
}

/// How a set of an exercise is measured.
enum TrackingType {
  reps('Repetitions'),
  duration('Duration');

  const TrackingType(this.label);
  final String label;
}

/// How external load is applied to a logged exercise. Determines whether a
/// set's load value is added weight or assistance (e.g. band / machine).
enum LoadMode {
  bodyweight('Bodyweight'),
  weighted('Weighted'),
  assisted('Assisted');

  const LoadMode(this.label);
  final String label;
}

enum ExperienceLevel {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  const ExperienceLevel(this.label);
  final String label;
}

enum TrainingObjective {
  hypertrophy('Muscle hypertrophy'),
  strength('Strength development'),
  endurance('Muscular endurance'),
  fatLoss('Fat loss'),
  skill('Skill development'),
  generalFitness('General fitness');

  const TrainingObjective(this.label);
  final String label;
}

enum TrainingApproach {
  calisthenics('Calisthenics'),
  weightedCalisthenics('Weighted calisthenics'),
  hybrid('Hybrid'),
  freeWeights('Free weights');

  const TrainingApproach(this.label);
  final String label;
}

enum PhotoView {
  frontRelaxed('Front relaxed'),
  frontFlexed('Front flexed'),
  sideRelaxed('Side relaxed'),
  backRelaxed('Back relaxed'),
  backLatSpread('Back lat spread');

  const PhotoView(this.label);
  final String label;
}

/// User-configurable targets. Units are given by [unit].
enum GoalType {
  dailyProtein('Daily protein', 'g'),
  dailyCalories('Daily calories', 'kcal'),
  dailyCarbs('Daily carbohydrates', 'g'),
  dailyFat('Daily fat', 'g'),
  dailyWater('Daily water', 'ml'),
  weeklyWorkouts('Workouts per week', 'sessions'),
  targetBodyWeight('Target body weight', 'kg'),
  pullUpTarget('Pull-up target', 'reps'),
  pushUpTarget('Push-up target', 'reps');

  const GoalType(this.label, this.unit);
  final String label;
  final String unit;
}

enum AchievementType {
  firstWorkout,
  firstPersonalRecord,
  sevenDayStreak,
  firstCheckpoint,
  challengeCompleted,
}
