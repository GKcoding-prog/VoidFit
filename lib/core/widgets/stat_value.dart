import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// A number with a small unit suffix, using tabular figures.
class StatValue extends StatelessWidget {
  const StatValue(
    this.value, {
    super.key,
    this.unit,
    this.size = StatSize.medium,
  });

  final String value;
  final String? unit;
  final StatSize size;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = switch (size) {
      StatSize.large => text.statLarge,
      StatSize.medium => text.statMedium,
      StatSize.small => text.statSmall,
    };
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: value, style: style),
          if (unit != null)
            TextSpan(
              text: ' $unit',
              style: text.labelMedium!.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

enum StatSize { large, medium, small }

/// Small coloured pill showing a signed change, e.g. "+0.4 kg".
class DeltaPill extends StatelessWidget {
  const DeltaPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium!
            .copyWith(color: color, fontFeatures: AppFonts.tabular),
      ),
    );
  }
}
