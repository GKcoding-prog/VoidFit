import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/enum_dropdown.dart';

typedef DayResult = ({String name, int? weekday});

/// Name + optional weekday for a plan day.
Future<DayResult?> showDayDialog(
  BuildContext context, {
  String initialName = '',
  int? initialWeekday,
  String title = 'New training day',
}) {
  return showDialog<DayResult>(
    context: context,
    builder: (_) => _DayDialog(
      title: title,
      initialName: initialName,
      initialWeekday: initialWeekday,
    ),
  );
}

class _DayDialog extends StatefulWidget {
  const _DayDialog({
    required this.title,
    required this.initialName,
    required this.initialWeekday,
  });

  final String title;
  final String initialName;
  final int? initialWeekday;

  @override
  State<_DayDialog> createState() => _DayDialogState();
}

class _DayDialogState extends State<_DayDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  late int? _weekday = widget.initialWeekday;
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, (name: _name.text.trim(), weekday: _weekday));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: Gap.sm),
            EnumDropdown<int?>(
              label: 'Scheduled on',
              value: _weekday,
              values: const [null, 1, 2, 3, 4, 5, 6, 7],
              itemLabel: (d) => d == null ? 'Not scheduled' : weekdayName(d),
              onChanged: (v) => setState(() => _weekday = v),
            ),
          ],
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
