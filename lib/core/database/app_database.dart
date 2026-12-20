import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/enums.dart';
import 'app_database.steps.dart';
import 'seed/exercise_seed.dart';
import 'seed/exercise_seed_v3.dart';
import 'seed/exercise_seed_v5.dart';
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
    ChallengeCheckIns,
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
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seed();
    },
    // Each schema version gets an explicit, tested step (see drift_schemas/
    // and test/drift/). Never drop user data silently.
    onUpgrade: stepByStep(
      from4To5: (m, schema) async {
        await _addMissingBuiltIns(exerciseSeedsV5);
      },
      from3To4: (m, schema) async {
        await m.createTable(schema.challengeCheckIns);
        await m.createIndex(schema.idxCheckinsChallenge);
      },
      from2To3: (m, schema) async {
        await _addMissingBuiltIns(exerciseSeedsV3);
      },
      from1To2: (m, schema) async {
        await m.addColumn(schema.exercises, schema.exercises.isArchived);
        await m.addColumn(schema.exerciseLogs, schema.exerciseLogs.loadMode);
        // Infer the load mode of existing logs from their recorded sets.
        await customStatement(
          'UPDATE exercise_logs SET load_mode = CASE '
          "WHEN EXISTS (SELECT 1 FROM exercise_sets s WHERE s.exercise_log_id = exercise_logs.id AND s.assistance_weight_kg > 0) THEN 'assisted' "
          "WHEN EXISTS (SELECT 1 FROM exercise_sets s WHERE s.exercise_log_id = exercise_logs.id AND s.added_weight_kg > 0) THEN 'weighted' "
          "ELSE 'bodyweight' END",
        );
      },
    ),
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
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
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

      for (final seed in [
        ...exerciseSeeds,
        ...exerciseSeedsV3,
        ...exerciseSeedsV5,
      ]) {
        await _insertSeed(seed, now);
      }
    });
  }

  Future<void> _insertSeed(ExerciseSeed seed, DateTime now) async {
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

  /// Adds the built-in [seeds] that are not already in the library. Names are
  /// compared case-insensitively, including archived and custom exercises, so
  /// nothing the user created or removed is duplicated.
  Future<void> _addMissingBuiltIns(List<ExerciseSeed> seeds) async {
    final now = _clock();
    final existing = {
      for (final row in await customSelect('SELECT name FROM exercises').get())
        row.read<String>('name').toLowerCase(),
    };
    for (final seed in seeds) {
      if (existing.add(seed.name.toLowerCase())) {
        await _insertSeed(seed, now);
      }
    }
  }
}
