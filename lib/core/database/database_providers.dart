import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/current_day.dart';
import 'app_database.dart';

/// The single app database. Overridden with an in-memory database in tests.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Source of "now". Overridable for deterministic tests.
///
/// Depends on [currentDayProvider] and returns a fresh closure each time, so
/// every provider reading "today" through the clock is rebuilt when the date
/// changes (midnight, or resuming the app on a new day).
final clockProvider = Provider<DateTime Function()>((ref) {
  ref.watch(currentDayProvider);
  return () => DateTime.now();
});
