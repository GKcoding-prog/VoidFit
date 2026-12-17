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

class DayTotals {
  const DayTotals({
    required this.date,
    required this.calories,
    required this.proteinG,
    required this.waterMl,
  });

  final DateTime date;
  final double calories;
  final double proteinG;
  final int waterMl;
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

  /// Per-day totals for the [days] calendar days ending with [today],
  /// oldest first. Days without entries are present with zero totals.
  Stream<List<DayTotals>> watchHistory(DateTime today, {int days = 7}) {
    final first = DateTime(today.year, today.month, today.day - (days - 1));
    final end = today.startOfNextDay;
    return _db
        .customSelect(
          'SELECT d, SUM(cal) AS cal, SUM(pro) AS pro, SUM(water) AS water FROM ('
          '  SELECT date(recorded_at, \'unixepoch\', \'localtime\') AS d, '
          '    calories AS cal, protein_g AS pro, 0 AS water '
          '  FROM nutrition_logs WHERE recorded_at >= ?1 AND recorded_at < ?2 '
          '  UNION ALL '
          '  SELECT date(recorded_at, \'unixepoch\', \'localtime\'), 0, 0, amount_ml '
          '  FROM water_logs WHERE recorded_at >= ?1 AND recorded_at < ?2'
          ') GROUP BY d',
          variables: [Variable.withDateTime(first), Variable.withDateTime(end)],
          readsFrom: {_db.nutritionLogs, _db.waterLogs},
        )
        .watch()
        .map((rows) {
          final byDay = {
            for (final r in rows)
              r.read<String>('d'): (
                r.read<double>('cal'),
                r.read<double>('pro'),
                r.read<int>('water'),
              ),
          };
          return [
            for (var i = 0; i < days; i++)
              () {
                final date = DateTime(first.year, first.month, first.day + i);
                final key =
                    '${date.year.toString().padLeft(4, '0')}-'
                    '${date.month.toString().padLeft(2, '0')}-'
                    '${date.day.toString().padLeft(2, '0')}';
                final v = byDay[key];
                return DayTotals(
                  date: date,
                  calories: v?.$1 ?? 0,
                  proteinG: v?.$2 ?? 0,
                  waterMl: v?.$3 ?? 0,
                );
              }(),
          ];
        });
  }

  /// Live meal entries for the calendar day containing [day], oldest first.
  Stream<List<NutritionLog>> watchMealsForDay(DateTime day) {
    return (_db.select(_db.nutritionLogs)
          ..where((m) => m.recordedAt.isBiggerOrEqualValue(day.startOfDay))
          ..where((m) => m.recordedAt.isSmallerThanValue(day.startOfNextDay))
          ..orderBy([
            (m) => OrderingTerm.asc(m.recordedAt),
            (m) => OrderingTerm.asc(m.id),
          ]))
        .watch();
  }

  Future<int> addMeal({
    required String name,
    required DateTime at,
    String description = '',
    double calories = 0,
    double proteinG = 0,
    double carbsG = 0,
    double fatG = 0,
  }) {
    return _db
        .into(_db.nutritionLogs)
        .insert(
          NutritionLogsCompanion.insert(
            recordedAt: at,
            mealName: name.trim(),
            foodDescription: Value(description.trim()),
            calories: Value(calories),
            proteinG: Value(proteinG),
            carbsG: Value(carbsG),
            fatG: Value(fatG),
          ),
        );
  }

  Future<void> deleteMeal(int id) =>
      (_db.delete(_db.nutritionLogs)..where((m) => m.id.equals(id))).go();

  /// Re-inserts a deleted meal with its original id (undo).
  Future<void> restoreMeal(NutritionLog meal) =>
      _db.into(_db.nutritionLogs).insert(meal, mode: InsertMode.insertOrIgnore);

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

final todayMealsProvider = StreamProvider<List<NutritionLog>>((ref) {
  final now = ref.watch(clockProvider)();
  return ref.watch(nutritionRepositoryProvider).watchMealsForDay(now);
});

final nutritionHistoryProvider = StreamProvider<List<DayTotals>>((ref) {
  final now = ref.watch(clockProvider)();
  return ref.watch(nutritionRepositoryProvider).watchHistory(now);
});
