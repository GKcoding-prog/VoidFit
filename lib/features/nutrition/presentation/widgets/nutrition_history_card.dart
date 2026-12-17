import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../../goals/data/goals_repository.dart';
import '../../data/nutrition_repository.dart';

/// Last seven days of calories (bars) against the daily calorie target.
class NutritionHistoryCard extends ConsumerWidget {
  const NutritionHistoryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final target = ref
        .watch(activeTargetsProvider)
        .value?[GoalType.dailyCalories];
    return VfCard(
      child: AsyncValueView(
        value: ref.watch(nutritionHistoryProvider),
        data: (days) {
          final logged = days.where((d) => d.calories > 0).toList();
          final avg = logged.isEmpty
              ? null
              : logged.fold<double>(0, (a, d) => a + d.calories) /
                    logged.length;
          final maxValue = [
            for (final d in days) d.calories,
            ?target,
          ].fold<double>(0, (a, b) => b > a ? b : a);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                avg == null
                    ? 'No meals logged in the last 7 days'
                    : 'Average ${formatNumber(avg, maxDecimals: 0)} kcal on '
                          '${logged.length} logged '
                          '${logged.length == 1 ? 'day' : 'days'}',
                style: text.bodyMedium,
              ),
              const SizedBox(height: Gap.lg),
              SizedBox(
                height: 110,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, d) in days.indexed)
                      Expanded(
                        child: Semantics(
                          label:
                              '${DateFormat('EEEE').format(d.date)}: '
                              '${formatNumber(d.calories, maxDecimals: 0)} '
                              'kilocalories',
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  height: maxValue == 0
                                      ? 2
                                      : (d.calories / maxValue * 80)
                                            .clamp(2, 80)
                                            .toDouble(),
                                  decoration: BoxDecoration(
                                    color: i == days.length - 1
                                        ? AppColors.accent
                                        : AppColors.accentMuted,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('E').format(d.date),
                                  style: text.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (target != null) ...[
                const SizedBox(height: Gap.sm),
                Text(
                  'Target ${formatNumber(target, maxDecimals: 0)} kcal',
                  style: text.bodySmall,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
