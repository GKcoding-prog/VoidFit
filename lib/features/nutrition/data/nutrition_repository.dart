import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/date_utils.dart';

class DailyNutrition {
  const DailyNutrition({
    this.calories = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    this.waterMl = 0,
    this.mealCount = 0,
  });

  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final int waterMl;
  final int mealCount;
}

class NutritionRepository {
  NutritionRepository(this._db);

  final AppDatabase _db;

  /// Live totals for the calendar day containing [day].
  Stream<DailyNutrition> watchDailyTotals(DateTime day) {
    const range = 'recorded_at >= ?1 AND recorded_at < ?2';
    return _db
        .customSelect(
          'SELECT '
          '(SELECT COALESCE(SUM(calories), 0.0) FROM nutrition_logs WHERE $range) AS calories, '
          '(SELECT COALESCE(SUM(protein_g), 0.0) FROM nutrition_logs WHERE $range) AS protein, '
          '(SELECT COALESCE(SUM(carbs_g), 0.0) FROM nutrition_logs WHERE $range) AS carbs, '
          '(SELECT COALESCE(SUM(fat_g), 0.0) FROM nutrition_logs WHERE $range) AS fat, '
          '(SELECT COUNT(*) FROM nutrition_logs WHERE $range) AS meals, '
          '(SELECT COALESCE(SUM(amount_ml), 0) FROM water_logs WHERE $range) AS water',
          variables: [
            Variable.withDateTime(day.startOfDay),
            Variable.withDateTime(day.startOfNextDay),
          ],
          readsFrom: {_db.nutritionLogs, _db.waterLogs},
        )
        .watchSingle()
        .map(
          (row) => DailyNutrition(
            calories: row.read<double>('calories'),
            proteinG: row.read<double>('protein'),
            carbsG: row.read<double>('carbs'),
            fatG: row.read<double>('fat'),
            mealCount: row.read<int>('meals'),
            waterMl: row.read<int>('water'),
          ),
        );
  }

  Future<int> addWater(int amountMl, DateTime at) {
    return _db
        .into(_db.waterLogs)
        .insert(WaterLogsCompanion.insert(recordedAt: at, amountMl: amountMl));
  }

  /// Removes the most recent water entry of the given day (undo).
  Future<bool> removeLastWater(DateTime day) async {
    final last =
        await (_db.select(_db.waterLogs)
              ..where((w) => w.recordedAt.isBiggerOrEqualValue(day.startOfDay))
              ..where(
                (w) => w.recordedAt.isSmallerThanValue(day.startOfNextDay),
              )
              ..orderBy([(w) => OrderingTerm.desc(w.recordedAt)])
              ..limit(1))
            .getSingleOrNull();
    if (last == null) return false;
    await (_db.delete(_db.waterLogs)..where((w) => w.id.equals(last.id))).go();
    return true;
  }
}

final nutritionRepositoryProvider = Provider<NutritionRepository>(
  (ref) => NutritionRepository(ref.watch(databaseProvider)),
);

final todayNutritionProvider = StreamProvider<DailyNutrition>((ref) {
  final now = ref.watch(clockProvider)();
  return ref.watch(nutritionRepositoryProvider).watchDailyTotals(now);
});
