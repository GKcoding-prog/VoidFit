import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../../goals/data/goals_repository.dart';
import '../../../nutrition/data/nutrition_repository.dart';
import '../../../nutrition/presentation/log_meal_sheet.dart';
import '../../../nutrition/presentation/widgets/macro_meter.dart';
import '../../../nutrition/presentation/widgets/water_quick_add.dart';

class NutritionTodayCard extends ConsumerWidget {
  const NutritionTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targets = ref.watch(activeTargetsProvider).value ?? const {};
    return VfCard(
      child: AsyncValueView(
        value: ref.watch(todayNutritionProvider),
        data: (day) => Column(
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
              label: 'Water',
              value: day.waterMl.toDouble(),
              unit: 'ml',
              target: targets[GoalType.dailyWater],
              color: AppColors.info,
            ),
            const SizedBox(height: Gap.md),
            const WaterQuickAdd(),
            const SizedBox(height: Gap.sm),
            FilledButton.tonalIcon(
              onPressed: () => showLogMealSheet(context),
              icon: const Icon(Icons.restaurant_outlined, size: 18),
              label: const Text('Log meal'),
            ),
          ],
        ),
      ),
    );
  }
}
