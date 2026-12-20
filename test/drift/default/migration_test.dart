// dart format width=80
// ignore_for_file: unused_local_variable, unused_import, prefer_single_quotes
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/core/database/seed/exercise_seed_v3.dart';
import 'package:voidfit/core/database/seed/exercise_seed_v5.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test('v1 → v2 keeps data and infers load modes', () async {
    final schema = await verifier.schemaAt(1);
    final raw = schema.rawDatabase;
    raw.execute(
      "INSERT INTO exercises (id, name, primary_muscle, equipment, category, "
      "difficulty, tracking_type, instructions, is_custom, created_at) VALUES "
      "(1, 'Pull-up', 'lats', 'pullUpBar', 'pull', 'intermediate', 'reps', '', 0, 0)",
    );
    raw.execute(
      "INSERT INTO workout_sessions (id, name, started_at, completed_at, notes) "
      "VALUES (1, 'Pull', 0, 100, '')",
    );
    raw.execute(
      'INSERT INTO exercise_logs (id, workout_session_id, exercise_id, '
      "exercise_order, notes) VALUES (1, 1, 1, 0, ''), (2, 1, 1, 1, ''), "
      "(3, 1, 1, 2, '')",
    );
    raw.execute(
      'INSERT INTO exercise_sets (exercise_log_id, set_number, repetitions, '
      'added_weight_kg, assistance_weight_kg, completed) VALUES '
      '(1, 1, 8, 0, 0, 1), (2, 1, 5, 10, 0, 1), (3, 1, 10, 0, 15, 1)',
    );

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    final logs = await (db.select(
      db.exerciseLogs,
    )..orderBy([(l) => OrderingTerm.asc(l.id)])).get();
    expect(logs.map((l) => l.loadMode.name), [
      'bodyweight',
      'weighted',
      'assisted',
    ]);
    final exercise = await db.select(db.exercises).getSingle();
    expect(exercise.name, 'Pull-up');
    expect(exercise.isArchived, isFalse);
    expect(await db.select(db.exerciseSets).get(), hasLength(3));
    await db.close();
  });

  test(
    'v2 → v3 adds new built-ins without duplicating or losing data',
    () async {
      final schema = await verifier.schemaAt(2);
      final raw = schema.rawDatabase;
      raw.execute(
        "INSERT INTO exercises (id, name, primary_muscle, equipment, category, "
        "difficulty, tracking_type, instructions, is_custom, is_archived, created_at) VALUES "
        "(1, 'Pull-up', 'lats', 'pullUpBar', 'pull', 'intermediate', 'reps', '', 0, 0, 0), "
        "(2, 'crunch', 'abs', 'none', 'core', 'beginner', 'reps', 'mine', 1, 0, 0)",
      );

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 3);

      final all = await db.select(db.exercises).get();
      final names = all.map((e) => e.name.toLowerCase()).toList();
      expect(names.toSet(), hasLength(names.length)); // no duplicates
      expect(names.where((n) => n == 'crunch'), hasLength(1));
      expect(all.firstWhere((e) => e.id == 2).instructions, 'mine');
      expect(all.length, 2 + exerciseSeedsV3.length - 1);
      expect(names, contains('glute bridge'));
      expect((await db.select(db.exerciseSecondaryMuscles).get()), isNotEmpty);
      await db.close();
    },
  );

  test('v3 → v4 adds check-ins and keeps challenges', () async {
    final schema = await verifier.schemaAt(3);
    schema.rawDatabase.execute(
      "INSERT INTO challenges (id, name, start_date, duration_weeks, is_active) "
      "VALUES (1, '7-week', 0, 7, 1)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 4);
    expect(await db.select(db.challenges).get(), hasLength(1));
    await db
        .into(db.challengeCheckIns)
        .insert(
          ChallengeCheckInsCompanion.insert(
            challengeId: 1,
            weekNumber: 1,
            recordedAt: DateTime(2026),
          ),
        );
    expect(await db.select(db.challengeCheckIns).get(), hasLength(1));
    await db.close();
  });

  test(
    'v4 → v5 adds gym exercises without duplicating or losing data',
    () async {
      final schema = await verifier.schemaAt(4);
      schema.rawDatabase.execute(
        "INSERT INTO exercises (id, name, primary_muscle, equipment, category, "
        "difficulty, tracking_type, instructions, is_custom, is_archived, created_at) VALUES "
        "(1, 'Pull-up', 'lats', 'pullUpBar', 'pull', 'intermediate', 'reps', '', 0, 0, 0), "
        "(2, 'deadlift', 'lowerBack', 'weights', 'pull', 'beginner', 'reps', 'mine', 1, 0, 0)",
      );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 5);

      final all = await db.select(db.exercises).get();
      final names = all.map((e) => e.name.toLowerCase()).toList();
      expect(names.toSet(), hasLength(names.length));
      expect(all.firstWhere((e) => e.id == 2).instructions, 'mine');
      expect(all.length, 2 + exerciseSeedsV5.length - 1);
      final press = all.firstWhere((e) => e.name == 'Barbell bench press');
      expect(press.equipment.name, 'barbell');
      await db.close();
    },
  );
}
