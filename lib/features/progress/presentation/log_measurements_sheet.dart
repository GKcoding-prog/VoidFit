import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/parsing.dart';
import '../data/body_metrics_repository.dart';
import '../domain/body_measurements.dart';

Future<void> showLogMeasurementsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const LogMeasurementsSheet(),
  );
}

class LogMeasurementsSheet extends ConsumerStatefulWidget {
  const LogMeasurementsSheet({super.key});

  @override
  ConsumerState<LogMeasurementsSheet> createState() =>
      _LogMeasurementsSheetState();
}

class _LogMeasurementsSheetState extends ConsumerState<LogMeasurementsSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = {
    for (final s in MeasurementSite.values) s: TextEditingController(),
  };
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validate(String? value) {
    if (value == null || value.trim().isEmpty) return null; // optional
    final cm = parseDecimal(value);
    if (cm == null) return 'Enter a number';
    if (cm < 5 || cm > 250) return '5–250 cm';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final values = <MeasurementSite, double>{};
    for (final e in _controllers.entries) {
      final cm = parseDecimal(e.value.text);
      if (cm != null) values[e.key] = cm;
    }
    final messenger = ScaffoldMessenger.of(context);
    if (values.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Enter at least one measurement')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(bodyMetricsRepositoryProvider)
          .logMeasurements(values, ref.read(clockProvider)());
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Logged ${values.length} measurements')),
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
              Text('Log measurements', style: text.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Fill in only the sites you measured. Measure relaxed, at the '
                'same spot each time.',
                style: text.bodySmall,
              ),
              const SizedBox(height: Gap.lg),
              for (final s in MeasurementSite.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.md),
                  child: TextFormField(
                    controller: _controllers[s],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: s.label,
                      suffixText: 'cm',
                    ),
                    validator: _validate,
                  ),
                ),
              const SizedBox(height: Gap.sm),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
