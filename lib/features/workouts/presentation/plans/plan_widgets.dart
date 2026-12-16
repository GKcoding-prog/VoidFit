import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/session_models.dart';

/// "Mon", "Tue", … for an ISO weekday.
String weekdayShort(int isoWeekday) => weekdayName(isoWeekday).substring(0, 3);

/// Target summary for a planned exercise, e.g. "3 sets · 8–12 reps · 2m rest".
String plannedTargetLabel(PlannedExercise p) {
  final e = p.entry;
  final unit = p.exercise.trackingType == TrackingType.duration ? 's' : 'reps';
  final range = switch ((e.targetRepsMin, e.targetRepsMax)) {
    (final int a, final int b) when a != b => '$a–$b $unit',
    (final int a, _) => '$a $unit',
    (_, final int b) => '$b $unit',
    _ => null,
  };
  return [
    '${e.targetSets} ${e.targetSets == 1 ? 'set' : 'sets'}',
    ?range,
    '${formatSeconds(e.restSeconds)} rest',
  ].join(' · ');
}

/// One-line weekday picker: "None" plus Mon–Sun. [taken] marks weekdays
/// already used by another day of the same plan.
class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.taken = const {},
  });

  final int? value;
  final ValueChanged<int?> onChanged;
  final Set<int> taken;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Gap.xs,
      runSpacing: Gap.xs,
      children: [
        ChoiceChip(
          label: const Text('None'),
          selected: value == null,
          showCheckmark: false,
          onSelected: (_) => onChanged(null),
        ),
        for (var d = 1; d <= 7; d++)
          ChoiceChip(
            key: Key('weekday-$d'),
            label: Text(weekdayShort(d)),
            selected: value == d,
            showCheckmark: false,
            avatar: taken.contains(d) && value != d
                ? const Icon(
                    Icons.circle,
                    size: 6,
                    color: AppColors.textTertiary,
                  )
                : null,
            onSelected: (_) => onChanged(d),
          ),
      ],
    );
  }
}

