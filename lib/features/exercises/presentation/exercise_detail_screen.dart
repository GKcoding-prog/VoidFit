import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/vf_card.dart';
import '../../workouts/domain/personal_records.dart';
import '../../workouts/presentation/active/set_row.dart' show describeSet;
import '../../workouts/presentation/records_format.dart';
import '../data/exercise_repository.dart';
import '../illustrations/exercise_illustration.dart';
import '../illustrations/muscle_map.dart';
import 'exercise_form_screen.dart';

enum _Action { edit, remove, restore }

/// Splits free-text instructions into one step per sentence.
List<String> instructionSteps(String instructions) => [
  for (final s in instructions.trim().split(RegExp(r'(?<=[.!?])\s+')))
    if (s.trim().isNotEmpty) s.trim(),
];

class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final int exerciseId;

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _Action action,
    ExerciseDetails d,
  ) async {
    final repo = ref.read(exerciseRepositoryProvider);
    switch (action) {
      case _Action.edit:
        await showExerciseForm(context, existing: d);
      case _Action.restore:
        await repo.setArchived(d.exercise.id, false);
      case _Action.remove:
        final inUse = await repo.isInUse(d.exercise.id);
        if (!context.mounted) return;
        final willDelete = d.exercise.isCustom && !inUse;
        final ok = await showConfirmDialog(
          context,
          title: willDelete
              ? 'Delete ${d.exercise.name}?'
              : 'Archive ${d.exercise.name}?',
          message: willDelete
              ? 'This custom exercise has never been used and will be removed.'
              : 'It will be hidden from the library and pickers. Your history '
                    'and plans that use it are kept, and you can restore it.',
          confirmLabel: willDelete ? 'Delete' : 'Archive',
          destructive: willDelete,
        );
        if (!ok) return;
        final result = await repo.remove(d.exercise.id);
        if (context.mounted && result == RemoveResult.deleted) {
          Navigator.of(context).pop();
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final details = ref.watch(exerciseDetailsProvider(exerciseId));
    final d = details.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(d?.exercise.name ?? 'Exercise'),
        actions: [
          if (d != null)
            PopupMenuButton<_Action>(
              tooltip: 'Exercise options',
              onSelected: (a) => _onAction(context, ref, a, d),
              itemBuilder: (_) => [
                const PopupMenuItem(value: _Action.edit, child: Text('Edit')),
                if (d.exercise.isArchived)
                  const PopupMenuItem(
                    value: _Action.restore,
                    child: Text('Restore to library'),
                  )
                else
                  const PopupMenuItem(
                    value: _Action.remove,
                    child: Text('Remove'),
                  ),
              ],
            ),
        ],
      ),
      body: AsyncValueView(
        value: details,
        data: (d) {
          if (d == null) {
            return const Center(child: Text('This exercise no longer exists.'));
          }
          final e = d.exercise;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.xxl,
            ),
            children: [
              if (e.isArchived)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.md),
                  child: Text(
                    'Archived — hidden from the library and pickers.',
                    style: text.bodySmall!.copyWith(color: AppColors.warning),
                  ),
                ),
              if (ExerciseIllustration.has(e.name))
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.lg),
                  child: VfCard(
                    padding: const EdgeInsets.all(Gap.md),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: ExerciseIllustration(
                        key: const Key('exercise-illustration'),
                        exerciseName: e.name,
                        muscles: MuscleMap(
                          primary: {e.primaryMuscle},
                          secondary: d.secondaryMuscles.toSet(),
                        ),
                      ),
                    ),
                  ),
                ),
              if (ExerciseIllustration.kindOf(e.name) == IllustrationKind.kit)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.md),
                  child: GestureDetector(
                    key: const Key('illustration-credit'),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'VOIDFIT',
                    ),
                    child: Text(
                      'Illustration: Bryl Lim / Everkinetic · '
                      'CC BY-SA 4.0',
                      style: text.bodySmall!.copyWith(
                        color: AppColors.textTertiary,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ),
              if (ExerciseIllustration.kindOf(e.name) ==
                  IllustrationKind.figure)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.md),
                  child: Row(
                    children: [
                      _LegendDot(AppColors.accent, 'Primary'),
                      const SizedBox(width: Gap.lg),
                      _LegendDot(
                        AppColors.accent.withValues(alpha: 0.5),
                        'Secondary',
                      ),
                    ],
                  ),
                ),
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  _Tag(e.primaryMuscle.label, accent: true),
                  for (final m in d.secondaryMuscles) _Tag(m.label),
                ],
              ),
              const SizedBox(height: Gap.md),
              Text(
                [
                  e.category.label,
                  e.difficulty.label,
                  e.equipment.label,
                  e.trackingType.label,
                ].join(' · '),
                style: text.bodySmall,
              ),
              if (e.instructions.isNotEmpty) ...[
                const SectionHeader('How to perform'),
                for (final (i, step) in instructionSteps(
                  e.instructions,
                ).indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Gap.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.accentMuted,
                            shape: BoxShape.circle,
                          ),
                          child: Text('${i + 1}', style: text.labelSmall),
                        ),
                        const SizedBox(width: Gap.md),
                        Expanded(
                          child: Text(
                            step,
                            style: text.bodyMedium!.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              _HistorySection(
                exerciseId: e.id,
                isDuration: d.exercise.trackingType == TrackingType.duration,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HistorySection extends ConsumerWidget {
  const _HistorySection({required this.exerciseId, required this.isDuration});

  final int exerciseId;
  final bool isDuration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    return AsyncValueView(
      value: ref.watch(exerciseHistoryProvider(exerciseId)),
      data: (history) {
        if (history.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(top: Gap.xl),
            child: VfCard(
              child: EmptyState(
                icon: Icons.history,
                title: 'Not performed yet',
                message:
                    'Bests and session history appear after you log '
                    'this exercise in a finished workout.',
              ),
            ),
          );
        }
        final bests = allTimeBests([
          for (final h in history)
            for (final s in h.sets)
              SetPerformance(
                sessionId: h.sessionId,
                exerciseId: exerciseId,
                exerciseName: '',
                performedAt: h.completedAt,
                repetitions: s.repetitions,
                durationSeconds: s.durationSeconds,
                addedWeightKg: s.addedWeightKg,
                assistanceWeightKg: s.assistanceWeightKg,
              ),
        ]);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader('Best performances'),
            if (bests.isEmpty)
              Text(
                'Only assisted sets so far — bests count unassisted work.',
                style: text.bodySmall,
              )
            else
              VfCard(
                child: Column(
                  children: [
                    for (final b in bests)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(b.kind.label, style: text.bodyMedium),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  formatRecordValue(b.kind, b.value),
                                  style: text.titleSmall,
                                ),
                                Text(
                                  formatShortDate(b.achievedAt),
                                  style: text.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            SectionHeader('History · ${history.length} sessions'),
            for (final h in history.take(30))
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.sm),
                child: VfCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatRelativeDay(h.completedAt, now)} · ${h.sessionName}',
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        h.sets
                            .map(
                              (s) => describeSet(
                                s,
                                h.loadMode,
                                duration: isDuration,
                              ),
                            )
                            .join('   '),
                        style: text.bodyMedium!.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.accent = false});
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent ? AppColors.accentMuted : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent ? Colors.transparent : AppColors.border,
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium!
            .copyWith(color: accent ? AppColors.textPrimary : null),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.color, this.label);
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: Gap.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall!
              .copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
