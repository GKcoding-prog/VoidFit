import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/progress_indicators.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../../profile/data/profile_repository.dart';
import '../../../transformation/data/challenge_repository.dart';
import '../../../transformation/domain/challenge_progress.dart';
import '../dashboard_providers.dart';

class TransformationCard extends ConsumerWidget {
  const TransformationCard({super.key});

  Future<void> _start(BuildContext context, WidgetRef ref, int weeks) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Start $weeks-week transformation?'),
        content: const Text(
          'The challenge starts today. Week 0 is your baseline; take '
          'checkpoint photos and measurements as you go.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Start'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(challengeRepositoryProvider)
        .startChallenge(
          name: '$weeks-week transformation',
          weeks: weeks,
          startDate: ref.read(clockProvider)(),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeks = ref.watch(profileProvider).value?.programWeeks ?? 7;
    final challenge = ref.watch(activeChallengeProvider).value;
    return VfCard(
      child: AsyncValueView(
        value: ref.watch(challengeProgressProvider),
        data: (progress) {
          if (progress == null || challenge == null) {
            return EmptyState(
              icon: Icons.flag_outlined,
              title: 'No active challenge',
              message:
                  'Commit to a $weeks-week transformation and track it '
                  'week by week.',
              action: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => _start(context, ref, weeks),
                child: Text('Start $weeks-week challenge'),
              ),
            );
          }
          return _ChallengeProgressView(
            name: challenge.name,
            progress: progress,
          );
        },
      ),
    );
  }
}

class _ChallengeProgressView extends StatelessWidget {
  const _ChallengeProgressView({required this.name, required this.progress});

  final String name;
  final ChallengeProgress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = progress;
    final status = p.isFinished
        ? 'Completed'
        : 'Week ${p.currentWeek} of ${p.totalWeeks}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: text.titleMedium)),
            Text(
              status,
              style: text.labelMedium!.copyWith(
                color: p.isFinished
                    ? AppColors.success
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.md),
        Row(
          children: [
            for (var w = 1; w <= p.totalWeeks; w++) ...[
              Expanded(
                child: VfProgressBar(
                  height: 6,
                  value: ((p.daysElapsed - (w - 1) * 7) / 7).clamp(0.0, 1.0),
                  color: p.isFinished ? AppColors.success : AppColors.accent,
                ),
              ),
              if (w < p.totalWeeks) const SizedBox(width: 4),
            ],
          ],
        ),
        const SizedBox(height: Gap.sm),
        Text(
          '${p.daysElapsed} of ${p.totalDays} days · ${(p.fraction * 100).round()}%',
          style: text.bodySmall,
        ),
      ],
    );
  }
}
