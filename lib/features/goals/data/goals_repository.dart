import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';

class GoalsRepository {
  GoalsRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Active target values keyed by type. Types without a target are absent.
  Stream<Map<GoalType, double>> watchActiveTargets() {
    final query = _db.select(_db.goals)..where((g) => g.isActive.equals(true));
    return query.watch().map(
      (rows) => {for (final g in rows) g.goalType: g.targetValue},
    );
  }

  /// Replaces the active target for [type]. Passing null clears it. The
  /// previous target is kept as an inactive row for history.
  Future<void> setTarget(GoalType type, double? value) {
    return _db.transaction(() async {
      await (_db.update(_db.goals)..where(
            (g) => g.goalType.equalsValue(type) & g.isActive.equals(true),
          ))
          .write(const GoalsCompanion(isActive: Value(false)));
      if (value != null) {
        await _db
            .into(_db.goals)
            .insert(
              GoalsCompanion.insert(
                goalType: type,
                targetValue: value,
                createdAt: _clock(),
              ),
            );
      }
    });
  }
}

final goalsRepositoryProvider = Provider<GoalsRepository>(
  (ref) =>
      GoalsRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final activeTargetsProvider = StreamProvider<Map<GoalType, double>>(
  (ref) => ref.watch(goalsRepositoryProvider).watchActiveTargets(),
);
