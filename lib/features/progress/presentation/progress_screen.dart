import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_value.dart';
import '../../../core/widgets/vf_card.dart';
import '../../dashboard/presentation/widgets/weight_card.dart';
import '../../transformation/presentation/journal_section.dart';
import '../data/body_metrics_repository.dart';
import 'goal_weight_card.dart';
import 'measurements_section.dart';
import 'photos/photo_gallery_section.dart';
import 'weight_chart_card.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xxl),
        children: [
          const WeightCard(),
          const SizedBox(height: Gap.md),
          const WeightChartCard(),
          const SizedBox(height: Gap.md),
          const GoalWeightCard(),
          const JournalSection(),
          const MeasurementsSection(),
          const PhotoGallerySection(),
          const SectionHeader('Weigh-in history'),
          AsyncValueView(
            value: ref.watch(weightEntriesProvider),
            data: (entries) {
              if (entries.isEmpty) {
                return const VfCard(
                  child: EmptyState(
                    icon: Icons.monitor_weight_outlined,
                    title: 'No weigh-ins yet',
                    message:
                        'Log your weight with the + button to start '
                        'building your history and trend chart.',
                  ),
                );
              }
              final recent = entries.reversed.take(30).toList();
              return VfCard(
                padding: const EdgeInsets.symmetric(vertical: Gap.sm),
                child: Column(
                  children: [
                    for (var i = 0; i < recent.length; i++) ...[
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
                                formatRelativeDay(recent[i].recordedAt, now),
                                style: text.bodyMedium,
                              ),
                            ),
                            if (i + 1 < recent.length)
                              Padding(
                                padding: const EdgeInsets.only(right: Gap.md),
                                child: Text(
                                  formatSigned(
                                    recent[i].weightKg - recent[i + 1].weightKg,
                                  ),
                                  style: text.bodySmall,
                                ),
                              ),
                            StatValue(
                              formatNumber(recent[i].weightKg),
                              unit: 'kg',
                              size: StatSize.small,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
