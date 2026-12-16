import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/stat_value.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../../progress/presentation/log_weight_sheet.dart';
import '../dashboard_providers.dart';

class WeightCard extends ConsumerWidget {
  const WeightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final overview = ref.watch(weightOverviewProvider);
    return VfCard(
      child: AsyncValueView(
        value: overview,
        data: (w) {
          final change = w.weeklyChange;
          final caption = w.isFromProfileBaseline
              ? 'Starting weight · no weigh-ins yet'
              : 'Last weigh-in ${formatRelativeDay(w.lastLoggedAt!, now).toLowerCase()}';
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BODY WEIGHT', style: text.labelSmall),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: StatValue(
                            formatNumber(w.currentKg),
                            unit: 'kg',
                            size: StatSize.large,
                          ),
                        ),
                        if (change != null) ...[
                          const SizedBox(width: Gap.sm),
                          // Neutral colour: whether a change is "good" depends
                          // on the user's goal, so the app doesn't judge it.
                          DeltaPill(
                            label: '${formatSigned(change.change)} kg / wk',
                            color: AppColors.info,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      change == null && !w.isFromProfileBaseline
                          ? '$caption · weekly change needs 2 weeks of data'
                          : caption,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.md),
              IconButton.filledTonal(
                tooltip: 'Log weight',
                onPressed: () =>
                    showLogWeightSheet(context, initialKg: w.currentKg),
                icon: const Icon(Icons.add),
              ),
            ],
          );
        },
      ),
    );
  }
}
