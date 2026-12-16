import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/enums.dart';
import 'seed/exercise_seed.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    UserProfiles,
    Exercises,
    ExerciseSecondaryMuscles,
    WorkoutPlans,
    WorkoutDays,
    WorkoutDayExercises,
    WorkoutSessions,
    ExerciseLogs,
    ExerciseSets,
    BodyMetrics,
    Challenges,
    ProgressPhotos,
    NutritionLogs,
    WaterLogs,
    Goals,
    Achievements,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the on-device database. Pass [executor] in tests
  /// (e.g. `NativeDatabase.memory()`).
  AppDatabase([QueryExecutor? executor, DateTime Function()? clock])
    : _clock = clock ?? DateTime.now,
      super(executor ?? _openConnection());

  final DateTime Function() _clock;

  static const int profileRowId = 1;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seed();
    },
    // Future schema changes: bump schemaVersion and add a step here, e.g.
    // `if (from < 2) await m.addColumn(...)`. Never drop user data silently.
    onUpgrade: (m, from, to) async {},
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'voidfit',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }

  /// First-launch seed: the configurable baseline profile, default targets
  /// and the built-in exercise library. No activity history is created.
  Future<void> _seed() async {
    final now = _clock();
    await transaction(() async {
      await into(userProfiles).insert(
        UserProfilesCompanion.insert(
          id: const Value(profileRowId),
          heightCm: 177,
          startingWeightKg: 64,
          experienceLevel: ExperienceLevel.intermediate,
          primaryObjective: TrainingObjective.hypertrophy,
          secondaryObjective: const Value(TrainingObjective.strength),
          priorityMuscle: const Value(MuscleGroup.back),
          trainingApproach: TrainingApproach.calisthenics,
          baselinePullUpsMin: const Value(5),
          baselinePullUpsMax: const Value(9),
          baselinePushUpsMin: const Value(41),
          baselinePushUpsMax: const Value(60),
          programWeeks: const Value(7),
          createdAt: now,
          updatedAt: now,
        ),
      );

      const defaultTargets = {
        GoalType.dailyProtein: 120.0,
        GoalType.dailyWater: 3000.0,
        GoalType.weeklyWorkouts: 4.0,
      };
      for (final entry in defaultTargets.entries) {
        await into(goals).insert(
          GoalsCompanion.insert(
            goalType: entry.key,
            targetValue: entry.value,
            createdAt: now,
          ),
        );
      }

      for (final seed in exerciseSeeds) {
        final id = await into(exercises).insert(
          ExercisesCompanion.insert(
            name: seed.name,
            primaryMuscle: seed.primary,
            equipment: seed.equipment,
            category: seed.category,
            difficulty: seed.difficulty,
            trackingType: Value(seed.tracking),
            instructions: Value(seed.instructions),
            createdAt: now,
          ),
        );
        for (final muscle in seed.secondary) {
          await into(exerciseSecondaryMuscles).insert(
            ExerciseSecondaryMusclesCompanion.insert(
              exerciseId: id,
              muscle: muscle,
            ),
          );
        }
      }
    });
  }
}
