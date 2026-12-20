import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/exercise_repository.dart';
import '../illustrations/body_painter.dart' show MuscleMap;
import '../illustrations/exercise_illustration.dart';

/// Pure filter used by the browser.
List<ExerciseDetails> filterExercises(
  List<ExerciseDetails> all, {
  String query = '',
  MuscleGroup? muscle,
  ExerciseStyle? style,
}) {
  final q = query.trim().toLowerCase();
  return all.where((d) {
    if (muscle != null && !d.allMuscles.contains(muscle)) return false;
    if (style != null && ExerciseStyle.of(d.exercise.equipment) != style) {
      return false;
    }
    if (q.isEmpty) return true;
    return d.exercise.name.toLowerCase().contains(q);
  }).toList();
}

/// Searchable, muscle-filterable exercise list. Used by the library and the
/// exercise picker.
class ExerciseBrowser extends ConsumerStatefulWidget {
  const ExerciseBrowser({
    super.key,
    required this.onSelected,
    this.trailingIcon = Icons.chevron_right,
    this.excludeIds = const {},
  });

  final ValueChanged<ExerciseDetails> onSelected;
  final IconData trailingIcon;

  /// Exercises shown as already added (still selectable).
  final Set<int> excludeIds;

  @override
  ConsumerState<ExerciseBrowser> createState() => _ExerciseBrowserState();
}

class _ExerciseBrowserState extends ConsumerState<ExerciseBrowser> {
  String _query = '';
  MuscleGroup? _muscle;
  ExerciseStyle? _style;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AsyncValueView(
      value: ref.watch(exerciseLibraryProvider),
      data: (all) {
        final filtered = filterExercises(
          all,
          query: _query,
          muscle: _muscle,
          style: _style,
        );
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Gap.page,
                Gap.sm,
                Gap.page,
                Gap.md,
              ),
              sliver: SliverToBoxAdapter(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search exercises',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(
                  key: const Key('style-filter'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                  children: [
                    _MuscleChip(
                      label: 'All types',
                      selected: _style == null,
                      onTap: () => setState(() => _style = null),
                    ),
                    for (final st in ExerciseStyle.values)
                      _MuscleChip(
                        label: st.label,
                        selected: _style == st,
                        onTap: () =>
                            setState(() => _style = _style == st ? null : st),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(
                  key: const Key('muscle-filter'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                  children: [
                    _MuscleChip(
                      label: 'All',
                      selected: _muscle == null,
                      onTap: () => setState(() => _muscle = null),
                    ),
                    for (final m in MuscleGroup.values)
                      _MuscleChip(
                        label: m.label,
                        selected: _muscle == m,
                        onTap: () =>
                            setState(() => _muscle = _muscle == m ? null : m),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Gap.page,
                Gap.md,
                Gap.page,
                Gap.sm,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(
                  '${filtered.length} EXERCISES',
                  style: text.labelSmall,
                ),
              ),
            ),
            if (filtered.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: Gap.page),
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.search_off,
                    title: 'No matching exercises',
                    message:
                        'Try a different search or filter, or '
                        'create a custom exercise.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 96),
                sliver: SliverList.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                  itemBuilder: (context, i) => _ExerciseTile(
                    details: filtered[i],
                    trailingIcon: widget.trailingIcon,
                    added: widget.excludeIds.contains(filtered[i].exercise.id),
                    onTap: () => widget.onSelected(filtered[i]),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MuscleChip extends StatelessWidget {
  const _MuscleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: Gap.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.details,
    required this.trailingIcon,
    required this.added,
    required this.onTap,
  });

  final ExerciseDetails details;
  final IconData trailingIcon;
  final bool added;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final e = details.exercise;
    return VfCard(
      padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
      onTap: onTap,
      child: Row(
        children: [
          if (ExerciseIllustration.has(e.name)) ...[
            SizedBox(
              width: 48,
              height: 40,
              child: ExerciseIllustration(
                exerciseName: e.name,
                thumbnail: true,
                muscles: MuscleMap(
                  primary: {e.primaryMuscle},
                  secondary: details.secondaryMuscles.toSet(),
                ),
              ),
            ),
            const SizedBox(width: Gap.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  [
                    e.primaryMuscle.label,
                    e.equipment.label,
                    if (e.isCustom) 'Custom',
                    if (added) 'Added',
                  ].join(' · '),
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: Gap.sm),
          Icon(trailingIcon, color: AppColors.textTertiary),
        ],
      ),
    );
  }
}
