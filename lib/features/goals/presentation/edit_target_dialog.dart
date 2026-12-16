import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/parsing.dart';
import '../data/goals_repository.dart';

/// Sensible input bounds per target type (validation, not recommendations).
({double min, double max}) targetBounds(GoalType type) => switch (type) {
  GoalType.dailyProtein ||
  GoalType.dailyCarbs ||
  GoalType.dailyFat => (min: 1, max: 1000),
  GoalType.dailyCalories => (min: 500, max: 10000),
  GoalType.dailyWater => (min: 250, max: 10000),
  GoalType.weeklyWorkouts => (min: 1, max: 14),
  GoalType.targetBodyWeight => (min: 20, max: 400),
  GoalType.pullUpTarget || GoalType.pushUpTarget => (min: 1, max: 500),
};

bool _isInteger(GoalType type) => switch (type) {
  GoalType.weeklyWorkouts ||
  GoalType.pullUpTarget ||
  GoalType.pushUpTarget => true,
  _ => false,
};

Future<void> showEditTargetDialog(
  BuildContext context,
  WidgetRef ref,
  GoalType type,
  double? current,
) async {
  // null = cancelled, (value: null) = clear, (value: x) = set.
  final result = await showDialog<({double? value})>(
    context: context,
    builder: (_) => _EditTargetDialog(type: type, current: current),
  );
  if (result == null) return;
  await ref.read(goalsRepositoryProvider).setTarget(type, result.value);
}

class _EditTargetDialog extends StatefulWidget {
  const _EditTargetDialog({required this.type, required this.current});
  final GoalType type;
  final double? current;

  @override
  State<_EditTargetDialog> createState() => _EditTargetDialogState();
}

class _EditTargetDialogState extends State<_EditTargetDialog> {
  late final _controller = TextEditingController(
    text: widget.current == null ? '' : formatNumber(widget.current!),
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, (value: parseDecimal(_controller.text)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.type;
    final bounds = targetBounds(type);
    final integerOnly = _isInteger(type);
    return AlertDialog(
      title: Text(type.label),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(decimal: !integerOnly),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              integerOnly ? RegExp(r'[0-9]') : RegExp(r'[0-9.,]'),
            ),
          ],
          decoration: InputDecoration(suffixText: type.unit),
          validator: (v) {
            final n = parseDecimal(v ?? '');
            if (n == null) return 'Enter a number';
            if (n < bounds.min || n > bounds.max) {
              return 'Between ${formatNumber(bounds.min)} and ${formatNumber(bounds.max)}';
            }
            return null;
          },
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        if (widget.current != null)
          TextButton(
            onPressed: () => Navigator.pop(context, (value: null)),
            child: const Text('Clear'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