/// Mon–Sun strip showing which plan day falls on each weekday.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.days});

  final List<PlanDayDetail> days;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        for (var d = 1; d <= 7; d++) ...[
          if (d > 1) const SizedBox(width: Gap.xs),
          Expanded(
            child: Builder(
              builder: (context) {
                final scheduled = days
                    .where((x) => x.day.weekday == d)
                    .map((x) => x.day.name)
                    .toList();
                final on = scheduled.isNotEmpty;
                return Tooltip(
                  message: on
                      ? '${weekdayName(d)}: ${scheduled.join(', ')}'
                      : '${weekdayName(d)}: rest',
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on
                          ? AppColors.accentMuted
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      weekdayShort(d).substring(0, 1),
                      style: text.labelMedium!.copyWith(
                        color: on ? AppColors.accent : AppColors.textTertiary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Result of [showDayDialog].
typedef DayInput = ({String name, int? weekday});

/// Name + weekday dialog used to add a plan day.
Future<DayInput?> showDayDialog(
  BuildContext context, {
  String title = 'New day',
  String initialName = '',
  int? initialWeekday,
  Set<int> taken = const {},
}) {
  return showDialog<DayInput>(
    context: context,
    builder: (_) => _DayDialog(
      title: title,
      initialName: initialName,
      initialWeekday: initialWeekday,
      taken: taken,
    ),
  );
}

class _DayDialog extends StatefulWidget {
  const _DayDialog({
    required this.title,
    required this.initialName,
    required this.initialWeekday,
    required this.taken,
  });

  final String title;
  final String initialName;
  final int? initialWeekday;
  final Set<int> taken;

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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop<DayInput>(context, (
      name: _name.text.trim(),
      weekday: _weekday,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Day name',
                hintText: 'e.g. Pull, Push, Legs',
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: Gap.sm),
            Text('TRAIN ON', style: text.labelSmall),
            const SizedBox(height: Gap.sm),
            WeekdayPicker(
              value: _weekday,
              taken: widget.taken,
              onChanged: (d) => setState(() => _weekday = d),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}

/// Result of [showTargetsSheet].
typedef TargetsInput = ({
  int sets,
  int? repsMin,
  int? repsMax,
  int restSeconds,
});

/// Bottom sheet to edit sets, rep range (or hold seconds) and rest.
Future<TargetsInput?> showTargetsSheet(
  BuildContext context, {
  required PlannedExercise planned,
}) {
  return showModalBottomSheet<TargetsInput>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => _TargetsSheet(planned: planned),
  );
}

class _TargetsSheet extends StatefulWidget {
  const _TargetsSheet({required this.planned});
  final PlannedExercise planned;

  @override
  State<_TargetsSheet> createState() => _TargetsSheetState();
}

class _TargetsSheetState extends State<_TargetsSheet> {
  late final _entry = widget.planned.entry;
  late final _sets = TextEditingController(text: '${_entry.targetSets}');
  late final _min = TextEditingController(
    text: _entry.targetRepsMin?.toString() ?? '',
  );
  late final _max = TextEditingController(
    text: _entry.targetRepsMax?.toString() ?? '',
  );
  late final _rest = TextEditingController(text: '${_entry.restSeconds}');
  final _formKey = GlobalKey<FormState>();

  bool get _isDuration =>
      widget.planned.exercise.trackingType == TrackingType.duration;

  @override
  void dispose() {
    for (final c in [_sets, _min, _max, _rest]) {
      c.dispose();
    }
    super.dispose();
  }

  static int? _int(String s) => int.tryParse(s.trim());

  String? _range(String? v, int lo, int hi, {bool required = true}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? 'Required' : null;
    final n = int.tryParse(t);
    if (n == null || n < lo || n > hi) return '$lo–$hi';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    var min = _int(_min.text);
    var max = _int(_max.text);
    // A single value can be typed in either field.
    if (min == null && max != null) (min, max) = (max, null);
    Navigator.pop<TargetsInput>(context, (
      sets: _int(_sets.text)!,
      repsMin: min,
      repsMax: max == min ? null : max,
      restSeconds: _int(_rest.text)!,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unit = _isDuration ? 'Seconds' : 'Reps';
    final repHi = _isDuration ? 3600 : 500;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    InputDecoration deco(String label, {String? hint, String? suffix}) =>
        InputDecoration(labelText: label, hintText: hint, suffixText: suffix);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              Gap.page,
              Gap.sm,
              Gap.page,
              Gap.xl,
            ),
            children: [
              Text(widget.planned.exercise.name, style: text.titleLarge),
              const SizedBox(height: 2),
              Text('Targets for this day', style: text.bodySmall),
              const SizedBox(height: Gap.lg),
              TextFormField(
                key: const Key('target-sets'),
                controller: _sets,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: deco('Sets'),
                validator: (v) => _range(v, 1, 20),
              ),
              const SizedBox(height: Gap.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('target-min'),
                      controller: _min,
                      keyboardType: TextInputType.number,
                      inputFormatters: digits,
                      decoration: deco('$unit from', hint: 'Optional'),
                      validator: (v) => _range(v, 1, repHi, required: false),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: TextFormField(
                      key: const Key('target-max'),
                      controller: _max,
                      keyboardType: TextInputType.number,
                      inputFormatters: digits,
                      decoration: deco('$unit to', hint: 'Optional'),
                      validator: (v) {
                        final r = _range(v, 1, repHi, required: false);
                        if (r != null) return r;
                        final a = _int(_min.text);
                        final b = _int(v ?? '');
                        if (a != null && b != null && b < a) return '≥ $a';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.md),
              TextFormField(
                key: const Key('target-rest'),
                controller: _rest,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: deco('Rest between sets', suffix: 'sec'),
                validator: (v) => _range(v, 0, 900),
              ),
              const SizedBox(height: Gap.xl),
              FilledButton(onPressed: _submit, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
