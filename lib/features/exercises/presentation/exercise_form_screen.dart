import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/widgets/enum_dropdown.dart';
import '../../../core/widgets/section_header.dart';
import '../data/exercise_repository.dart';

/// Opens the create/edit form. Returns the exercise id when saved.
Future<int?> showExerciseForm(
  BuildContext context, {
  ExerciseDetails? existing,
}) {
  return Navigator.of(context, rootNavigator: true).push<int>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ExerciseFormScreen(existing: existing),
    ),
  );
}

class ExerciseFormScreen extends ConsumerStatefulWidget {
  const ExerciseFormScreen({super.key, this.existing});

  final ExerciseDetails? existing;

  @override
  ConsumerState<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends ConsumerState<ExerciseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _e = widget.existing?.exercise;
  late final _name = TextEditingController(text: _e?.name ?? '');
  late final _instructions = TextEditingController(
    text: _e?.instructions ?? '',
  );
  late MuscleGroup _primary = _e?.primaryMuscle ?? MuscleGroup.chest;
  late final Set<MuscleGroup> _secondary = {
    ...?widget.existing?.secondaryMuscles,
  };
  late Equipment _equipment = _e?.equipment ?? Equipment.none;
  late ExerciseCategory _category = _e?.category ?? ExerciseCategory.push;
  late Difficulty _difficulty = _e?.difficulty ?? Difficulty.intermediate;
  late TrackingType _tracking = _e?.trackingType ?? TrackingType.reps;
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _nameError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final draft = ExerciseDraft(
      name: _name.text,
      primaryMuscle: _primary,
      secondaryMuscles: _secondary,
      equipment: _equipment,
      category: _category,
      difficulty: _difficulty,
      trackingType: _tracking,
      instructions: _instructions.text,
    );
    final repo = ref.read(exerciseRepositoryProvider);
    try {
      final existing = _e;
      final int id;
      if (existing == null) {
        id = await repo.create(draft);
      } else {
        await repo.update(existing.id, draft);
        id = existing.id;
      }
      if (mounted) Navigator.pop(context, id);
    } on DuplicateExerciseNameException catch (e) {
      setState(() {
        _saving = false;
        _nameError = '"${e.name}" already exists';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the exercise.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_e == null ? 'New exercise' : 'Edit exercise'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.sm,
            Gap.page,
            Gap.xxl,
          ),
          children: [
            TextFormField(
              controller: _name,
              autofocus: _e == null,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: 'Name',
                errorText: _nameError,
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: Gap.sm),
            EnumDropdown<MuscleGroup>(
              label: 'Primary muscle',
              value: _primary,
              values: MuscleGroup.values,
              itemLabel: (m) => m.label,
              onChanged: (v) => setState(() {
                _primary = v!;
                _secondary.remove(v);
              }),
            ),
            const SectionHeader('Secondary muscles'),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final m in MuscleGroup.values)
                  if (m != _primary)
                    FilterChip(
                      label: Text(m.label),
                      selected: _secondary.contains(m),
                      onSelected: (on) => setState(
                        () => on ? _secondary.add(m) : _secondary.remove(m),
                      ),
                    ),
              ],
            ),
            const SectionHeader('Details'),
            EnumDropdown<ExerciseCategory>(
              label: 'Category',
              value: _category,
              values: ExerciseCategory.values,
              itemLabel: (c) => c.label,
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: Gap.md),
            EnumDropdown<Equipment>(
              label: 'Equipment',
              value: _equipment,
              values: Equipment.values,
              itemLabel: (e) => e.label,
              onChanged: (v) => setState(() => _equipment = v!),
            ),
            const SizedBox(height: Gap.md),
            EnumDropdown<Difficulty>(
              label: 'Difficulty',
              value: _difficulty,
              values: Difficulty.values,
              itemLabel: (d) => d.label,
              onChanged: (v) => setState(() => _difficulty = v!),
            ),
            const SizedBox(height: Gap.md),
            EnumDropdown<TrackingType>(
              label: 'Measured by',
              value: _tracking,
              values: TrackingType.values,
              itemLabel: (t) => t == TrackingType.reps
                  ? 'Repetitions'
                  : 'Hold time (seconds)',
              onChanged: (v) => setState(() => _tracking = v!),
            ),
            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _instructions,
              minLines: 3,
              maxLines: 8,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Instructions (optional)',
                alignLabelWithHint: true,
              ),
            ),
            if (_e case final e? when !e.isCustom)
              Padding(
                padding: const EdgeInsets.only(top: Gap.sm),
                child: Text(
                  'This is a built-in exercise. Your edits apply to past and '
                  'future workouts that use it.',
                  style: text.bodySmall,
                ),
              ),
            const SizedBox(height: Gap.xl),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save exercise'),
            ),
          ],
        ),
      ),
    );
  }
}
