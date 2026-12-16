import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../../core/widgets/stat_value.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../data/session_repository.dart';
import '../../domain/session_models.dart';
import '../active/set_row.dart' show describeSet;

class SessionDetailScreen extends ConsumerWidget {
  const SessionDetailScreen({super.key, required this.sessionId});

  final int sessionId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete workout?',
      message:
          'This session and all its sets will be permanently deleted. '
          'Records and statistics will be recalculated.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(sessionRepositoryProvider).deleteSession(sessionId);
    if (context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final detail = ref.watch(sessionDetailProvider(sessionId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout'),
        actions: [
          IconButton(
            tooltip: 'Delete workout',
            onPressed: () => _delete(context, ref),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: AsyncValueView(
        value: detail,
        data: (d) {
          if (d == null) {
            return const Center(child: Text('This workout no longer exists.'));
          }
          final t = d.totals;
          final s = d.session;
          final duration = s.durationSeconds != null
              ? Duration(seconds: s.durationSeconds!)
              : null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.xxl,
            ),
            children: [
              Text(s.name, style: text.headlineSmall),
              const SizedBox(height: 2),
              Text(
                d.isActive
                    ? 'In progress'
                    : '${formatLongDate(s.completedAt!)} · ${formatDuration(duration!)}',
                style: text.bodySmall,
              ),
              const SizedBox(height: Gap.lg),
              VfCard(
                child: Row(
                  children: [
                    _Stat(value: '${d.exercises.length}', label: 'Exercises'),
                    _Stat(value: '${t.completedSets}', label: 'Sets'),
                    _Stat(value: '${t.totalReps}', label: 'Reps'),
                    if (t.totalHoldSeconds > 0)
                      _Stat(
                        value: formatSeconds(t.totalHoldSeconds),
                        label: 'Holds',
                      ),
                  ],
                ),
              ),
              if (t.addedLoadVolumeKg > 0) ...[
                const SizedBox(height: Gap.sm),
                Text(
                  'Added-load volume: ${formatNumber(t.addedLoadVolumeKg)} kg '
                  '(reps × added weight on weighted sets; body weight not '
                  'included).',
                  style: text.bodySmall,
                ),
              ],
              if (s.notes.isNotEmpty) ...[
                const SizedBox(height: Gap.lg),
                Text('NOTES', style: text.labelSmall),
                const SizedBox(height: 4),
                Text(s.notes, style: text.bodyMedium),
              ],
              const SizedBox(height: Gap.lg),
              for (final e in d.exercises) ...[
                _ExerciseSummary(e),
                const SizedBox(height: Gap.sm),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatValue(value, size: StatSize.small),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ExerciseSummary extends StatelessWidget {
  const _ExerciseSummary(this.e);
  final LoggedExercise e;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return VfCard(
      onTap: () => context.push(Routes.exercise(e.exercise.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(e.exercise.name, style: text.titleSmall)),
              Text(e.loadMode.label, style: text.labelMedium),
            ],
          ),
          const SizedBox(height: Gap.sm),
          for (final s in e.sets)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${s.setNumber}', style: text.bodySmall),
                  ),
                  Expanded(
                    child: Text(
                      describeSet(s, e.loadMode, duration: e.isDuration),
                      style: text.bodyMedium!.copyWith(
                        color: s.completed ? null : AppColors.textTertiary,
                      ),
                    ),
                  ),
                  if (s.difficulty != null)
                    Text('RPE ${s.difficulty}', style: text.bodySmall),
                ],
              ),
            ),
          if (e.log.notes.isNotEmpty) ...[
            const SizedBox(height: Gap.xs),
            Text(
              e.log.notes,
              style: text.bodySmall!.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }
}
