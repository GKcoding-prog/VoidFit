import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/plan_repository.dart';
import '../../domain/session_models.dart';

/// Edits set/rep/rest targets of a planned exercise.
Future<void> showPlannedExerciseSheet(BuildContext context, PlannedExercise e) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PlannedExerciseSheet(e),
  );
}

class _PlannedExerciseSheet extends ConsumerStatefulWidget {
  const _PlannedExerciseSheet(this.e);
  final PlannedExercise e;

  @override
  ConsumerState<_PlannedExerciseSheet> createState() =>
      _PlannedExerciseSheetState();
}

class _PlannedExerciseSheetState extends ConsumerState<_PlannedExerciseSheet> {
  late int _sets = widget.e.entry.targetSets;
  late int _rest = widget.e.entry.restSeconds;
  late final _min = TextEditingController(
    text: widget.e.entry.targetRepsMin?.toString() ?? '',
  );
  late final _max = TextEditingController(
    text: widget.e.entry.targetRepsMax?.toString() ?? '',
  );
  final _formKey = GlobalKey<FormState>();

  bool get _isDuration =>
      widget.e.exercise.trackingType == TrackingType.duration;

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  int? _parse(TextEditingController c) => int.tryParse(c.text.trim());

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(planRepositoryProvider)
        .updateDayExercise(
          widget.e.entry.id,
          targetSets: _sets,
          repsMin: _parse(_min),
          repsMax: _parse(_max),
          restSeconds: _rest,
        );
    if (mounted) Navigator.pop(context);
  }

  String? _validate(String? _) {
    final a = _parse(_min);
    final b = _parse(_max);
    for (final v in [a, b]) {
      if (v != null && (v < 1 || v > 600)) return '1–600';
    }
    if (a != null && b != null && a > b) return 'Min > max';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unit = _isDuration ? 'seconds' : 'reps';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.page,
        0,
        Gap.page,
        MediaQuery.viewInsetsOf(context).bottom + Gap.xl,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.e.exercise.name, style: text.titleLarge),
            const SizedBox(height: Gap.lg),
            _Stepper(
              label: 'Sets',
              value: '$_sets',
              onMinus: _sets > 1 ? () => setState(() => _sets--) : null,
              onPlus: _sets < 20 ? () => setState(() => _sets++) : null,
            ),
            const SizedBox(height: Gap.md),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _min,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: 'Min $unit'),
                    validator: _validate,
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: TextFormField(
                    controller: _max,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: 'Max $unit'),
                    validator: _validate,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.md),
            _Stepper(
              label: 'Rest',
              value: formatSeconds(_rest),
              onMinus: _rest > 15 ? () => setState(() => _rest -= 15) : null,
              onPlus: _rest < 600 ? () => setState(() => _rest += 15) : null,
            ),
            const SizedBox(height: Gap.xl),
            FilledButton(onPressed: _save, child: const Text('Save targets')),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(child: Text(label, style: text.titleSmall)),
        IconButton.outlined(
          tooltip: 'Decrease $label',
          onPressed: onMinus,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 72,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
        ),
        IconButton.outlined(
          tooltip: 'Increase $label',
          onPressed: onPlus,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
