import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/progress_indicators.dart';
import '../../../core/widgets/vf_card.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../goals/data/goals_repository.dart';
import '../../goals/presentation/edit_target_dialog.dart';
import '../../profile/data/profile_repository.dart';
import '../domain/weight_goal.dart';

/// Target weight with progress towards it; prompts to set one if absent.
class GoalWeightCard extends ConsumerWidget {
  const GoalWeightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final target = ref
        .watch(activeTargetsProvider)
        .value?[GoalType.targetBodyWeight];
    final current = ref.watch(weightOverviewProvider).value?.currentKg;
    final start = ref.watch(profileProvider).value?.startingWeightKg;

    if (target == null) {
      return VfCard(
        onTap: () =>
            showEditTargetDialog(context, ref, GoalType.targetBodyWeight, null),
        child: Row(
          children: [
            const Icon(Icons.flag_outlined),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Set a target weight', style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Track how far you are from your goal.',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      );
    }
    if (current == null || start == null) return const SizedBox.shrink();

    final p = WeightGoalProgress(
      startKg: start,
      currentKg: current,
      targetKg: target,
    );
    final summary = p.isMaintenance
        ? 'Maintaining around ${formatNumber(target)} kg'
        : p.reached
        ? 'Target reached'
        : '${formatNumber(p.remainingKg.abs())} kg to '
              '${p.isGain ? 'gain' : 'lose'}';
    return VfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('TARGET WEIGHT', style: text.labelSmall)),
              IconButton(
                tooltip: 'Edit target weight',
                visualDensity: VisualDensity.compact,
                onPressed: () => showEditTargetDialog(
                  context,
                  ref,
                  GoalType.targetBodyWeight,
                  target,
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
            ],
          ),
          Text('${formatNumber(target)} kg', style: text.headlineSmall),
          const SizedBox(height: 2),
          Text(summary, style: text.bodySmall),
          const SizedBox(height: Gap.md),
          VfProgressBar(
            value: p.fraction,
            color: p.reached ? AppColors.success : AppColors.accent,
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${formatNumber(start)} kg', style: text.labelSmall),
              Text('${formatNumber(target)} kg', style: text.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}
