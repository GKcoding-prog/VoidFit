import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../data/session_repository.dart';
import '../../domain/session_models.dart';
import 'set_row.dart';

enum _ExerciseMenu { moveUp, moveDown, notes, remove }

/// One exercise of the active workout with its editable sets.
class ExerciseLogCard extends ConsumerWidget {
  const ExerciseLogCard({
    super.key,
    required this.exercise,
    required this.isFirst,
    required this.isLast,
  });

  final LoggedExercise exercise;
  final bool isFirst;
  final bool isLast;

  Future<void> _onMenu(
    BuildContext context,
    WidgetRef ref,
    _ExerciseMenu m,
  ) async {
    final repo = ref.read(sessionRepositoryProvider);
    switch (m) {
      case _ExerciseMenu.moveUp:
        await repo.moveExercise(exercise.log.id, -1);
      case _ExerciseMenu.moveDown:
        await repo.moveExercise(exercise.log.id, 1);
      case _ExerciseMenu.notes:
        final notes = await showTextInputDialog(
          context,
          title: 'Exercise note',
          initial: exercise.log.notes,
          hint: 'Grip, tempo, how it felt…',
          maxLength: 500,
          maxLines: 4,
          allowEmpty: true,
        );
        if (notes != null) {
          await repo.updateExerciseNotes(exercise.log.id, notes);
        }
      case _ExerciseMenu.remove:
        final logged = exercise.sets.where((s) => s.completed).length;
        final ok =
            logged == 0 ||
            await showConfirmDialog(
              context,
              title: 'Remove ${exercise.exercise.name}?',
              message:
                  '$logged completed ${logged == 1 ? 'set' : 'sets'} will be deleted.',
              confirmLabel: 'Remove',
              destructive: true,
            );
        if (ok) await repo.removeExercise(exercise.log.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final e = exercise;
    final repo = ref.read(sessionRepositoryProvider);
    final target = switch ((e.targetRepsMin, e.targetRepsMax)) {
      (final int a, final int b) when a != b =>
        '$a–$b ${e.isDuration ? 's' : 'reps'}',
      (final int a, _) => '$a ${e.isDuration ? 's' : 'reps'}',
      (_, final int b) => '$b ${e.isDuration ? 's' : 'reps'}',
      _ => null,
    };
    final done = e.sets.where((s) => s.completed).length;

    return VfCard(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.xs, Gap.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.exercise.name, style: text.titleMedium),
                    Text(
                      [
                        '$done/${e.sets.length} sets',
                        ?target,
                        'rest ${formatSeconds(e.restSeconds)}',
                      ].join(' · '),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_ExerciseMenu>(
                tooltip: 'Exercise options',
                onSelected: (m) => _onMenu(context, ref, m),
                itemBuilder: (_) => [
                  if (!isFirst)
                    const PopupMenuItem(
                      value: _ExerciseMenu.moveUp,
                      child: Text('Move up'),
                    ),
                  if (!isLast)
                    const PopupMenuItem(
                      value: _ExerciseMenu.moveDown,
                      child: Text('Move down'),
                    ),
                  PopupMenuItem(
                    value: _ExerciseMenu.notes,
                    child: Text(e.log.notes.isEmpty ? 'Add note' : 'Edit note'),
                  ),
                  const PopupMenuItem(
                    value: _ExerciseMenu.remove,
                    child: Text('Remove exercise'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: Gap.xs),
          SegmentedButton<LoadMode>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.padded,
              selectedBackgroundColor: AppColors.accentMuted,
              selectedForegroundColor: AppColors.textPrimary,
            ),
            segments: [
              for (final m in LoadMode.values)
                ButtonSegment(value: m, label: Text(m.label, maxLines: 1)),
            ],
            selected: {e.loadMode},
            onSelectionChanged: (s) => repo.setLoadMode(e.log.id, s.first),
          ),
          if (e.log.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, Gap.sm, Gap.md, 0),
              child: Text(
                e.log.notes,
                style: text.bodySmall!.copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          const SizedBox(height: Gap.sm),
          _HeaderRow(loadMode: e.loadMode, isDuration: e.isDuration),
          for (final s in e.sets)
            SetRow(
              key: ValueKey(s.id),
              set: s,
              exercise: e,
              previous: s.setNumber <= e.previousSets.length
                  ? e.previousSets[s.setNumber - 1]
                  : null,
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => repo.addSet(e.log.id),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add set'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.loadMode, required this.isDuration});
  final LoadMode loadMode;
  final bool isDuration;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall!
        .copyWith(letterSpacing: 0.6);
    Widget cell(String t, {int? flex, double? width}) {
      final child = Text(
        t,
        style: style,
        textAlign: TextAlign.center,
        maxLines: 1,
      );
      return width != null
          ? SizedBox(width: width, child: child)
          : Expanded(flex: flex!, child: child);
    }

    return ExcludeSemantics(
      child: Row(
        children: [
          cell('SET', width: SetColumns.set),
          cell('PREVIOUS', flex: SetColumns.previousFlex),
          cell(switch (loadMode) {
            LoadMode.bodyweight => 'LOAD',
            LoadMode.weighted => '+KG',
            LoadMode.assisted => '−KG',
          }, flex: SetColumns.loadFlex),
          const SizedBox(width: 6),
          cell(isDuration ? 'SEC' : 'REPS', flex: SetColumns.amountFlex),
          cell('', width: SetColumns.check),
        ],
      ),
    );
  }
}
