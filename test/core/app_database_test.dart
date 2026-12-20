import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/constants/enums.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/core/database/seed/exercise_seed.dart';
import 'package:voidfit/core/database/seed/exercise_seed_v3.dart';
import 'package:voidfit/core/database/seed/exercise_seed_v5.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test(
    'seeds baseline profile, default targets and exercise library',
    () async {
      final profile = await db.select(db.userProfiles).getSingle();
      expect(profile.heightCm, 177);
      expect(profile.startingWeightKg, 64);
      expect(profile.priorityMuscle, MuscleGroup.back);
      expect(profile.programWeeks, 7);

      final goals = await db.select(db.goals).get();
      expect(
        goals.map((g) => g.goalType),
        containsAll([
          GoalType.dailyProtein,
          GoalType.dailyWater,
          GoalType.weeklyWorkouts,
        ]),
      );

      final exercises = await db.select(db.exercises).get();
      expect(
        exercises,
        hasLength(
          exerciseSeeds.length +
              exerciseSeedsV3.length +
              exerciseSeedsV5.length,
        ),
      );
      expect(exercises.where((e) => e.isCustom), isEmpty);
    },
  );

  test('seeds no activity history', () async {
    expect(await db.select(db.workoutSessions).get(), isEmpty);
    expect(await db.select(db.bodyMetrics).get(), isEmpty);
    expect(await db.select(db.nutritionLogs).get(), isEmpty);
    expect(await db.select(db.achievements).get(), isEmpty);
  });

  test('enforces foreign keys and cascades deletes', () async {
    await expectLater(
      db
          .into(db.exerciseLogs)
          .insert(
            ExerciseLogsCompanion.insert(
              workoutSessionId: 999,
              exerciseId: 1,
              exerciseOrder: 0,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    final sessionId = await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            name: 'Test',
            startedAt: DateTime(2026, 1, 1),
          ),
        );
    final logId = await db
        .into(db.exerciseLogs)
        .insert(
          ExerciseLogsCompanion.insert(
            workoutSessionId: sessionId,
            exerciseId: 1,
            exerciseOrder: 0,
          ),
        );
    await db
        .into(db.exerciseSets)
        .insert(
          ExerciseSetsCompanion.insert(
            exerciseLogId: logId,
            setNumber: 1,
            repetitions: const Value(8),
          ),
        );
    await (db.delete(
      db.workoutSessions,
    )..where((s) => s.id.equals(sessionId))).go();
    expect(await db.select(db.exerciseSets).get(), isEmpty);
  });

  test('rejects invalid values via check constraints', () async {
    await expectLater(
      db
          .into(db.waterLogs)
          .insert(
            WaterLogsCompanion.insert(recordedAt: DateTime(2026), amountMl: -5),
          ),
      throwsA(isA<SqliteException>()),
    );
  });
}
