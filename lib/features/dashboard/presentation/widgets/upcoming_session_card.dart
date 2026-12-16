import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/vf_card.dart';
import '../dashboard_providers.dart';

class UpcomingSessionCard extends ConsumerWidget {
  const UpcomingSessionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return VfCard(
      child: AsyncValueView(
        value: ref.watch(upcomingSessionProvider),
        data: (upcoming) {
          if (upcoming == null) {
            return const EmptyState(
              icon: Icons.event_outlined,
              title: 'No session scheduled',
              message:
                  'Schedule training days in an active workout plan to see '
                  'your next session here.',
            );
          }
          return Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.accentMuted,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  weekdayName(upcoming.date.weekday)
                      .substring(0, 3)
                      .toUpperCase(),
                  style: text.labelMedium!.copyWith(color: AppColors.accent),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'UP NEXT · ${formatRelativeDay(upcoming.date, now).toUpperCase()}',
                      style: text.labelSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(upcoming.day.name, style: text.titleMedium),
                    Text(
                      '${upcoming.day.exerciseCount} exercises',
                      style: text.bodySmall,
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
