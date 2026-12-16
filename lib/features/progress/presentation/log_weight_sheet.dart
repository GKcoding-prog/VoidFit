import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/parsing.dart';
import '../data/body_metrics_repository.dart';

Future<void> showLogWeightSheet(BuildContext context, {double? initialKg}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => LogWeightSheet(initialKg: initialKg),
  );
}

class LogWeightSheet extends ConsumerStatefulWidget {
  const LogWeightSheet({super.key, this.initialKg});

  final double? initialKg;

  @override
  ConsumerState<LogWeightSheet> createState() => _LogWeightSheetState();
}

class _LogWeightSheetState extends ConsumerState<LogWeightSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialKg == null ? '' : formatNumber(widget.initialKg!),
  );
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final kg = parseDecimal(value ?? '');
    if (kg == null) return 'Enter a number';
    if (kg < 20 || kg > 400) return 'Enter a weight between 20 and 400 kg';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final kg = parseDecimal(_controller.text)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(bodyMetricsRepositoryProvider)
          .logWeight(kg, ref.read(clockProvider)());
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Logged ${formatNumber(kg)} kg')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save weight. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
            Text('Log body weight', style: text.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Weigh in under similar conditions each time, ideally in the '
              'morning, for comparable readings.',
              style: text.bodySmall,
            ),
            const SizedBox(height: Gap.lg),
            TextFormField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Weight',
                suffixText: 'kg',
              ),
              validator: _validate,
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: Gap.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
