import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/body_metrics_repository.dart';
import '../domain/weight_trend.dart';

final weightRangeProvider = NotifierProvider<WeightRangeNotifier, WeightRange>(
  WeightRangeNotifier.new,
);

class WeightRangeNotifier extends Notifier<WeightRange> {
  @override
  WeightRange build() => WeightRange.quarter;

  void select(WeightRange range) => state = range;
}

/// Weight trend chart: each weigh-in as a dot, the 7-day average as a line.
class WeightChartCard extends ConsumerWidget {
  const WeightChartCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final range = ref.watch(weightRangeProvider);
    final now = ref.watch(clockProvider)();
    return VfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('WEIGHT TREND', style: text.labelSmall),
          const SizedBox(height: Gap.sm),
          SegmentedButton<WeightRange>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            segments: [
              for (final r in WeightRange.values)
                ButtonSegment(value: r, label: Text(r.label)),
            ],
            selected: {range},
            onSelectionChanged: (s) =>
                ref.read(weightRangeProvider.notifier).select(s.first),
          ),
          const SizedBox(height: Gap.md),
          AsyncValueView(
            value: ref.watch(weightEntriesProvider),
            loadingHeight: 180,
            data: (entries) {
              final points = weightTrend(entries, range, now);
              if (points.length < 2) {
                return SizedBox(
                  height: 120,
                  child: Center(
                    child: Text(
                      entries.length < 2
                          ? 'Log at least two weigh-ins to see a trend.'
                          : 'Fewer than two weigh-ins in this range.',
                      style: text.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              final change = points.last.trendKg - points.first.trendKg;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    label:
                        'Weight chart, ${points.length} weigh-ins. 7-day '
                        'average from ${formatNumber(points.first.trendKg)} '
                        'to ${formatNumber(points.last.trendKg)} kg.',
                    excludeSemantics: true,
                    child: SizedBox(
                      height: 180,
                      child: CustomPaint(
                        painter: _WeightChartPainter(
                          points: points,
                          from: range.days == null
                              ? points.first.recordedAt
                              : now.subtract(Duration(days: range.days!)),
                          to: now,
                          labelStyle: text.bodySmall!.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: Gap.md),
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: Gap.lg,
                          runSpacing: Gap.xs,
                          children: [
                            _LegendItem(
                              color: AppColors.accent,
                              line: true,
                              label: '7-day average',
                              style: text.bodySmall,
                            ),
                            _LegendItem(
                              color: AppColors.textTertiary,
                              label: 'Weigh-in',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${formatSigned(change)} kg',
                        style: text.titleSmall,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.style,
    this.line = false,
  });
  final Color color;
  final String label;
  final TextStyle? style;
  final bool line;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: line ? 14 : 6,
          height: line ? 3 : 6,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: style),
      ],
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  _WeightChartPainter({
    required this.points,
    required this.from,
    required this.to,
    required this.labelStyle,
  });

  final List<WeightTrendPoint> points;
  final DateTime from;
  final DateTime to;
  final TextStyle labelStyle;

  static const _axisWidth = 36.0;
  static const _dateHeight = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    var lo = points
        .map((p) => math.min(p.weightKg, p.trendKg))
        .reduce(math.min);
    var hi = points
        .map((p) => math.max(p.weightKg, p.trendKg))
        .reduce(math.max);
    // Keep at least a 2 kg span so a flat line isn't stretched into noise.
    if (hi - lo < 2) {
      final mid = (hi + lo) / 2;
      lo = mid - 1;
      hi = mid + 1;
    }
    final pad = (hi - lo) * 0.1;
    lo -= pad;
    hi += pad;

    final plot = Rect.fromLTRB(
      _axisWidth,
      4,
      size.width - 4,
      size.height - _dateHeight,
    );
    final spanMs = math.max(1, to.difference(from).inMilliseconds);
    double x(DateTime t) =>
        plot.left +
        plot.width *
            (t.difference(from).inMilliseconds / spanMs).clamp(0.0, 1.0);
    double y(double kg) => plot.bottom - plot.height * (kg - lo) / (hi - lo);

    // Grid lines with weight labels.
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final kg = lo + (hi - lo) * i / 3;
      final gy = y(kg);
      canvas.drawLine(Offset(plot.left, gy), Offset(plot.right, gy), grid);
      _text(canvas, formatNumber(kg), Offset(0, gy), alignY: 0.5);
    }

    // Date labels at both ends.
    final fmt = DateFormat('d MMM');
    _text(canvas, fmt.format(from), Offset(plot.left, plot.bottom + 4));
    _text(
      canvas,
      fmt.format(to),
      Offset(plot.right, plot.bottom + 4),
      alignX: 1,
    );

    // Raw weigh-ins.
    final dot = Paint()..color = AppColors.textTertiary;
    for (final p in points) {
      canvas.drawCircle(Offset(x(p.recordedAt), y(p.weightKg)), 2.5, dot);
    }

    // 7-day average line.
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final o = Offset(x(points[i].recordedAt), y(points[i].trendKg));
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final last = points.last;
    canvas.drawCircle(
      Offset(x(last.recordedAt), y(last.trendKg)),
      4,
      Paint()..color = AppColors.accent,
    );
  }

  void _text(
    Canvas canvas,
    String value,
    Offset at, {
    double alignX = 0,
    double alignY = 0,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: value, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(at.dx - tp.width * alignX, at.dy - tp.height * alignY),
    );
    tp.dispose();
  }

  @override
  bool shouldRepaint(_WeightChartPainter old) =>
      old.points != points || old.from != from || old.to != to;
}
