import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/challenge_repository.dart';
import '../domain/challenge_progress.dart';
import 'checkin_sheet.dart';

/// Weekly check-ins for the active transformation challenge.
class JournalSection extends ConsumerWidget {
  const JournalSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenge = ref.watch(activeChallengeProvider).value;
    if (challenge == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final progress = challengeProgress(
      start: challenge.startDate,
      weeks: challenge.durationWeeks,
      now: now,
    );
    final checkIns =
        ref.watch(checkInsProvider(challenge.id)).value ?? const [];
    final week = progress.currentWeek;
    final thisWeek = checkIns.where((c) => c.weekNumber == week).firstOrNull;
    final past = checkIns.where((c) => c.weekNumber != week).toList();
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Transformation journal'),
        if (week == 0)
          VfCard(
            child: Text(
              'Check-ins open when the challenge starts on '
              '${formatShortDate(challenge.startDate)}.',
              style: text.bodyMedium,
            ),
          )
        else
          VfCard(
            onTap: () => showCheckInSheet(
              context,
              challenge: challenge,
              week: week,
              existing: thisWeek,
            ),
            child: Row(
              children: [
                const Icon(Icons.edit_note),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        thisWeek == null
                            ? 'Check in for week $week'
                            : 'Week $week check-in',
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        thisWeek == null
                            ? 'Take a minute to reflect on this week.'
                            : _preview(thisWeek),
                        style: text.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  thisWeek == null ? Icons.add : Icons.edit_outlined,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
          ),
        if (past.isNotEmpty) ...[
          const SizedBox(height: Gap.sm),
          for (final c in past) ...[
            VfCard(
              onTap: () => showCheckInSheet(
                context,
                challenge: challenge,
                week: c.weekNumber,
                existing: c,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Week ${c.weekNumber}', style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    _preview(c),
                    style: text.bodySmall,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.sm),
          ],
        ],
      ],
    );
  }

  static String _preview(ChallengeCheckIn c) {
    final feeling = c.feeling == null ? null : feelingLabels[c.feeling! - 1];
    final notes = c.notes.isEmpty ? null : c.notes;
    return [?feeling, ?notes].join(' · ').ifEmpty('No notes');
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
