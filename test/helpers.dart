import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:voidfit/core/database/app_database.dart';

/// Fresh in-memory database, seeded exactly like a first launch.
AppDatabase testDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);
