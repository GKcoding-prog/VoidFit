import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/enums.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/parsing.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/section_header.dart';
import '../data/profile_repository.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Read once: the form owns its state while editing.
    final profile = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: AsyncValueView(
        value: profile,
        data: (p) => _ProfileForm(initial: p),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.initial});
  final UserProfile initial;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final UserProfile p = widget.initial;

  late final _name = TextEditingController(text: p.displayName ?? '');
  late final _height = TextEditingController(text: formatNumber(p.heightCm));
  late final _weight = TextEditingController(
    text: formatNumber(p.startingWeightKg),
  );
  late final _pullMin = TextEditingController(
    text: p.baselinePullUpsMin?.toString() ?? '',
  );
  late final _pullMax = TextEditingController(
    text: p.baselinePullUpsMax?.toString() ?? '',
  );
  late final _pushMin = TextEditingController(
    text: p.baselinePushUpsMin?.toString() ?? '',
  );
  late final _pushMax = TextEditingController(
    text: p.baselinePushUpsMax?.toString() ?? '',
  );
  late final _weeks = TextEditingController(text: p.programWeeks.toString());

  late ExperienceLevel _experience = p.experienceLevel;
  late TrainingObjective _primary = p.primaryObjective;
  late TrainingObjective? _secondary = p.secondaryObjective;
  late MuscleGroup? _priority = p.priorityMuscle;
  late TrainingApproach _approach = p.trainingApproach;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _height,
      _weight,
      _pullMin,
      _pullMax,
      _pushMin,
      _pushMax,
      _weeks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? Function(String?) _decimalIn(double min, double max) => (v) {
    final n = parseDecimal(v ?? '');
    if (n == null) return 'Required';
    if (n < min || n > max) return '${formatNumber(min)}–${formatNumber(max)}';
    return null;
  };

  String? _optionalInt(String? v, {int max = 500}) {
    if (v == null || v.trim().isEmpty) return null;
    final n = int.tryParse(v.trim());
    if (n == null || n < 0 || n > max) return '0–$max';
    return null;
  }

  int? _intOrNull(TextEditingController c) =>
      c.text.trim().isEmpty ? null : int.parse(c.text.trim());

  String? _rangeError(TextEditingController min, TextEditingController max) {
    final a = int.tryParse(min.text.trim());
    final b = int.tryParse(max.text.trim());
    if (a != null && b != null && a > b) return 'Min must not exceed max';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final name = _name.text.trim();
    final updated = p.copyWith(
      displayName: Value(name.isEmpty ? null : name),
      heightCm: parseDecimal(_height.text)!,
      startingWeightKg: parseDecimal(_weight.text)!,
      experienceLevel: _experience,
      primaryObjective: _primary,
      secondaryObjective: Value(_secondary),
      priorityMuscle: Value(_priority),
      trainingApproach: _approach,
      baselinePullUpsMin: Value(_intOrNull(_pullMin)),
      baselinePullUpsMax: Value(_intOrNull(_pullMax)),
      baselinePushUpsMin: Value(_intOrNull(_pushMin)),
      baselinePushUpsMax: Value(_intOrNull(_pushMax)),
      programWeeks: int.parse(_weeks.text.trim()),
    );
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(profileRepositoryProvider).saveProfile(updated);
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('Profile saved')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save profile. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    final decimals = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    const decimalKeyboard = TextInputType.numberWithOptions(decimal: true);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xxl),
        children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Name (optional)'),
          ),
          const SizedBox(height: Gap.sm),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _height,
                  keyboardType: decimalKeyboard,
                  inputFormatters: decimals,
                  decoration: const InputDecoration(
                    labelText: 'Height',
                    suffixText: 'cm',
                  ),
                  validator: _decimalIn(50, 280),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: TextFormField(
                  controller: _weight,
                  keyboardType: decimalKeyboard,
                  inputFormatters: decimals,
                  decoration: const InputDecoration(
                    labelText: 'Starting weight',
                    suffixText: 'kg',
                  ),
                  validator: _decimalIn(20, 400),
                ),
              ),
            ],
          ),
          const SectionHeader('Training'),
          _EnumDropdown<ExperienceLevel>(
            label: 'Experience',
            value: _experience,
            values: ExperienceLevel.values,
            itemLabel: (e) => e.label,
            onChanged: (v) => setState(() => _experience = v!),
          ),
          const SizedBox(height: Gap.md),
          _EnumDropdown<TrainingObjective>(
            label: 'Primary objective',
            value: _primary,
            values: TrainingObjective.values,
            itemLabel: (e) => e.label,
            onChanged: (v) => setState(() => _primary = v!),
          ),
          const SizedBox(height: Gap.md),
          _EnumDropdown<TrainingObjective?>(
            label: 'Secondary objective',
            value: _secondary,
            values: [null, ...TrainingObjective.values],
            itemLabel: (e) => e?.label ?? 'None',
            onChanged: (v) => setState(() => _secondary = v),
          ),
          const SizedBox(height: Gap.md),
          _EnumDropdown<MuscleGroup?>(
            label: 'Priority muscle group',
            value: _priority,
            values: [null, ...MuscleGroup.values],
            itemLabel: (e) => e?.label ?? 'None',
            onChanged: (v) => setState(() => _priority = v),
          ),
          const SizedBox(height: Gap.md),
          _EnumDropdown<TrainingApproach>(
            label: 'Training approach',
            value: _approach,
            values: TrainingApproach.values,
            itemLabel: (e) => e.label,
            onChanged: (v) => setState(() => _approach = v!),
          ),
          const SizedBox(height: Gap.md),
          TextFormField(
            controller: _weeks,
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: const InputDecoration(
              labelText: 'Transformation program length',
              suffixText: 'weeks',
            ),
            validator: (v) {
              final n = int.tryParse(v?.trim() ?? '');
              if (n == null || n < 1 || n > 104) return '1–104';
              return null;
            },
          ),
          const SectionHeader('Baseline (strict reps)'),
          _RangeRow(
            label: 'Pull-ups',
            min: _pullMin,
            max: _pullMax,
            validator: (v) =>
                _optionalInt(v) ?? _rangeError(_pullMin, _pullMax),
          ),
          const SizedBox(height: Gap.md),
          _RangeRow(
            label: 'Push-ups',
            min: _pushMin,
            max: _pushMax,
            validator: (v) =>
                _optionalInt(v) ?? _rangeError(_pushMin, _pushMax),
          ),
          const SizedBox(height: Gap.xl),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save profile'),
          ),
        ],
      ),
    );
  }
}

class _EnumDropdown<T> extends StatelessWidget {
  const _EnumDropdown({
    required this.label,
    required this.value,
    required this.values,
    required this.itemLabel,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> values;
  final String Function(T) itemLabel;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in values)
          DropdownMenuItem(
            value: v,
            child: Text(itemLabel(v), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow({
    required this.label,
    required this.min,
    required this.max,
    required this.validator,
  });

  final String label;
  final TextEditingController min;
  final TextEditingController max;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: min,
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: InputDecoration(labelText: '$label min'),
            validator: validator,
          ),
        ),
        const SizedBox(width: Gap.md),
        Expanded(
          child: TextFormField(
            controller: max,
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: InputDecoration(labelText: '$label max'),
            validator: validator,
          ),
        ),
      ],
    );
  }
}
