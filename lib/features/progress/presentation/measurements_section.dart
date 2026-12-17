import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_value.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/body_metrics_repository.dart';
import '../domain/body_measurements.dart';
import 'log_measurements_sheet.dart';

/// Latest tape measurements with the change since the previous reading.
class MeasurementsSection extends ConsumerWidget {
  const MeasurementsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          'Measurements',
          action: TextButton.icon(
            onPressed: () => showLogMeasurementsSheet(context),
            icon: const Icon(Icons.straighten, size: 18),
            label: const Text('Log'),
          ),
        ),
        AsyncValueView(
          value: ref.watch(measurementsProvider),
          data: (entries) {
            final sites = [
              for (final s in MeasurementSite.values)
                if (latestValue(entries, s) != null) s,
            ];
            if (sites.isEmpty) {
              return const VfCard(
                child: EmptyState(
                  icon: Icons.straighten,
                  title: 'No measurements yet',
                  message:
                      'Log chest, waist, arms and more to see changes the '
                      'scale cannot show.',
                ),
              );
            }
            return VfCard(
              padding: const EdgeInsets.symmetric(vertical: Gap.sm),
              child: Column(
                children: [
                  for (var i = 0; i < sites.length; i++) ...[
                    if (i > 0) const Divider(indent: Gap.lg, endIndent: Gap.lg),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Gap.lg,
                        vertical: Gap.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(sites[i].label, style: text.bodyMedium),
                          ),
                          if (latestChange(entries, sites[i])
                              case final change?)
                            Padding(
                              padding: const EdgeInsets.only(right: Gap.md),
                              child: Text(
                                formatSigned(change),
                                style: text.bodySmall,
                              ),
                            ),
                          StatValue(
                            formatNumber(latestValue(entries, sites[i])!),
                            unit: 'cm',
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
    );
  }
}
