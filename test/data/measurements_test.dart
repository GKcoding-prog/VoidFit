import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/progress/data/body_metrics_repository.dart';
import 'package:voidfit/features/progress/domain/body_measurements.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late BodyMetricsRepository repo;
  setUp(() {
    db = testDatabase();
    repo = BodyMetricsRepository(db);
  });
  tearDown(() => db.close());

  test('weigh-ins are not measurements and vice versa', () async {
    await repo.logWeight(64, DateTime(2026, 12, 1));
    expect(await repo.watchMeasurements().first, isEmpty);
    await repo.logMeasurements({
      MeasurementSite.waist: 78,
    }, DateTime(2026, 12, 2));
    expect((await repo.watchMeasurements().first).single.values, {
      MeasurementSite.waist: 78,
    });
    expect(await repo.watchWeightEntries().first, hasLength(1));
  });

  test('change compares the last two readings of a site', () async {
    await repo.logMeasurements({
      MeasurementSite.waist: 80,
      MeasurementSite.chest: 95,
    }, DateTime(2026, 12, 1));
    await repo.logMeasurements({
      MeasurementSite.waist: 78.5,
    }, DateTime(2026, 12, 8));
    final entries = await repo.watchMeasurements().first;
    expect(latestChange(entries, MeasurementSite.waist), closeTo(-1.5, 1e-9));
    expect(latestChange(entries, MeasurementSite.chest), isNull);
    expect(latestValue(entries, MeasurementSite.chest), 95);
  });
}
