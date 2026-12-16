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

Future<void> showEditTargetDialog(
  BuildContext context,
  WidgetRef ref,
  GoalType type,
  double? current,
) async {
  final controller = TextEditingController(
    text: current == null ? '' : formatNumber(current),
  );
  final formKey = GlobalKey<FormState>();
  final bounds = targetBounds(type);
  final integerOnly = switch (type) {
    GoalType.weeklyWorkouts ||
    GoalType.pullUpTarget ||
    GoalType.pushUpTarget => true,
    _ => false,
  };

  // Returns: null = cancelled, (value: null) = clear, (value: x) = set.
  final result = await showDialog<({double? value})>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(type.label),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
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
        ),
      ),
      actions: [
        if (current != null)
          TextButton(
            onPressed: () => Navigator.pop(ctx, (value: null)),
            child: const Text('Clear'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, (value: parseDecimal(controller.text)));
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (result == null) return;
  await ref.read(goalsRepositoryProvider).setTarget(type, result.value);
}
