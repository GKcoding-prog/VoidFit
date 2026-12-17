// Drift check() constraints reference their own column getter by design.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../constants/enums.dart';

// All weights are stored in kilograms, lengths in centimetres, water in
// millilitres and durations in seconds. Conversion happens at the UI edge.

/// Single-row table (id is always 1) holding the user's profile and baseline.
class UserProfiles extends Table {
  IntColumn get id => integer()();
  TextColumn get displayName => text().nullable()();
  RealColumn get heightCm => real().check(heightCm.isBetweenValues(50, 280))();
  RealColumn get startingWeightKg =>
      real().check(startingWeightKg.isBetweenValues(20, 400))();
  TextColumn get experienceLevel => textEnum<ExperienceLevel>()();
  TextColumn get primaryObjective => textEnum<TrainingObjective>()();
  TextColumn get secondaryObjective =>
      textEnum<TrainingObjective>().nullable()();
  TextColumn get priorityMuscle => textEnum<MuscleGroup>().nullable()();
  TextColumn get trainingApproach => textEnum<TrainingApproach>()();
  IntColumn get baselinePullUpsMin => integer().nullable()();
  IntColumn get baselinePullUpsMax => integer().nullable()();
  IntColumn get baselinePushUpsMin => integer().nullable()();
  IntColumn get baselinePushUpsMax => integer().nullable()();
  IntColumn get programWeeks => integer()
      .withDefault(const Constant(7))
      .check(programWeeks.isBetweenValues(1, 104))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'idx_exercises_primary_muscle', columns: {#primaryMuscle})
class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get primaryMuscle => textEnum<MuscleGroup>()();
  TextColumn get equipment => textEnum<Equipment>()();
  TextColumn get category => textEnum<ExerciseCategory>()();
  TextColumn get difficulty => textEnum<Difficulty>()();
  TextColumn get trackingType =>
      textEnum<TrackingType>().withDefault(Constant(TrackingType.reps.name))();
  TextColumn get instructions => text().withDefault(const Constant(''))();
  TextColumn get imagePath => text().nullable()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  /// Hidden from pickers but kept because history references it (v2).
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

class ExerciseSecondaryMuscles extends Table {
  IntColumn get exerciseId =>
      integer().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get muscle => textEnum<MuscleGroup>()();

  @override
  Set<Column> get primaryKey => {exerciseId, muscle};
}

class WorkoutPlans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get durationWeeks => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@TableIndex(name: 'idx_workout_days_plan', columns: {#workoutPlanId})
class WorkoutDays extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutPlanId =>
      integer().references(WorkoutPlans, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get dayOrder => integer()();

  /// ISO weekday (1 = Monday … 7 = Sunday) the day is scheduled on, if any.
  IntColumn get weekday =>
      integer().nullable().check(weekday.isBetweenValues(1, 7))();
}

@TableIndex(name: 'idx_day_exercises_day', columns: {#workoutDayId})
class WorkoutDayExercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutDayId =>
      integer().references(WorkoutDays, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId =>
      integer().references(Exercises, #id, onDelete: KeyAction.restrict)();
  IntColumn get exerciseOrder => integer()();
  IntColumn get targetSets => integer().withDefault(const Constant(3))();
  IntColumn get targetRepsMin => integer().nullable()();
  IntColumn get targetRepsMax => integer().nullable()();
  IntColumn get restSeconds => integer().withDefault(const Constant(120))();
}

@TableIndex(name: 'idx_sessions_started', columns: {#startedAt})
@TableIndex(name: 'idx_sessions_completed', columns: {#completedAt})
class WorkoutSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutPlanId => integer().nullable().references(
    WorkoutPlans,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get workoutDayId => integer().nullable().references(
    WorkoutDays,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  DateTimeColumn get startedAt => dateTime()();

  /// Null while the session is in progress.
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get durationSeconds => integer().nullable()();

  /// Body weight at the time of the session, used for context only.
  RealColumn get bodyWeightKg => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

@TableIndex(name: 'idx_exercise_logs_session', columns: {#workoutSessionId})
@TableIndex(name: 'idx_exercise_logs_exercise', columns: {#exerciseId})
class ExerciseLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutSessionId =>
      integer().references(WorkoutSessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId =>
      integer().references(Exercises, #id, onDelete: KeyAction.restrict)();
  IntColumn get exerciseOrder => integer()();

  /// Whether set loads are added weight or assistance (v2).
  TextColumn get loadMode =>
      textEnum<LoadMode>().withDefault(Constant(LoadMode.bodyweight.name))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

/// A single set. Bodyweight, added load and assistance are kept separate so
/// that no arbitrary "effective load" formula is baked into stored data.
@TableIndex(name: 'idx_sets_log', columns: {#exerciseLogId})
class ExerciseSets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get exerciseLogId =>
      integer().references(ExerciseLogs, #id, onDelete: KeyAction.cascade)();
  IntColumn get setNumber => integer()();
  IntColumn get repetitions =>
      integer().nullable().check(repetitions.isBiggerOrEqualValue(0))();
  IntColumn get durationSeconds =>
      integer().nullable().check(durationSeconds.isBiggerOrEqualValue(0))();
  RealColumn get addedWeightKg => real()
      .withDefault(const Constant(0))
      .check(addedWeightKg.isBiggerOrEqualValue(0))();
  RealColumn get assistanceWeightKg => real()
      .withDefault(const Constant(0))
      .check(assistanceWeightKg.isBiggerOrEqualValue(0))();

  /// Perceived difficulty on an RPE-style 1–10 scale.
  IntColumn get difficulty =>
      integer().nullable().check(difficulty.isBetweenValues(1, 10))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
}

@TableIndex(name: 'idx_body_metrics_recorded', columns: {#recordedAt})
class BodyMetrics extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get recordedAt => dateTime()();
  RealColumn get weightKg => real().nullable()();
  RealColumn get chestCm => real().nullable()();
  RealColumn get shouldersCm => real().nullable()();
  RealColumn get waistCm => real().nullable()();
  RealColumn get leftArmCm => real().nullable()();
  RealColumn get rightArmCm => real().nullable()();
  RealColumn get leftForearmCm => real().nullable()();
  RealColumn get rightForearmCm => real().nullable()();
  RealColumn get leftThighCm => real().nullable()();
  RealColumn get rightThighCm => real().nullable()();
  RealColumn get neckCm => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class Challenges extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  DateTimeColumn get startDate => dateTime()();
  IntColumn get durationWeeks =>
      integer().check(durationWeeks.isBetweenValues(1, 104))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get completedAt => dateTime().nullable()();
}

@TableIndex(name: 'idx_photos_recorded', columns: {#recordedAt})
class ProgressPhotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get challengeId => integer().nullable().references(
    Challenges,
    #id,
    onDelete: KeyAction.setNull,
  )();
  DateTimeColumn get recordedAt => dateTime()();
  IntColumn get weekNumber =>
      integer().check(weekNumber.isBiggerOrEqualValue(0))();
  TextColumn get viewType => textEnum<PhotoView>()();

  /// Path relative to the app-private photo directory (never a blob).
  TextColumn get imagePath => text()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

@TableIndex(name: 'idx_nutrition_recorded', columns: {#recordedAt})
class NutritionLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get recordedAt => dateTime()();
  TextColumn get mealName => text().withLength(min: 1, max: 80)();
  TextColumn get foodDescription => text().withDefault(const Constant(''))();
  RealColumn get calories => real()
      .withDefault(const Constant(0))
      .check(calories.isBiggerOrEqualValue(0))();
  RealColumn get proteinG => real()
      .withDefault(const Constant(0))
      .check(proteinG.isBiggerOrEqualValue(0))();
  RealColumn get carbsG => real()
      .withDefault(const Constant(0))
      .check(carbsG.isBiggerOrEqualValue(0))();
  RealColumn get fatG => real()
      .withDefault(const Constant(0))
      .check(fatG.isBiggerOrEqualValue(0))();
}

@TableIndex(name: 'idx_water_recorded', columns: {#recordedAt})
class WaterLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get recordedAt => dateTime()();
  IntColumn get amountMl =>
      integer().check(amountMl.isBetweenValues(1, 5000))();
}

/// User targets. At most one active row per [goalType] (enforced by the
/// repository inside a transaction); history is kept as inactive rows.
@TableIndex(name: 'idx_goals_type_active', columns: {#goalType, #isActive})
class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get goalType => textEnum<GoalType>()();
  RealColumn get targetValue => real()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deadline => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

/// A weekly reflection during a challenge. One per challenge and week.
@TableIndex(name: 'idx_checkins_challenge', columns: {#challengeId})
class ChallengeCheckIns extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get challengeId =>
      integer().references(Challenges, #id, onDelete: KeyAction.cascade)();

  /// 1-based challenge week this check-in reflects on.
  IntColumn get weekNumber =>
      integer().check(weekNumber.isBiggerOrEqualValue(1))();
  DateTimeColumn get recordedAt => dateTime()();

  /// How the week felt, 1 (rough) to 5 (great). Optional.
  IntColumn get feeling =>
      integer().nullable().check(feeling.isBetweenValues(1, 5))();
  TextColumn get notes => text().withDefault(const Constant(''))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {challengeId, weekNumber},
  ];
}

class Achievements extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get achievementType => textEnum<AchievementType>().unique()();
  DateTimeColumn get achievedAt => dateTime()();

  /// JSON-encoded context (e.g. which workout triggered it).
  TextColumn get metadata => text().withDefault(const Constant('{}'))();
}
