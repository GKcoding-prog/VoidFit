import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../data/plan_repository.dart';
import '../../domain/session_models.dart';

/// Monday–Sunday overview of what the active plan does each day.
class WeeklyPlannerScreen extends ConsumerWidget {
  const WeeklyPlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final today = ref.watch(clockProvider)().weekday;
    return Scaffold(
      appBar: AppBar(title: const Text('Plan your week')),
      body: AsyncValueView(
        value: ref.watch(activePlanProvider),
        data: (plan) {
          PlanDayDetail? dayFor(int weekday) =>
              plan?.days.where((d) => d.day.weekday == weekday).firstOrNull;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.xxl,
            ),
            children: [
              Text(
                'Pick a focus for each day — chest, back, legs… — and get '
                'exercise suggestions you can tweak. It is saved and reused '
                'every week.',
                style: text.bodySmall,
              ),
              const SizedBox(height: Gap.lg),
              for (var weekday = 1; weekday <= 7; weekday++) ...[
                _DayTile(
                  weekday: weekday,
                  isToday: weekday == today,
                  day: dayFor(weekday),
                ),
                const SizedBox(height: Gap.sm),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.weekday,
    required this.isToday,
    required this.day,
  });

  final int weekday;
  final bool isToday;
  final PlanDayDetail? day;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final planned = day != null;
    return VfCard(
      onTap: () => context.push(Routes.plannerDay(weekday)),
      padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(weekdayName(weekday), style: text.titleMedium),
                    if (isToday) ...[
                      const SizedBox(width: Gap.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Gap.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentMuted,
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                        child: Text(
                          'TODAY',
                          style: text.labelSmall!.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  planned
                      ? '${day!.day.name} · '
                            '${pluralExercises(day!.exercises.length)}'
                      : 'Rest day',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          Icon(
            planned ? Icons.edit_outlined : Icons.add,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}
