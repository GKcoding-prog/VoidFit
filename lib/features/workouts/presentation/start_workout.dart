import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../data/plan_repository.dart';
import '../data/session_repository.dart';
import '../domain/session_models.dart';

/// Resumes the in-progress workout, or lets the user pick how to start one.
/// With [dayId], that plan day is started directly without the picker.
Future<void> startWorkoutFlow(
  BuildContext context,
  WidgetRef ref, {
  int? dayId,
}) async {
  final repo = ref.read(sessionRepositoryProvider);
  final active = await repo.getActiveSessionId();
  if (!context.mounted) return;
  if (active != null) {
    await context.push(Routes.workout);
    return;
  }
  final choice = dayId != null
      ? _StartChoice(dayId)
      : await showModalBottomSheet<_StartChoice>(
          context: context,
          isScrollControlled: true,
          useRootNavigator: true,
          builder: (_) => const _StartWorkoutSheet(),
        );
  if (choice == null || !context.mounted) return;
  try {
    if (choice.dayId != null) {
      await repo.startSessionFromDay(choice.dayId!);
    } else {
      await repo.startEmptySession();
    }
    if (context.mounted) await context.push(Routes.workout);
  } on ActiveSessionExistsException {
    if (context.mounted) await context.push(Routes.workout);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start the workout.')),
      );
    }
  }
}

class _StartChoice {
  const _StartChoice(this.dayId);
  final int? dayId;
}

class _StartWorkoutSheet extends ConsumerWidget {
  const _StartWorkoutSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final today = ref.watch(clockProvider)().weekday;
    final plan = ref.watch(activePlanProvider).value;
    final days = [...?plan?.days]
      ..sort((a, b) {
        // Today's scheduled day first, then plan order.
        final at = a.day.weekday == today ? 0 : 1;
        final bt = b.day.weekday == today ? 0 : 1;
        return at != bt ? at - bt : a.day.dayOrder - b.day.dayOrder;
      });
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xl),
          children: [
            Text('Start workout', style: text.titleLarge),
            const SizedBox(height: Gap.lg),
            if (plan != null && days.isNotEmpty) ...[
              Text(plan.plan.name.toUpperCase(), style: text.labelSmall),
              const SizedBox(height: Gap.sm),
              for (final d in days)
                _DayOption(
                  day: d,
                  isToday: d.day.weekday == today,
                  onTap: () => Navigator.pop(context, _StartChoice(d.day.id)),
                ),
              const SizedBox(height: Gap.md),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.md),
                child: Text(
                  'No active plan. Create one in Train to start from a '
                  'planned day.',
                  style: text.bodySmall,
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, const _StartChoice(null)),
              icon: const Icon(Icons.add),
              label: const Text('Empty workout'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayOption extends StatelessWidget {
  const _DayOption({
    required this.day,
    required this.isToday,
    required this.onTap,
  });

  final PlanDayDetail day;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final weekday = day.day.weekday;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: Material(
        color: isToday ? AppColors.accentMuted : AppColors.surfaceElevated,
        borderRadius: Radii.controlBorder,
        child: InkWell(
          borderRadius: Radii.controlBorder,
          onTap: day.exercises.isEmpty ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(Gap.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(day.day.name, style: text.titleMedium),
                      Text(
                        [
                          if (isToday) 'Today',
                          if (!isToday && weekday != null) weekdayName(weekday),
                          day.exercises.isEmpty
                              ? 'No exercises yet'
                              : pluralExercises(day.exercises.length),
                        ].join(' · '),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (day.exercises.isNotEmpty)
                  const Icon(Icons.play_arrow_rounded, color: AppColors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
