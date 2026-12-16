import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../data/nutrition_repository.dart';
import '../log_meal_sheet.dart';

/// Today's meals. Swipe left to delete, with undo.
class MealList extends ConsumerWidget {
  const MealList({super.key, required this.meals});

  final List<NutritionLog> meals;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    NutritionLog meal,
  ) async {
    final repo = ref.read(nutritionRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repo.deleteMeal(meal.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Deleted ${meal.mealName}'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => repo.restoreMeal(meal),
            ),
          ),
        );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete meal. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (meals.isEmpty) {
      return EmptyState(
        icon: Icons.restaurant_outlined,
        title: 'No meals logged today',
        message: 'Log what you eat to fill your calorie and macro targets.',
        action: FilledButton.tonalIcon(
          onPressed: () => showLogMealSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Log meal'),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final meal in meals)
          Dismissible(
            key: ValueKey('meal-${meal.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: Gap.lg),
              color: AppColors.error.withValues(alpha: 0.2),
              child: const Icon(Icons.delete_outline, color: AppColors.error),
            ),
            onDismissed: (_) => _delete(context, ref, meal),
            child: _MealRow(meal: meal),
          ),
        const SizedBox(height: Gap.sm),
        OutlinedButton.icon(
          onPressed: () => showLogMealSheet(context),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Log meal'),
        ),
      ],
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({required this.meal});

  final NutritionLog meal;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    String g(double v) => '${formatNumber(v, maxDecimals: 0)}g';
    final macros =
        'P ${g(meal.proteinG)} · C ${g(meal.carbsG)} · F ${g(meal.fatG)}';
    final subtitle = meal.foodDescription.isEmpty
        ? macros
        : '${meal.foodDescription}\n$macros';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${meal.mealName}  ·  ${DateFormat.Hm().format(meal.recordedAt)}',
                  style: text.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: Gap.md),
          Text(
            '${formatNumber(meal.calories, maxDecimals: 0)} kcal',
            style: text.titleSmall!.copyWith(fontFeatures: AppFonts.tabular),
          ),
        ],
      ),
    );
  }
}
