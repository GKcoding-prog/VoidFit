import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../../workouts/domain/personal_records.dart';
import '../dashboard_providers.dart';

String formatRecordValue(RecordKind kind, num value) => switch (kind) {
  RecordKind.bodyweightReps => '${value.round()} reps',
  RecordKind.addedLoad => '+${formatNumber(value)} kg',
  RecordKind.duration => formatSeconds(value.round()),
};

class RecordsCard extends ConsumerWidget {
  const RecordsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return VfCard(
      child: AsyncValueView(
        value: ref.watch(recentRecordsProvider),
        data: (records) {
          if (records.isEmpty) {
            return const EmptyState(
              icon: Icons.emoji_events_outlined,
              title: 'No personal records yet',
              message:
                  'Beat a previous best on any exercise and it will be '
                  'recorded here. Your first session sets the baseline.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('RECENT PERSONAL RECORDS', style: text.labelSmall),
              const SizedBox(height: Gap.sm),
              for (final r in records)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.emoji_events,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: Gap.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.exerciseName, style: text.titleSmall),
                            Text(
                              '${r.kind.label} · ${formatRelativeDay(r.achievedAt, now)}',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatRecordValue(r.kind, r.value),
                            style: text.titleSmall,
                          ),
                          Text(
                            'prev ${formatRecordValue(r.kind, r.previousBest)}',
                            style: text.bodySmall,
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
    );
  }
}
