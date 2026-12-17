import 'package:flutter_test/flutter_test.dart';
import 'package:voidfit/core/database/app_database.dart';
import 'package:voidfit/features/nutrition/data/nutrition_repository.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late NutritionRepository repo;
  final today = DateTime(2026, 12, 16, 12);

  setUp(() {
    db = testDatabase();
    repo = NutritionRepository(db);
  });
  tearDown(() => db.close());

  test('history is zero-filled, oldest first, and sums per day', () async {
    await repo.addMeal(
      name: 'Lunch',
      at: DateTime(2026, 12, 16, 13),
      calories: 600,
      proteinG: 40,
    );
    await repo.addMeal(
      name: 'Dinner',
      at: DateTime(2026, 12, 16, 22, 30),
      calories: 700,
      proteinG: 50,
    );
    await repo.addMeal(
      name: 'Old',
      at: DateTime(2026, 12, 14, 8),
      calories: 300,
    );
    await repo.addWater(500, DateTime(2026, 12, 15, 9));
    await repo.addMeal(
      name: 'Too old',
      at: DateTime(2026, 12, 1),
      calories: 999,
    );

    final days = await repo.watchHistory(today).first;
    expect(days, hasLength(7));
    expect(days.first.date, DateTime(2026, 12, 10));
    expect(days.last.date, DateTime(2026, 12, 16));
    expect(days.last.calories, 1300);
    expect(days.last.proteinG, 90);
    expect(days[5].waterMl, 500); // 15 Dec
    expect(days[4].calories, 300); // 14 Dec
    expect(days.fold<double>(0, (a, d) => a + d.calories), 1600);
  });
}
