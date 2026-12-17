import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/ticking_builder.dart';
import '../../../exercises/presentation/exercise_library_screen.dart';
import '../../data/session_repository.dart';
import '../../domain/session_models.dart';
import 'exercise_log_card.dart';
import 'rest_timer.dart';
import 'rest_timer_bar.dart';

/// The live workout. Shows the in-progress session, if there is one.
class ActiveWorkoutScreen extends ConsumerWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeSessionIdProvider);
    return AsyncValueView(
      value: active,
      data: (id) => id == null
          ? Scaffold(
              appBar: AppBar(),
              body: const Padding(
                padding: EdgeInsets.all(Gap.page),
                child: EmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'No workout in progress',
                  message: 'Start a workout from Home or Train.',
                ),
              ),
            )
          : _ActiveWorkout(sessionId: id),
    );
  }
}

enum _Menu { rename, notes, discard }

class _ActiveWorkout extends ConsumerWidget {
  const _ActiveWorkout({required this.sessionId});

  final int sessionId;

  SessionRepository _repo(WidgetRef ref) => ref.read(sessionRepositoryProvider);

  Future<void> _addExercise(
    BuildContext context,
    WidgetRef ref,
    SessionDetail d,
  ) async {
    final id = await pickExercise(
      context,
      alreadyAdded: {for (final e in d.exercises) e.exercise.id},
    );
    if (id != null) await _repo(ref).addExercise(sessionId, id);
  }

  Future<void> _onMenu(
    BuildContext context,
    WidgetRef ref,
    _Menu m,
    SessionDetail d,
  ) async {
    switch (m) {
      case _Menu.rename:
        final name = await showTextInputDialog(
          context,
          title: 'Workout name',
          initial: d.session.name,
        );
        if (name != null) {
          await _repo(ref).updateSessionDetails(sessionId, name: name);
        }
      case _Menu.notes:
        final notes = await showTextInputDialog(
          context,
          title: 'Workout notes',
          initial: d.session.notes,
          hint: 'Sleep, energy, anything notable…',
          maxLength: 1000,
          maxLines: 5,
          allowEmpty: true,
        );
        if (notes != null) {
          await _repo(ref).updateSessionDetails(sessionId, notes: notes);
        }
      case _Menu.discard:
        final ok = await showConfirmDialog(
          context,
          title: 'Discard workout?',
          message: 'Everything logged in this session will be deleted.',
          confirmLabel: 'Discard',
          destructive: true,
        );
        if (!ok || !context.mounted) return;
        ref.read(restTimerProvider.notifier).stop();
        await _repo(ref).deleteSession(sessionId);
        if (context.mounted) _leave(context);
    }
  }

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.train);
    }
  }

  Future<void> _finish(
    BuildContext context,
    WidgetRef ref,
    SessionDetail d,
  ) async {
    final totals = d.totals;
    final incomplete = d.exercises.fold<int>(
      0,
      (n, e) => n + e.sets.where((s) => !s.completed).length,
    );
    if (totals.completedSets == 0) {
      await showConfirmDialog(
        context,
        title: 'Nothing completed yet',
        message:
            'Tick at least one set to finish, or discard the workout from '
            'the menu.',
        confirmLabel: 'OK',
      );
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: 'Finish workout?',
      message: incomplete == 0
          ? '${totals.completedSets} sets logged.'
          : '${totals.completedSets} sets logged. $incomplete unticked '
                '${incomplete == 1 ? 'set' : 'sets'} will be discarded.',
      confirmLabel: 'Finish',
    );
    if (!ok || !context.mounted) return;
    final finished = await _repo(ref).finishSession(sessionId);
    ref.read(restTimerProvider.notifier).stop();
    if (finished && context.mounted) {
      context.go(Routes.session(sessionId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final detail = ref.watch(sessionDetailProvider(sessionId));
    final d = detail.value;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: d == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.session.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  TickingBuilder(
                    builder: (_) => Text(
                      formatClock(
                        ref
                            .read(clockProvider)()
                            .difference(d.session.startedAt),
                      ),
                      style: text.labelMedium!.copyWith(
                        fontFeatures: AppFonts.tabular,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
        actions: [
          if (d != null)
            PopupMenuButton<_Menu>(
              tooltip: 'Workout options',
              onSelected: (m) => _onMenu(context, ref, m, d),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _Menu.rename, child: Text('Rename')),
                PopupMenuItem(value: _Menu.notes, child: Text('Workout notes')),
                PopupMenuItem(
                  value: _Menu.discard,
                  child: Text('Discard workout'),
                ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: const RestTimerBar(),
      body: AsyncValueView(
        value: detail,
        data: (d) {
          if (d == null) return const SizedBox.shrink();
          final totals = d.totals;
          return ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, Gap.xxl),
            children: [
              if (d.exercises.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(Gap.sm),
                  child: EmptyState(
                    icon: Icons.fitness_center,
                    title: 'Add your first exercise',
                    message:
                        'Everything you log is saved instantly, even if '
                        'the app closes.',
                  ),
                ),
              for (final (i, e) in d.exercises.indexed) ...[
                ExerciseLogCard(
                  key: ValueKey(e.log.id),
                  exercise: e,
                  isFirst: i == 0,
                  isLast: i == d.exercises.length - 1,
                ),
                const SizedBox(height: Gap.md),
              ],
              OutlinedButton.icon(
                onPressed: () => _addExercise(context, ref, d),
                icon: const Icon(Icons.add),
                label: const Text('Add exercise'),
              ),
              const SizedBox(height: Gap.md),
              FilledButton.icon(
                onPressed: () => _finish(context, ref, d),
                icon: const Icon(Icons.flag_outlined),
                label: Text(
                  totals.completedSets == 0
                      ? 'Finish workout'
                      : 'Finish · ${totals.completedSets} sets',
                ),
              ),
              if (d.session.notes.isNotEmpty) ...[
                const SizedBox(height: Gap.lg),
                Text('NOTES', style: text.labelSmall),
                const SizedBox(height: 4),
                Text(d.session.notes, style: text.bodySmall),
              ],
            ],
          );
        },
      ),
    );
  }
}
