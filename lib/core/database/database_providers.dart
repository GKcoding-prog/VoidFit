import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// The single app database. Overridden with an in-memory database in tests.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Source of "now". Overridable for deterministic tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
