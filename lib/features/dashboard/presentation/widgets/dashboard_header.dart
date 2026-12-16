import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../profile/data/profile_repository.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final name = ref.watch(profileProvider).value?.displayName;
    final greeting = switch (now.hour) {
      < 5 => 'Late session',
      < 12 => 'Good morning',
      < 18 => 'Good afternoon',
      _ => 'Good evening',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'VOIDFIT',
              style: text.titleMedium!.copyWith(
                letterSpacing: 3,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Text(
                formatLongDate(now).toUpperCase(),
                style: text.overline,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          name == null || name.trim().isEmpty
              ? greeting
              : '$greeting, ${name.trim()}',
          style: text.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'BUILD. TRACK. EVOLVE.',
          style: text.overline.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }
}
