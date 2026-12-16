import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/progress_indicators.dart';
import '../../../../core/widgets/stat_value.dart';
import '../../../../core/widgets/vf_card.dart';
import '../dashboard_providers.dart';

/// Hero card: weekly completion, streak and the primary Start Workout action.
class TrainingWeekCard extends ConsumerWidget {
  const TrainingWeekCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return VfCard(
      padding: const EdgeInsets.all(Gap.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AsyncValueView(
            value: ref.watch(trainingOverviewProvider),
            data: (o) {
              final target = o.weeklyTarget;
              final ratio = target == null || target == 0
                  ? 0.0
                  : o.sessionsThisWeek / target;
              return Row(
                children: [
                  VfProgressRing(
                    value: ratio,
                    color: ratio >= 1 ? AppColors.success : AppColors.accent,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatValue(
                          '${o.sessionsThisWeek}',
                          size: StatSize.medium,
                        ),
                        if (target != null)
                          Text('of $target', style: text.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: Gap.xl),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('THIS WEEK', style: text.labelSmall),
                        const SizedBox(height: 4),
                        Text(
                          target == null
                              ? '${o.sessionsThisWeek} workouts'
                              : o.sessionsThisWeek >= target
                              ? 'Weekly target hit'
                              : '${target - o.sessionsThisWeek} to go',
                          style: text.titleLarge,
                        ),
                        const SizedBox(height: Gap.md),
                        Row(
                          children: [
                            Icon(
                              Icons.local_fire_department,
                              size: 18,
                              color: o.streakDays > 0
                                  ? AppColors.warning
                                  : AppColors.textTertiary,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                o.streakDays == 1
                                    ? '1-day streak'
                                    : '${o.streakDays}-day streak',
                                style: text.bodyMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: Gap.xl),
          FilledButton.icon(
            onPressed: () => context.go(Routes.train),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start Workout'),
          ),
        ],
      ),
    );
  }
}
