import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/workout_stats_repository.dart';
import '../domain/personal_records.dart';
import 'records_format.dart';

final setPerformancesProvider = StreamProvider<List<SetPerformance>>(
  (ref) =>
      ref.watch(workoutStatsRepositoryProvider).watchCompletedSetPerformances(),
);

class RecordsScreen extends ConsumerWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: const Text('Personal records')),
      body: AsyncValueView(
        value: ref.watch(setPerformancesProvider),
        data: (sets) {
          final bests = allTimeBests(sets);
          final timeline = detectPersonalRecords(sets);
          if (bests.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(Gap.page),
              child: EmptyState(
                icon: Icons.emoji_events_outlined,
                title: 'No records yet',
                message:
                    'Finish a workout to set your baselines. Beating '
                    'them later creates personal records.',
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xxl),
            children: [
              const SectionHeader('All-time bests'),
              VfCard(
                padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                child: Column(
                  children: [
                    for (final b in bests)
                      ListTile(
                        onTap: () =>
                            context.push(Routes.exercise(b.exerciseId)),
                        title: Text(b.exerciseName),
                        subtitle: Text(
                          '${b.kind.label} · ${formatShortDate(b.achievedAt)}',
                        ),
                        trailing: Text(
                          formatRecordValue(b.kind, b.value),
                          style: text.titleSmall,
                        ),
                      ),
                  ],
                ),
              ),
              SectionHeader('Record timeline · ${timeline.length}'),
              if (timeline.isEmpty)
                Text(
                  'No records broken yet — your first session for each '
                  'exercise is the baseline to beat.',
                  style: text.bodySmall,
                )
              else
                for (final r in timeline)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Gap.sm),
                    child: VfCard(
                      onTap: () => context.push(Routes.session(r.sessionId)),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.emoji_events,
                            color: AppColors.warning,
                            size: 20,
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
                                'was ${formatRecordValue(r.kind, r.previousBest)}',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
