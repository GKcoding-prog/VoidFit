import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/progress_indicators.dart';

/// Labelled progress bar for a daily intake value against an optional target.
class MacroMeter extends StatelessWidget {
  const MacroMeter({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    this.target,
    this.color = AppColors.accent,
  });

  final String label;
  final double value;
  final String unit;
  final double? target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final t = target;
    final reached = t != null && t > 0 && value >= t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: text.titleSmall)),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatNumber(value, maxDecimals: 0),
                    style: text.titleSmall!.copyWith(
                      fontFeatures: AppFonts.tabular,
                    ),
                  ),
                  TextSpan(
                    text: t == null
                        ? ' $unit'
                        : ' / ${formatNumber(t, maxDecimals: 0)} $unit',
                    style: text.bodySmall!.copyWith(
                      fontFeatures: AppFonts.tabular,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (t != null && t > 0)
          VfProgressBar(
            value: value / t,
            color: reached ? AppColors.success : color,
          )
        else
          Text('No target set', style: text.bodySmall),
      ],
    );
  }
}
