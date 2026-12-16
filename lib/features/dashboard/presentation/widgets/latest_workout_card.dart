import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/stat_value.dart';
import '../../../../core/widgets/vf_card.dart';
import '../dashboard_providers.dart';

class LatestWorkoutCard extends ConsumerWidget {
  const LatestWorkoutCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return VfCard(
      child: AsyncValueView(
        value: ref.watch(latestSessionProvider),
        data: (s) {
          if (s == null) {
            return const EmptyState(
              icon: Icons.history,
              title: 'No workouts yet',
              message:
                  'Your most recent session will appear here once you '
                  'finish your first workout.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LAST WORKOUT · ${formatRelativeDay(s.completedAt, now).toUpperCase()}',
                style: text.labelSmall,
              ),
              const SizedBox(height: 4),
              Text(s.name, style: text.titleMedium),
              const SizedBox(height: Gap.md),
              Row(
                children: [
                  _Metric(label: 'Duration', value: formatDuration(s.duration)),
                  _Metric(label: 'Exercises', value: '${s.exerciseCount}'),
                  _Metric(label: 'Sets', value: '${s.completedSets}'),
                  _Metric(label: 'Reps', value: '${s.totalReps}'),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatValue(value, size: StatSize.small),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
