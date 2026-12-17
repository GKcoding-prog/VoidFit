import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/vf_card.dart';
import '../../../exercises/data/exercise_repository.dart';
import '../../../exercises/presentation/exercise_library_screen.dart';
import '../../../profile/data/profile_repository.dart';
import '../../data/plan_repository.dart';
import '../../domain/workout_focus.dart';

const _suggestionCount = 8;
const _preselectedCount = 5;

/// Choose a focus for one weekday, tick the suggested exercises you want, add
/// your own, and save. Reopening the day loads what was saved.
class DayPlannerScreen extends ConsumerStatefulWidget {
  const DayPlannerScreen({super.key, required this.weekday});

  final int weekday;

  @override
  ConsumerState<DayPlannerScreen> createState() => _DayPlannerScreenState();
}

class _DayPlannerScreenState extends ConsumerState<DayPlannerScreen> {
  bool _loaded = false;
  bool _saving = false;
  bool _rest = false;

  /// Null = custom (a saved day whose name isn't one of the focus labels).
  WorkoutFocus? _focus;
  String _customName = '';

  /// Selected exercise ids, in workout order.
  List<int> _selected = [];
  int? _savedDayId;
  int? _savedPlanId;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final plan = await ref.read(activePlanProvider.future);
    final day = plan?.days
        .where((d) => d.day.weekday == widget.weekday)
        .firstOrNull;
    if (!mounted) return;
    setState(() {
      _loaded = true;
      if (day == null) return;
      _savedDayId = day.day.id;
      _savedPlanId = plan!.plan.id;
      _focus = WorkoutFocus.fromName(day.day.name);
      if (_focus == null) _customName = day.day.name;
      _selected = [for (final e in day.exercises) e.exercise.id];
    });
  }

  void _pickFocus(WorkoutFocus focus, List<ExerciseDetails> library) {
    final level =
        ref.read(profileProvider).value?.experienceLevel ??
        ExperienceLevel.beginner;
    final suggestions = recommendExercises(
      focus,
      library,
      level,
      limit: _suggestionCount,
    );
    setState(() {
      _rest = false;
      _focus = focus;
      _customName = '';
      _selected = [
        for (final d in suggestions.take(_preselectedCount)) d.exercise.id,
      ];
    });
  }

  Future<void> _addOwn() async {
    final id = await pickExercise(context, alreadyAdded: _selected.toSet());
    if (id == null || !mounted) return;
    setState(() => _selected = [..._selected, id]);
  }

  Future<void> _save() async {
    final repo = ref.read(planRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _saving = true);
    try {
      if (_rest) {
        await repo.clearWeekday(widget.weekday);
      } else {
        final name = _focus?.label ?? _customName;
        await repo.saveWeekdayWorkout(
          weekday: widget.weekday,
          name: name.isEmpty ? 'Workout' : name,
          exerciseIds: _selected,
        );
      }
      if (!mounted) return;
      router.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _rest
                ? '${weekdayName(widget.weekday)} is now a rest day'
                : 'Saved ${weekdayName(widget.weekday)}',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final library = ref.watch(exerciseLibraryProvider).value ?? const [];
    final byId = {for (final d in library) d.exercise.id: d};
    final level =
        ref.watch(profileProvider).value?.experienceLevel ??
        ExperienceLevel.beginner;
    final suggestions = _focus == null
        ? const <ExerciseDetails>[]
        : recommendExercises(_focus!, library, level, limit: _suggestionCount);
    final suggestedIds = {for (final d in suggestions) d.exercise.id};
    // Suggestions first, then anything selected that isn't a suggestion.
    final shown = [
      ...suggestions,
      for (final id in _selected)
        if (!suggestedIds.contains(id) && byId[id] != null) byId[id]!,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(weekdayName(widget.weekday))),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(Gap.page),
        child: FilledButton(
          onPressed: !_loaded || _saving || (!_rest && _selected.isEmpty)
              ? null
              : _save,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                Gap.page,
                Gap.sm,
                Gap.page,
                Gap.xl,
              ),
              children: [
                Text('What are you training?', style: text.titleMedium),
                const SizedBox(height: Gap.sm),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.sm,
                  children: [
                    for (final f in WorkoutFocus.values)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: !_rest && _focus == f,
                        onSelected: (_) => _pickFocus(f, library),
                      ),
                    ChoiceChip(
                      label: const Text('Rest day'),
                      selected: _rest,
                      onSelected: (_) => setState(() => _rest = true),
                    ),
                  ],
                ),
                if (_rest)
                  const Padding(
                    padding: EdgeInsets.only(top: Gap.lg),
                    child: VfCard(
                      child: Text(
                        'Rest is part of the plan. No workout will be '
                        'scheduled on this day.',
                      ),
                    ),
                  )
                else ...[
                  SectionHeader(
                    _focus != null
                        ? 'Suggested for ${_focus!.label.toLowerCase()}'
                        : _customName.isNotEmpty
                        ? _customName
                        : 'Exercises',
                    action: TextButton.icon(
                      onPressed: _addOwn,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                    ),
                  ),
                  if (shown.isEmpty)
                    const VfCard(
                      child: Text(
                        'Choose a focus above to get suggestions, or add '
                        'exercises yourself.',
                      ),
                    )
                  else
                    VfCard(
                      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                      child: Column(
                        children: [
                          for (final d in shown)
                            CheckboxListTile(
                              value: _selected.contains(d.exercise.id),
                              onChanged: (on) => setState(() {
                                if (on ?? false) {
                                  _selected = [..._selected, d.exercise.id];
                                } else {
                                  _selected = [
                                    for (final id in _selected)
                                      if (id != d.exercise.id) id,
                                  ];
                                }
                              }),
                              title: Text(d.exercise.name),
                              subtitle: Text(
                                '${d.exercise.primaryMuscle.label} · '
                                '${d.exercise.difficulty.label}',
                              ),
                              activeColor: AppColors.accent,
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                        ],
                      ),
                    ),
                  if (_savedDayId != null && _savedPlanId != null) ...[
                    const SizedBox(height: Gap.md),
                    TextButton.icon(
                      onPressed: () => context.push(
                        Routes.planDay(_savedPlanId!, _savedDayId!),
                      ),
                      icon: const Icon(Icons.tune, size: 18),
                      label: const Text('Fine-tune sets, reps and rest'),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}
