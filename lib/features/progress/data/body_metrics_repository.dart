import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../domain/weight_trend.dart';

class BodyMetricsRepository {
  BodyMetricsRepository(this._db);

  final AppDatabase _db;

  /// All weigh-ins, oldest first.
  Stream<List<WeightEntry>> watchWeightEntries() {
    final query = _db.select(_db.bodyMetrics)
      ..where((m) => m.weightKg.isNotNull())
      ..orderBy([(m) => OrderingTerm.asc(m.recordedAt)]);
    return query.watch().map(
      (rows) => [for (final r in rows) WeightEntry(r.recordedAt, r.weightKg!)],
    );
  }

  Future<int> logWeight(double kg, DateTime at) {
    return _db
        .into(_db.bodyMetrics)
        .insert(
          BodyMetricsCompanion.insert(recordedAt: at, weightKg: Value(kg)),
        );
  }
}

final bodyMetricsRepositoryProvider = Provider<BodyMetricsRepository>(
  (ref) => BodyMetricsRepository(ref.watch(databaseProvider)),
);

final weightEntriesProvider = StreamProvider<List<WeightEntry>>(
  (ref) => ref.watch(bodyMetricsRepositoryProvider).watchWeightEntries(),
);
