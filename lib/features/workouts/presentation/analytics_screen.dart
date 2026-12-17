import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/vf_card.dart';
import '../domain/weekly_analytics.dart';
import 'records_screen.dart' show setPerformancesProvider;

enum _Metric {
  sessions('Sessions'),
  sets('Sets'),
  reps('Reps'),
  load('Added load');

  const _Metric(this.label);
  final String label;

  num value(WeekBucket b) => switch (this) {
    sessions => b.sessions,
    sets => b.sets,
    reps => b.reps,
    load => b.loadKgReps,
  };

  String format(num v) =>
      this == load ? '${formatNumber(v, maxDecimals: 0)} kg·reps' : '$v';
}

/// Weekly training trends over the last eight weeks.
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  _Metric _metric = _Metric.sessions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: AsyncValueView(
        value: ref.watch(setPerformancesProvider),
        data: (sets) {
          if (sets.isEmpty) {
            return const EmptyState(
              icon: Icons.insights_outlined,
              title: 'Nothing to analyse yet',
              message: 'Finish a workout and your weekly trends show up here.',
            );
          }
          final weeks = weeklyBuckets(sets, now);
          final current = weeks.last;
          final previous = weeks[weeks.length - 2];
          final change = percentChange(
            _metric.value(current),
            _metric.value(previous),
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.xxl,
            ),
            children: [
              Wrap(
                spacing: Gap.sm,
                children: [
                  for (final m in _Metric.values)
                    ChoiceChip(
                      label: Text(m.label),
                      selected: m == _metric,
                      onSelected: (_) => setState(() => _metric = m),
                    ),
                ],
              ),
              const SizedBox(height: Gap.md),
              VfCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('THIS WEEK', style: text.overline),
                    const SizedBox(height: 4),
                    Text(
                      _metric.format(_metric.value(current)),
                      style: text.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      change == null
                          ? 'No training last week to compare with'
                          : '${formatSigned(change, maxDecimals: 0)}% vs last '
                                'week',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: Gap.lg),
                    _WeekBars(weeks: weeks, metric: _metric),
                  ],
                ),
              ),
              const SectionHeader('Week by week'),
              VfCard(
                padding: const EdgeInsets.symmetric(vertical: Gap.sm),
                child: Column(
                  children: [
                    for (final (i, w) in weeks.reversed.indexed) ...[
                      if (i > 0)
                        const Divider(indent: Gap.lg, endIndent: Gap.lg),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Gap.lg,
                          vertical: Gap.md,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Week of ${formatShortDate(w.weekStart)}',
                                style: text.bodyMedium,
                              ),
                            ),
                            Text(
                              '${w.sessions} sessions · ${w.sets} sets · '
                              '${w.reps} reps',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.weeks, required this.metric});

  final List<WeekBucket> weeks;
  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final values = [for (final w in weeks) metric.value(w)];
    final max = values.fold<num>(0, (a, b) => b > a ? b : a);
    return Semantics(
      label:
          '${metric.label} per week: '
          '${[for (final v in values) metric.format(v)].join(', ')}',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, w) in weeks.indexed)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          values[i] == 0 ? '' : formatNumber(values[i]),
                          style: text.labelSmall,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                        ),
                        const SizedBox(height: 2),
                        Container(
                          height: max == 0
                              ? 2
                              : (values[i] / max * 90).clamp(2, 90).toDouble(),
                          decoration: BoxDecoration(
                            color: i == weeks.length - 1
                                ? AppColors.accent
                                : AppColors.accentMuted,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('d/M').format(w.weekStart),
                          style: text.labelSmall,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
