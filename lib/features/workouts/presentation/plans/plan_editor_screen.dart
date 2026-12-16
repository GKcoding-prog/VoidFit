import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../data/plan_repository.dart';
import '../../domain/session_models.dart';
import 'plan_widgets.dart';

/// Asks for a name, creates the plan and opens its editor.
Future<void> createPlanFlow(BuildContext context, WidgetRef ref) async {
  final name = await showTextInputDialog(
    context,
    title: 'New plan',
    label: 'Plan name',
    hint: 'e.g. Upper / Lower',
    confirmLabel: 'Create',
  );
  if (name == null || !context.mounted) return;
  final id = await ref.read(planRepositoryProvider).createPlan(name: name);
  if (context.mounted) await context.push(Routes.plan(id));
}

class PlanEditorScreen extends ConsumerWidget {
  const PlanEditorScreen({super.key, required this.planId});

  final int planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(planDetailProvider(planId));
    final name = value.value?.plan.name;
    return Scaffold(
      appBar: AppBar(
        title: Text(name ?? 'Plan'),
        actions: [
          if (value.value != null)
            PopupMenuButton<String>(
              onSelected: (v) => switch (v) {
                'rename' => _rename(context, ref, value.value!.plan.name),
                'delete' => _delete(context, ref, value.value!.plan.name),
                _ => null,
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename plan')),
                PopupMenuItem(value: 'delete', child: Text('Delete plan')),
              ],
            ),
        ],
      ),
      floatingActionButton: value.value == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addDay(context, ref, value.value!),
              icon: const Icon(Icons.add),
              label: const Text('Add day'),
            ),
      body: AsyncValueView(
        value: value,
        data: (detail) {
          if (detail == null) {
            return const Padding(
              padding: EdgeInsets.all(Gap.page),
              child: EmptyState(
                icon: Icons.event_busy_outlined,
                title: 'Plan not found',
                message: 'This plan was deleted.',
              ),
            );
          }
          return _PlanBody(detail: detail);
        },
      ),
    );
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final name = await showTextInputDialog(
      context,
      title: 'Rename plan',
      initial: current,
      label: 'Plan name',
    );
    if (name == null) return;
    final plan = ref.read(planDetailProvider(planId)).value?.plan;
    if (plan == null) return;
    await ref
        .read(planRepositoryProvider)
        .updatePlan(
          planId,
          name: name,
          description: plan.description,
          durationWeeks: plan.durationWeeks,
        );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String name) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete "$name"?',
      message:
          'Its days and exercise targets are removed. Workouts you already '
          'logged are kept.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    context.pop();
    await ref.read(planRepositoryProvider).deletePlan(planId);
  }

  Future<void> _addDay(
    BuildContext context,
    WidgetRef ref,
    PlanDetail detail,
  ) async {
    final input = await showDayDialog(
      context,
      initialName: 'Day ${detail.days.length + 1}',
      taken: {for (final d in detail.days) ?d.day.weekday},
    );
    if (input == null || !context.mounted) return;
    final dayId = await ref
        .read(planRepositoryProvider)
        .addDay(planId, name: input.name, weekday: input.weekday);
    if (context.mounted) await context.push(Routes.planDay(planId, dayId));
  }
}

class _PlanBody extends ConsumerWidget {
  const _PlanBody({required this.detail});

