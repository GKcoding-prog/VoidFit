import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/exercise_repository.dart';
import 'exercise_detail_sheet.dart';

/// Pure filter used by the library screen.
List<ExerciseDetails> filterExercises(
  List<ExerciseDetails> all, {
  String query = '',
  MuscleGroup? muscle,
}) {
  final q = query.trim().toLowerCase();
  return all.where((d) {
    if (muscle != null && !d.allMuscles.contains(muscle)) return false;
    if (q.isEmpty) return true;
    return d.exercise.name.toLowerCase().contains(q);
  }).toList();
}

class ExerciseLibraryScreen extends ConsumerStatefulWidget {
  const ExerciseLibraryScreen({super.key});

  @override
  ConsumerState<ExerciseLibraryScreen> createState() =>
      _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends ConsumerState<ExerciseLibraryScreen> {
  String _query = '';
  MuscleGroup? _muscle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Train')),
      body: AsyncValueView(
        value: ref.watch(exerciseLibraryProvider),
        data: (all) {
          final filtered = filterExercises(all, query: _query, muscle: _muscle);
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.page,
                  Gap.sm,
                  Gap.page,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    const VfCard(
                      child: EmptyState(
                        icon: Icons.construction_outlined,
                        title: 'Workout logging is not built yet',
                        message:
                            'Plans, scheduling and live session tracking '
                            'are the next build phase. The exercise library '
                            'below is ready to use.',
                      ),
                    ),
                    const SizedBox(height: Gap.xl),
                    Text(
                      'EXERCISE LIBRARY · ${all.length}',
                      style: text.labelSmall,
                    ),
                    const SizedBox(height: Gap.sm),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search exercises',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: Gap.md),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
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
              const SliverToBoxAdapter(child: SizedBox(height: Gap.md)),
              if (filtered.isEmpty)
                const SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: Gap.page),
                  sliver: SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.search_off,
                      title: 'No matching exercises',
                      message: 'Try a different search or muscle filter.',
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.page,
                    0,
                    Gap.page,
                    Gap.xxl,
                  ),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                    itemBuilder: (context, i) => _ExerciseTile(filtered[i]),
                  ),
                ),
            ],
          );
        },
      ),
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
  const _ExerciseTile(this.details);
  final ExerciseDetails details;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final e = details.exercise;
    return VfCard(
      padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
      onTap: () => showExerciseDetailSheet(context, details),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${e.primaryMuscle.label} · ${e.equipment.label}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          Text(e.difficulty.label, style: text.labelMedium),
          const SizedBox(width: Gap.xs),
          const Icon(Icons.chevron_right, color: AppColors.textTertiary),
        ],
      ),
    );
  }
}
