import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../domain/body_measurements.dart';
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

  static Map<MeasurementSite, double> _valuesOf(BodyMetric r) => {
    for (final e in {
      MeasurementSite.chest: r.chestCm,
      MeasurementSite.shoulders: r.shouldersCm,
      MeasurementSite.waist: r.waistCm,
      MeasurementSite.neck: r.neckCm,
      MeasurementSite.leftArm: r.leftArmCm,
      MeasurementSite.rightArm: r.rightArmCm,
      MeasurementSite.leftForearm: r.leftForearmCm,
      MeasurementSite.rightForearm: r.rightForearmCm,
      MeasurementSite.leftThigh: r.leftThighCm,
      MeasurementSite.rightThigh: r.rightThighCm,
    }.entries)
      if (e.value != null) e.key: e.value!,
  };

  /// Entries with at least one tape measurement, oldest first.
  Stream<List<MeasurementEntry>> watchMeasurements() {
    final query = _db.select(_db.bodyMetrics)
      ..orderBy([(m) => OrderingTerm.asc(m.recordedAt)]);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          if (_valuesOf(r).isNotEmpty)
            MeasurementEntry(r.id, r.recordedAt, _valuesOf(r), r.notes),
      ],
    );
  }

  Future<int> logMeasurements(
    Map<MeasurementSite, double> values,
    DateTime at, {
    String notes = '',
  }) {
    assert(values.isNotEmpty, 'Nothing to log');
    double? v(MeasurementSite s) => values[s];
    return _db
        .into(_db.bodyMetrics)
        .insert(
          BodyMetricsCompanion.insert(
            recordedAt: at,
            chestCm: Value(v(MeasurementSite.chest)),
            shouldersCm: Value(v(MeasurementSite.shoulders)),
            waistCm: Value(v(MeasurementSite.waist)),
            neckCm: Value(v(MeasurementSite.neck)),
            leftArmCm: Value(v(MeasurementSite.leftArm)),
            rightArmCm: Value(v(MeasurementSite.rightArm)),
            leftForearmCm: Value(v(MeasurementSite.leftForearm)),
            rightForearmCm: Value(v(MeasurementSite.rightForearm)),
            leftThighCm: Value(v(MeasurementSite.leftThigh)),
            rightThighCm: Value(v(MeasurementSite.rightThigh)),
            notes: Value(notes.trim()),
          ),
        );
  }

  Future<void> deleteEntry(int id) =>
      (_db.delete(_db.bodyMetrics)..where((m) => m.id.equals(id))).go();
}

final bodyMetricsRepositoryProvider = Provider<BodyMetricsRepository>(
  (ref) => BodyMetricsRepository(ref.watch(databaseProvider)),
);

final weightEntriesProvider = StreamProvider<List<WeightEntry>>(
  (ref) => ref.watch(bodyMetricsRepositoryProvider).watchWeightEntries(),
);

final measurementsProvider = StreamProvider<List<MeasurementEntry>>(
  (ref) => ref.watch(bodyMetricsRepositoryProvider).watchMeasurements(),
);
