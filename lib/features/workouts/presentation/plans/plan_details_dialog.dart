import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/database/app_database.dart';

typedef PlanDetailsResult = ({String name, String description, int? weeks});

Future<PlanDetailsResult?> showPlanDetailsDialog(
  BuildContext context,
  WorkoutPlan plan,
) {
  return showDialog<PlanDetailsResult>(
    context: context,
    builder: (_) => _PlanDetailsDialog(plan: plan),
  );
}

class _PlanDetailsDialog extends StatefulWidget {
  const _PlanDetailsDialog({required this.plan});
  final WorkoutPlan plan;

  @override
  State<_PlanDetailsDialog> createState() => _PlanDetailsDialogState();
}

class _PlanDetailsDialogState extends State<_PlanDetailsDialog> {
  late final _name = TextEditingController(text: widget.plan.name);
  late final _description = TextEditingController(
    text: widget.plan.description,
  );
  late final _weeks = TextEditingController(
    text: widget.plan.durationWeeks?.toString() ?? '',
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _weeks.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final w = _weeks.text.trim();
    Navigator.pop(context, (
      name: _name.text.trim(),
      description: _description.text.trim(),
      weeks: w.isEmpty ? null : int.parse(w),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Plan details'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: Gap.sm),
              TextFormField(
                controller: _description,
                maxLength: 500,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: Gap.sm),
              TextFormField(
                controller: _weeks,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Duration (optional)',
                  suffixText: 'weeks',
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final n = int.tryParse(t);
                  return n == null || n < 1 || n > 104 ? '1–104' : null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
