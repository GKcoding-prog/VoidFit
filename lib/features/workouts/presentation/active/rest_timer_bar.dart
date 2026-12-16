import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/widgets/progress_indicators.dart';
import '../../../../core/widgets/ticking_builder.dart';
import 'rest_timer.dart';

/// Bottom bar showing the running rest timer. Vibrates when rest is over.
class RestTimerBar extends ConsumerStatefulWidget {
  const RestTimerBar({super.key});

  @override
  ConsumerState<RestTimerBar> createState() => _RestTimerBarState();
}

class _RestTimerBarState extends ConsumerState<RestTimerBar> {
  bool _notified = false;

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(restTimerProvider);
    ref.listen(restTimerProvider, (_, _) => _notified = false);
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: timer == null
          ? const SizedBox(width: double.infinity)
          : TickingBuilder(
              interval: const Duration(milliseconds: 250),
              builder: (context) {
                final now = ref.read(clockProvider)();
                final remaining = timer.remainingSeconds(now);
                final done = remaining == 0;
                if (done && !_notified) {
                  _notified = true;
                  HapticFeedback.heavyImpact();
                }
                return _Bar(timer: timer, remaining: remaining);
              },
            ),
    );
  }
}

class _Bar extends ConsumerWidget {
  const _Bar({required this.timer, required this.remaining});

  final RestTimerState timer;
  final int remaining;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final controller = ref.read(restTimerProvider.notifier);
    final done = remaining == 0;
    final m = remaining ~/ 60;
    final s = (remaining % 60).toString().padLeft(2, '0');
    return Material(
      color: AppColors.surfaceElevated,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VfProgressBar(
              height: 3,
              value: done ? 1 : 1 - remaining / timer.totalSeconds,
              color: done ? AppColors.success : AppColors.accent,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.lg,
                Gap.sm,
                Gap.sm,
                Gap.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            done ? 'REST OVER' : 'REST',
                            style: text.labelSmall,
                          ),
                          Text(
                            done ? 'Next set' : '$m:$s',
                            style: text.headlineSmall!.copyWith(
                              fontFeatures: AppFonts.tabular,
                              color: done ? AppColors.success : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!done) ...[
                    TextButton(
                      onPressed: () => controller.adjust(-15),
                      child: const Text('−15'),
                    ),
                    TextButton(
                      onPressed: () => controller.adjust(15),
                      child: const Text('+15'),
                    ),
                  ],
                  TextButton(
                    onPressed: controller.stop,
                    child: Text(done ? 'Dismiss' : 'Skip'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
