import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../../exercises/presentation/exercise_library_screen.dart';
import '../../data/plan_repository.dart';
import '../../domain/session_models.dart';
import 'plan_widgets.dart';

class DayEditorScreen extends ConsumerWidget {
  const DayEditorScreen({super.key, required this.planId, required this.dayId});

  final int planId;
  final int dayId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(planDetailProvider(planId));
    final detail = value.value;
    final day = detail?.days.where((d) => d.day.id == dayId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(day?.day.name ?? 'Day'),
        actions: [
          if (day != null)
            PopupMenuButton<String>(
              onSelected: (v) => switch (v) {
                'rename' => _rename(context, ref, day),
                'delete' => _delete(context, ref, day),
                _ => null,
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename day')),
                PopupMenuItem(value: 'delete', child: Text('Delete day')),
              ],
            ),
        ],
      ),
      floatingActionButton: day == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addExercise(context, ref, day),
              icon: const Icon(Icons.add),
              label: const Text('Add exercise'),
            ),
      body: AsyncValueView(
        value: value,
        data: (_) {
          if (day == null) {
            return const Padding(
              padding: EdgeInsets.all(Gap.page),
              child: EmptyState(
                icon: Icons.event_busy_outlined,
                title: 'Day not found',
                message: 'This day was deleted.',
              ),
            );
          }
          return _DayBody(
            day: day,
            otherWeekdays: {
              for (final d in detail!.days)
                if (d.day.id != dayId) ?d.day.weekday,
            },
          );
        },
      ),
    );
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    PlanDayDetail day,
  ) async {
    final name = await showTextInputDialog(
      context,
      title: 'Rename day',
      initial: day.day.name,
      label: 'Day name',
      maxLength: 60,
    );
    if (name == null) return;
    await ref
        .read(planRepositoryProvider)
        .updateDay(dayId, name: name, weekday: day.day.weekday);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    PlanDayDetail day,
  ) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete "${day.day.name}"?',
      message: 'Its exercise targets are removed. Logged workouts are kept.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    context.pop();
    await ref.read(planRepositoryProvider).deleteDay(dayId);
  }

  Future<void> _addExercise(
    BuildContext context,
    WidgetRef ref,
    PlanDayDetail day,
  ) async {
    final exerciseId = await pickExercise(
      context,
      alreadyAdded: {for (final e in day.exercises) e.exercise.id},
    );
    if (exerciseId == null || !context.mounted) return;
    final repo = ref.read(planRepositoryProvider);
    final entryId = await repo.addDayExercise(dayId, exerciseId);
    // Open the targets right away so the new entry gets real numbers.
    final detail = await repo.getPlan(planId);
    final added = detail?.days
        .expand((d) => d.exercises)
        .where((e) => e.entry.id == entryId)
        .firstOrNull;
    if (added == null || !context.mounted) return;
    await editTargets(context, ref, added);
  }
}

/// Opens the targets sheet for [p] and saves the result.
Future<void> editTargets(
  BuildContext context,
  WidgetRef ref,
  PlannedExercise p,
) async {
  final t = await showTargetsSheet(context, planned: p);
  if (t == null) return;
  await ref
      .read(planRepositoryProvider)
      .updateDayExercise(
        p.entry.id,
        targetSets: t.sets,
        repsMin: t.repsMin,
        repsMax: t.repsMax,
        restSeconds: t.restSeconds,
      );
}

class _DayBody extends ConsumerWidget {
  const _DayBody({required this.day, required this.otherWeekdays});

  final PlanDayDetail day;
  final Set<int> otherWeekdays;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(planRepositoryProvider);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 96),
      children: [
        const SectionHeader('Train on'),
        WeekdayPicker(
          value: day.day.weekday,
          taken: otherWeekdays,
          onChanged: (d) =>
              repo.updateDay(day.day.id, name: day.day.name, weekday: d),
        ),
        if (day.day.weekday != null &&
            otherWeekdays.contains(day.day.weekday)) ...[
          const SizedBox(height: Gap.sm),
          Text(
            'Another day of this plan is also on this weekday.',
            style: text.bodySmall,
          ),
        ],
        SectionHeader('Exercises · ${day.exercises.length}'),
        if (day.exercises.isEmpty)
          const EmptyState(
            icon: Icons.fitness_center_outlined,
            title: 'No exercises yet',
            message:
                'Add exercises and set target sets and reps. Starting this '
                'day creates the sets for you.',
          )
        else
          for (final (i, p) in day.exercises.indexed) ...[
            if (i > 0) const SizedBox(height: Gap.sm),
            _PlannedExerciseCard(
              planned: p,
              isFirst: i == 0,
              isLast: i == day.exercises.length - 1,
              onTap: () => editTargets(context, ref, p),
              onMove: (dir) => repo.moveDayExercise(p.entry.id, dir),
              onRemove: () => repo.removeDayExercise(p.entry.id),
            ),
          ],
      ],
    );
  }
}

class _PlannedExerciseCard extends StatelessWidget {
  const _PlannedExerciseCard({
    required this.planned,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
    required this.onMove,
    required this.onRemove,
  });

  final PlannedExercise planned;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;
  final ValueChanged<int> onMove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return VfCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, 0, Gap.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(planned.exercise.name, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(plannedTargetLabel(planned), style: text.bodySmall),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Exercise options',
            onSelected: (v) => switch (v) {
              'up' => onMove(-1),
              'down' => onMove(1),
              'targets' => onTap(),
              'remove' => onRemove(),
              _ => null,
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'targets',
                child: Text('Edit targets'),
              ),
              if (!isFirst)
                const PopupMenuItem(value: 'up', child: Text('Move up')),
              if (!isLast)
                const PopupMenuItem(value: 'down', child: Text('Move down')),
              const PopupMenuItem(value: 'remove', child: Text('Remove')),
            ],
          ),
        ],
      ),
    );
  }
}
