import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/vf_card.dart';
import '../../goals/data/goals_repository.dart';
import '../../goals/presentation/edit_target_dialog.dart';
import '../data/profile_repository.dart';

String? formatRange(int? min, int? max) {
  if (min == null && max == null) return null;
  if (min == null || max == null || min == max) return '${min ?? max}';
  return '$min–$max';
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit profile',
            onPressed: () => context.push(Routes.editProfile),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: AsyncValueView(
        value: ref.watch(profileProvider),
        data: (p) => ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.sm,
            Gap.page,
            Gap.xxl,
          ),
          children: [
            _ProfileHeader(p),
            const SectionHeader('Training'),
            _InfoCard(
              rows: [
                ('Experience', p.experienceLevel.label),
                ('Primary objective', p.primaryObjective.label),
                ('Secondary objective', p.secondaryObjective?.label ?? '—'),
                ('Priority muscle', p.priorityMuscle?.label ?? '—'),
                ('Approach', p.trainingApproach.label),
                ('Program length', '${p.programWeeks} weeks'),
              ],
            ),
            const SectionHeader('Baseline'),
            _InfoCard(
              rows: [
                (
                  'Strict pull-ups',
                  formatRange(p.baselinePullUpsMin, p.baselinePullUpsMax) ??
                      '—',
                ),
                (
                  'Strict push-ups',
                  formatRange(p.baselinePushUpsMin, p.baselinePushUpsMax) ??
                      '—',
                ),
              ],
            ),
            const SectionHeader('Targets'),
            const _TargetsCard(),
            const SectionHeader('Reminders'),
            VfCard(
              padding: const EdgeInsets.symmetric(vertical: Gap.xs),
              child: ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Reminders'),
                subtitle: const Text('Workouts, water, weigh-ins, check-ins'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(Routes.reminders),
              ),
            ),
            const SectionHeader('Privacy'),
            VfCard(
              child: Row(
                children: [
                  const Icon(Icons.lock_outline, color: AppColors.success),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Text(
                      'All data is stored only on this device. VOIDFIT has no '
                      'account, no cloud sync and no analytics.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader(this.p);
  final UserProfile p;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = p.displayName?.trim();
    return VfCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.accentMuted,
            child: Text(
              (name == null || name.isEmpty) ? 'V' : name[0].toUpperCase(),
              style: text.titleLarge!.copyWith(color: AppColors.accent),
            ),
          ),
          const SizedBox(width: Gap.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (name == null || name.isEmpty) ? 'Athlete' : name,
                  style: text.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatNumber(p.heightCm)} cm · started at '
                  '${formatNumber(p.startingWeightKg)} kg',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return VfCard(
      padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.sm),
      child: Column(
        children: [
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: text.bodyMedium!.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(value, style: text.titleSmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TargetsCard extends ConsumerWidget {
  const _TargetsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return AsyncValueView(
      value: ref.watch(activeTargetsProvider),
      data: (targets) => VfCard(
        padding: const EdgeInsets.symmetric(vertical: Gap.xs),
        child: Column(
          children: [
            for (final type in GoalType.values)
              ListTile(
                title: Text(type.label),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      targets[type] == null
                          ? 'Not set'
                          : '${formatNumber(targets[type]!)} ${type.unit}',
                      style: text.titleSmall!.copyWith(
                        color: targets[type] == null
                            ? AppColors.textTertiary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
                onTap: () =>
                    showEditTargetDialog(context, ref, type, targets[type]),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.lg,
                Gap.xs,
                Gap.lg,
                Gap.md,
              ),
              child: Text(
                'Targets are personal settings, not medical advice. Adjust them '
                'to suit your needs.',
                style: text.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
