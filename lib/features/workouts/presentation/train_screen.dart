import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/plan_repository.dart';
import '../domain/session_models.dart';
import 'plans/plan_editor_screen.dart';
import 'start_workout.dart';

/// Train tab root: start a workout, manage plans, and reach the library,
/// history and records.
class TrainScreen extends ConsumerWidget {
  const TrainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Train')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xxl),
        children: [
          FilledButton.icon(
            onPressed: () => startWorkoutFlow(context, ref),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start Workout'),
          ),
          const SizedBox(height: Gap.md),
          VfCard(
            onTap: () => context.push(Routes.planner),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_outlined),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Plan your week',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Chest on Monday, legs on Thursday… with suggestions.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textTertiary),
              ],
            ),
          ),
          SectionHeader(
            'Workout plans',
            action: TextButton.icon(
              onPressed: () => createPlanFlow(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New plan'),
            ),
          ),
          AsyncValueView(
            value: ref.watch(plansProvider),
            data: (plans) => plans.isEmpty
                ? EmptyState(
                    icon: Icons.calendar_view_week_outlined,
                    title: 'No plans yet',
                    message:
                        'Build a plan: add training days, pick the weekdays '
                        'you train, and set target sets and reps.',
                    action: OutlinedButton(
                      onPressed: () => createPlanFlow(context, ref),
                      child: const Text('Create plan'),
                    ),
                  )
                : Column(
                    children: [
                      for (final (i, p) in plans.indexed) ...[
                        if (i > 0) const SizedBox(height: Gap.sm),
                        _PlanTile(summary: p),
                      ],
                    ],
                  ),
          ),
          const SectionHeader('More'),
          VfCard(
            padding: const EdgeInsets.symmetric(vertical: Gap.xs),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.list_alt_outlined),
                  title: const Text('Exercise library'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Routes.exercises),
                ),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Workout history'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Routes.history),
                ),
                ListTile(
                  leading: const Icon(Icons.insights_outlined),
                  title: const Text('Analytics'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Routes.analytics),
                ),
                ListTile(
                  leading: const Icon(Icons.emoji_events_outlined),
                  title: const Text('Personal records'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Routes.records),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.summary});

  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final plan = summary.plan;
    return VfCard(
      onTap: () => context.push(Routes.plan(plan.id)),
      padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        plan.name,
                        style: text.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (plan.isActive) ...[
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
                          'ACTIVE',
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
                  '${summary.dayCount} days · '
                  '${summary.scheduledDayCount} scheduled',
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
}