  final PlanDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final plan = detail.plan;
    final repo = ref.read(planRepositoryProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 96),
      children: [
        VfCard(
          padding: const EdgeInsets.symmetric(vertical: Gap.xs),
          child: Column(
            children: [
              SwitchListTile(
                key: const Key('plan-active'),
                value: plan.isActive,
                onChanged: (v) => repo.setActive(plan.id, v),
                title: const Text('Active plan'),
                subtitle: const Text(
                  'Used for today\'s workout and the Up next card on Home',
                ),
              ),
              ListTile(
                onTap: () => _editDescription(context, ref),
                title: const Text('Description'),
                subtitle: Text(
                  plan.description.isEmpty ? 'Add a note' : plan.description,
                ),
                trailing: const Icon(Icons.edit_outlined, size: 20),
              ),
              ListTile(
                onTap: () => _editWeeks(context, ref),
                title: const Text('Length'),
                subtitle: Text(
                  plan.durationWeeks == null
                      ? 'Open-ended'
                      : '${plan.durationWeeks} weeks',
                ),
                trailing: const Icon(Icons.edit_outlined, size: 20),
              ),
            ],
          ),
        ),
        const SectionHeader('Week'),
        WeekStrip(days: detail.days),
        SectionHeader('Days · ${detail.days.length}'),
        if (detail.days.isEmpty)
          const EmptyState(
            icon: Icons.view_day_outlined,
            title: 'No days yet',
            message:
                'Add a training day, pick the weekday you train it, then add '
                'exercises with target sets and reps.',
          )
        else
          for (final (i, d) in detail.days.indexed) ...[
            if (i > 0) const SizedBox(height: Gap.sm),
            _DayCard(
              day: d,
              isFirst: i == 0,
              isLast: i == detail.days.length - 1,
              onTap: () => context.push(Routes.planDay(plan.id, d.day.id)),
              onMove: (dir) => repo.moveDay(d.day.id, dir),
            ),
          ],
        if (detail.days.isNotEmpty) ...[
          const SizedBox(height: Gap.lg),
          Text(
            'Tip: tap a day to set its weekday and exercises.',
            style: text.bodySmall,
          ),
        ],
      ],
    );
  }

  Future<void> _editDescription(BuildContext context, WidgetRef ref) async {
    final plan = detail.plan;
    final v = await showTextInputDialog(
      context,
      title: 'Description',
      initial: plan.description,
      maxLength: 300,
      maxLines: 4,
      allowEmpty: true,
    );
    if (v == null) return;
    await ref
        .read(planRepositoryProvider)
        .updatePlan(
          plan.id,
          name: plan.name,
          description: v,
          durationWeeks: plan.durationWeeks,
        );
  }

  Future<void> _editWeeks(BuildContext context, WidgetRef ref) async {
    final plan = detail.plan;
    final v = await showTextInputDialog(
      context,
      title: 'Plan length',
      initial: plan.durationWeeks?.toString() ?? '',
      hint: 'Leave empty for open-ended',
      suffix: 'weeks',
      maxLength: 3,
      allowEmpty: true,
      keyboardType: TextInputType.number,
      validator: (t) {
        if (t.isEmpty) return null;
        final n = int.tryParse(t);
        return n == null || n < 1 || n > 104 ? '1–104 weeks' : null;
      },
    );
    if (v == null) return;
    await ref
        .read(planRepositoryProvider)
        .updatePlan(
          plan.id,
          name: plan.name,
          description: plan.description,
          durationWeeks: v.isEmpty ? null : int.parse(v),
        );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.day,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
    required this.onMove,
  });

  final PlanDayDetail day;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final weekday = day.day.weekday;
    final n = day.exercises.length;
    return VfCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.xs, Gap.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: weekday == null
                  ? AppColors.surfaceElevated
                  : AppColors.accentMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              weekday == null ? '—' : weekdayShort(weekday).toUpperCase(),
              style: text.labelMedium!.copyWith(
                color: weekday == null
                    ? AppColors.textTertiary
                    : AppColors.accent,
              ),
            ),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(day.day.name, style: text.titleMedium),
                Text(
                  [
                    weekday == null ? 'Not scheduled' : weekdayName(weekday),
                    n == 0 ? 'No exercises' : pluralExercises(n),
                  ].join(' · '),
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Move up',
            onPressed: isFirst ? null : () => onMove(-1),
            icon: const Icon(Icons.keyboard_arrow_up),
          ),
          IconButton(
            tooltip: 'Move down',
            onPressed: isLast ? null : () => onMove(1),
            icon: const Icon(Icons.keyboard_arrow_down),
          ),
        ],
      ),
    );
  }
}
