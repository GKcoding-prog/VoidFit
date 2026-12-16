import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/parsing.dart';
import '../data/nutrition_repository.dart';

Future<void> showLogMealSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const LogMealSheet(),
  );
}

const mealPresets = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

/// Suggested meal name for the time of day.
String defaultMealName(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 11) return 'Breakfast';
  if (h >= 11 && h < 15) return 'Lunch';
  if (h >= 17 && h < 22) return 'Dinner';
  return 'Snack';
}

/// Energy from macros using 4 / 4 / 9 kcal per gram.
double caloriesFromMacros({
  required double proteinG,
  required double carbsG,
  required double fatG,
}) => proteinG * 4 + carbsG * 4 + fatG * 9;

class LogMealSheet extends ConsumerStatefulWidget {
  const LogMealSheet({super.key});

  @override
  ConsumerState<LogMealSheet> createState() => _LogMealSheetState();
}

class _LogMealSheetState extends ConsumerState<LogMealSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: defaultMealName(ref.read(clockProvider)()),
  );
  final _description = TextEditingController();
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_protein, _carbs, _fat]) {
      c.addListener(_onMacrosChanged);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _calories, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onMacrosChanged() => setState(() {});

  double _value(TextEditingController c) => parseDecimal(c.text) ?? 0;

  double get _estimatedCalories => caloriesFromMacros(
    proteinG: _value(_protein),
    carbsG: _value(_carbs),
    fatG: _value(_fat),
  );

  String? Function(String?) _amountValidator(double max, String unit) {
    return (v) {
      final t = (v ?? '').trim();
      if (t.isEmpty) return null;
      final n = parseDecimal(t);
      if (n == null) return 'Enter a number';
      if (n < 0 || n > max) {
        return '0–${formatNumber(max, maxDecimals: 0)} $unit';
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final protein = _value(_protein);
    final carbs = _value(_carbs);
    final fat = _value(_fat);
    final calories = _calories.text.trim().isEmpty
        ? _estimatedCalories
        : _value(_calories);
    final messenger = ScaffoldMessenger.of(context);
    if (calories <= 0 && protein <= 0 && carbs <= 0 && fat <= 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Enter calories or at least one macro.')),
      );
      return;
    }
    setState(() => _saving = true);
    final name = _name.text.trim();
    try {
      await ref
          .read(nutritionRepositoryProvider)
          .addMeal(
            name: name,
            description: _description.text,
            at: ref.read(clockProvider)(),
            calories: calories,
            proteinG: protein,
            carbsG: carbs,
            fatG: fat,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Logged $name · ${formatNumber(calories, maxDecimals: 0)} kcal',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save meal. Try again.')),
      );
    }
  }

  Widget _numberField(
    TextEditingController controller,
    String label,
    String unit, {
    required double max,
    String? hint,
    TextInputAction action = TextInputAction.next,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: action,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        hintText: hint,
      ),
      validator: _amountValidator(max, unit),
      onFieldSubmitted: action == TextInputAction.done ? (_) => _save() : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final estimate = _estimatedCalories;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.page,
        0,
        Gap.page,
        MediaQuery.viewInsetsOf(context).bottom + Gap.xl,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Log meal', style: text.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Leave calories empty to estimate them from the macros.',
                style: text.bodySmall,
              ),
              const SizedBox(height: Gap.md),
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.xs,
                children: [
                  for (final preset in mealPresets)
                    ChoiceChip(
                      label: Text(preset),
                      selected: _name.text.trim() == preset,
                      onSelected: (_) => setState(() => _name.text = preset),
                    ),
                ],
              ),
              const SizedBox(height: Gap.sm),
              TextFormField(
                controller: _name,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Meal',
                  counterText: '',
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Name the meal' : null,
              ),
              const SizedBox(height: Gap.sm),
              TextFormField(
                controller: _description,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'What did you eat? (optional)',
                ),
              ),
              const SizedBox(height: Gap.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _numberField(_protein, 'Protein', 'g', max: 1000),
                  ),
                  const SizedBox(width: Gap.sm),
                  Expanded(
                    child: _numberField(_carbs, 'Carbs', 'g', max: 1000),
                  ),
                  const SizedBox(width: Gap.sm),
                  Expanded(child: _numberField(_fat, 'Fat', 'g', max: 1000)),
                ],
              ),
              const SizedBox(height: Gap.sm),
              _numberField(
                _calories,
                'Calories',
                'kcal',
                max: 10000,
                hint: estimate > 0
                    ? '≈ ${formatNumber(estimate, maxDecimals: 0)} from macros'
                    : null,
                action: TextInputAction.done,
              ),
              const SizedBox(height: Gap.lg),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save meal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
