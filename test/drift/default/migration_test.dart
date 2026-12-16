// dart format width=80
// ignore_for_file: unused_local_variable, unused_import, prefer_single_quotes
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
