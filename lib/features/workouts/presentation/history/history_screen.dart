import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../data/workout_stats_repository.dart';
import '../../domain/session_models.dart';

final sessionHistoryProvider = StreamProvider<List<SessionSummary>>(
  (ref) => ref.watch(workoutStatsRepositoryProvider).watchSessionSummaries(),
);

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workout history')),
      body: AsyncValueView(
        value: ref.watch(sessionHistoryProvider),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(Gap.page),
              child: EmptyState(
                icon: Icons.history,
                title: 'No finished workouts',
                message: 'Completed sessions are listed here.',
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.xxl,
            ),
            itemCount: sessions.length,
            separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
            itemBuilder: (context, i) => SessionSummaryTile(sessions[i]),
          );
        },
      ),
    );
  }
}

class SessionSummaryTile extends ConsumerWidget {
  const SessionSummaryTile(this.s, {super.key});
  final SessionSummary s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return VfCard(
      onTap: () => context.push(Routes.session(s.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  [
                    formatRelativeDay(s.completedAt, now),
                    formatDuration(s.duration),
                    '${s.completedSets} sets',
                    if (s.totalReps > 0) '${s.totalReps} reps',
                  ].join(' · '),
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
