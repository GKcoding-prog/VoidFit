import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/vf_card.dart';
import '../../goals/data/goals_repository.dart';
import '../data/nutrition_repository.dart';
import 'log_meal_sheet.dart';
import 'widgets/macro_meter.dart';
import 'widgets/meal_list.dart';
import 'widgets/nutrition_history_card.dart';
import 'widgets/water_quick_add.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targets = ref.watch(activeTargetsProvider).value ?? const {};
    return Scaffold(
      appBar: AppBar(title: const Text('Nutrition')),

      body: AsyncValueView(
        value: ref.watch(todayNutritionProvider),
        data: (day) => ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.sm,
            Gap.page,
            Gap.xxl,
          ),
          children: [
            VfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MacroMeter(
                    label: 'Calories',
                    value: day.calories,
                    unit: 'kcal',
                    target: targets[GoalType.dailyCalories],
                  ),
                  const SizedBox(height: Gap.lg),
                  MacroMeter(
                    label: 'Protein',
                    value: day.proteinG,
                    unit: 'g',
                    target: targets[GoalType.dailyProtein],
                  ),
                  const SizedBox(height: Gap.lg),
                  MacroMeter(
                    label: 'Carbohydrates',
                    value: day.carbsG,
                    unit: 'g',
                    target: targets[GoalType.dailyCarbs],
                    color: AppColors.warning,
                  ),
                  const SizedBox(height: Gap.lg),
                  MacroMeter(
                    label: 'Fat',
                    value: day.fatG,
                    unit: 'g',
                    target: targets[GoalType.dailyFat],
                    color: AppColors.warning,
                  ),
                ],
              ),
            ),
            const SectionHeader('Water'),
            VfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MacroMeter(
                    label: 'Today',
                    value: day.waterMl.toDouble(),
                    unit: 'ml',
                    target: targets[GoalType.dailyWater],
                    color: AppColors.info,
                  ),
                  const SizedBox(height: Gap.md),
                  const WaterQuickAdd(),
                ],
              ),
            ),
            const SectionHeader('Last 7 days'),
            const NutritionHistoryCard(),
            SectionHeader(
              'Meals',
              action: TextButton.icon(
                onPressed: () => showLogMealSheet(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ),
            VfCard(
              child: AsyncValueView(
                value: ref.watch(todayMealsProvider),
                data: (meals) => MealList(meals: meals),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
