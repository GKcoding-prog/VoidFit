import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/parsing.dart';
import '../../data/session_repository.dart';
import '../../domain/session_models.dart';
import 'rest_timer.dart';

/// Compact description of a set, e.g. "8", "+5 kg × 6", "−20 kg × 10", "45s".
String describeSet(ExerciseSet s, LoadMode mode, {required bool duration}) {
  final amount = duration
      ? (s.durationSeconds == null ? '–' : formatSeconds(s.durationSeconds!))
      : (s.repetitions?.toString() ?? '–');
  final load = loadOf(s, mode);
  if (load <= 0) return amount;
  final sign = mode == LoadMode.assisted ? '−' : '+';
  return '$sign${formatNumber(load)} × $amount';
}

/// Fixed column widths shared by the header and every set row.
abstract final class SetColumns {
  static const double set = 44;
  static const double check = 52;
  static const int previousFlex = 5;
  static const int loadFlex = 4;
  static const int amountFlex = 4;
}

class SetRow extends ConsumerStatefulWidget {
  const SetRow({
    super.key,
    required this.set,
    required this.exercise,
    required this.previous,
  });

  final ExerciseSet set;
  final LoggedExercise exercise;
  final ExerciseSet? previous;

  @override
  ConsumerState<SetRow> createState() => _SetRowState();
}

class _SetRowState extends ConsumerState<SetRow> {
  late final TextEditingController _load;
  late final TextEditingController _amount;
  final _loadFocus = FocusNode();
  final _amountFocus = FocusNode();

  ExerciseSet get _set => widget.set;
  LoadMode get _mode => widget.exercise.loadMode;
  bool get _isDuration => widget.exercise.isDuration;

  int? _amountOf(ExerciseSet s) =>
      _isDuration ? s.durationSeconds : s.repetitions;

  String _loadText(ExerciseSet s) {
    final v = loadOf(s, _mode);
    return v == 0 ? '' : formatNumber(v, maxDecimals: 2);
  }

  @override
  void initState() {
    super.initState();
    _load = TextEditingController(text: _loadText(_set));
    _amount = TextEditingController(text: _amountOf(_set)?.toString() ?? '');
  }

  @override
  void didUpdateWidget(SetRow old) {
    super.didUpdateWidget(old);
    // Sync external changes (e.g. load mode switch) without fighting typing.
    if (!_loadFocus.hasFocus &&
        parseDecimal(_load.text) != _nonZero(loadOf(_set, _mode))) {
      _load.text = _loadText(_set);
    }
    if (!_amountFocus.hasFocus &&
        int.tryParse(_amount.text) != _amountOf(_set)) {
      _amount.text = _amountOf(_set)?.toString() ?? '';
    }
  }

  double? _nonZero(double v) => v == 0 ? null : v;

  @override
  void dispose() {
    _load.dispose();
    _amount.dispose();
    _loadFocus.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  SessionRepository get _repo => ref.read(sessionRepositoryProvider);

  void _saveLoad(String v) {
    final kg = parseDecimal(v) ?? 0;
    if (kg < 0 || kg > 500) return;
    _repo.updateSetLoad(_set.id, _mode, kg);
  }

  void _saveAmount(String v) {
    final n = int.tryParse(v);
    final value = Value(n);
    _repo.updateSet(
      _set.id,
      _isDuration
          ? ExerciseSetsCompanion(durationSeconds: value)
          : ExerciseSetsCompanion(repetitions: value),
    );
  }

  Future<void> _toggleCompleted() async {
    final completing = !_set.completed;
    if (completing) {
      var amount = int.tryParse(_amount.text);
      // Accept the previous performance as the value when left blank.
      if (amount == null && widget.previous != null) {
        amount = _amountOf(widget.previous!);
        if (amount != null) {
          _amount.text = '$amount';
          _saveAmount('$amount');
        }
      }
      if (amount == null || amount <= 0) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                _isDuration ? 'Enter the hold time first' : 'Enter reps first',
              ),
            ),
          );
        return;
      }
      FocusScope.of(context).unfocus();
      unawaited(HapticFeedback.lightImpact());
      ref.read(restTimerProvider.notifier).start(widget.exercise.restSeconds);
    }
    await _repo.updateSet(
      _set.id,
      ExerciseSetsCompanion(completed: Value(completing)),
    );
  }

  Future<void> _showOptions() async {
    final action = await showModalBottomSheet<_SetAction>(
      context: context,
      builder: (_) => _SetOptionsSheet(set: _set),
    );
    if (action == null) return;
    switch (action) {
      case _SetDifficulty(:final rpe):
        await _repo.updateSet(
          _set.id,
          ExerciseSetsCompanion(difficulty: Value(rpe)),
        );
      case _DeleteSet():
        await _repo.deleteSet(_set.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final done = _set.completed;
    final prev = widget.previous;
    return Dismissible(
      key: ValueKey('dismiss-${_set.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: Gap.lg),
        color: AppColors.error.withValues(alpha: 0.2),
        child: const Icon(Icons.delete_outline, color: AppColors.error),
      ),
      onDismissed: (_) => _repo.deleteSet(_set.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        color: done
            ? AppColors.success.withValues(alpha: 0.08)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: SetColumns.set,
              child: Semantics(
                button: true,
                label: 'Set ${_set.setNumber} options',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _showOptions,
                  child: SizedBox(
                    height: 48,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('${_set.setNumber}', style: text.titleSmall),
                        if (_set.difficulty != null)
                          Text(
                            'RPE ${_set.difficulty}',
                            style: text.labelSmall!.copyWith(
                              fontSize: 9,
                              letterSpacing: 0,
                              color: AppColors.warning,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: SetColumns.previousFlex,
              child: Text(
                prev == null
                    ? '—'
                    : describeSet(prev, _mode, duration: _isDuration),
                style: text.bodySmall!.copyWith(fontFeatures: AppFonts.tabular),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: SetColumns.loadFlex,
              child: _mode == LoadMode.bodyweight
                  ? Text(
                      'BW',
                      style: text.bodySmall,
                      textAlign: TextAlign.center,
                    )
                  : _NumberField(
                      controller: _load,
                      focusNode: _loadFocus,
                      decimal: true,
                      hint: '0',
                      semanticLabel: _mode == LoadMode.assisted
                          ? 'Assistance kilograms'
                          : 'Added kilograms',
                      onChanged: _saveLoad,
                    ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: SetColumns.amountFlex,
              child: _NumberField(
                controller: _amount,
                focusNode: _amountFocus,
                hint: prev == null
                    ? (_isDuration ? 'sec' : 'reps')
                    : '${_amountOf(prev) ?? ''}',
                semanticLabel: _isDuration ? 'Seconds' : 'Repetitions',
                onChanged: _saveAmount,
              ),
            ),
            SizedBox(
              width: SetColumns.check,
              child: IconButton(
                tooltip: done ? 'Mark set incomplete' : 'Complete set',
                onPressed: _toggleCompleted,
                icon: Icon(
                  done ? Icons.check_circle : Icons.check_circle_outline,
                  color: done ? AppColors.success : AppColors.textTertiary,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.semanticLabel,
    this.decimal = false,
    this.hint,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final String semanticLabel;
  final bool decimal;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: semanticLabel,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        style: text.titleSmall!.copyWith(fontFeatures: AppFonts.tabular),
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
          ),
          LengthLimitingTextInputFormatter(decimal ? 6 : 4),
        ],
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 10,
          ),
          fillColor: AppColors.surfaceElevated,
        ),
        onChanged: onChanged,
      ),
    );
  }
}

sealed class _SetAction {
  const _SetAction();
}

class _SetDifficulty extends _SetAction {
  const _SetDifficulty(this.rpe);
  final int? rpe;
}

class _DeleteSet extends _SetAction {
  const _DeleteSet();
}

class _SetOptionsSheet extends StatelessWidget {
  const _SetOptionsSheet({required this.set});
  final ExerciseSet set;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Set ${set.setNumber}', style: text.titleLarge),
            const SizedBox(height: Gap.md),
            Text('DIFFICULTY (RPE)', style: text.labelSmall),
            const SizedBox(height: 4),
            Text(
              '10 = no reps left in reserve, 8 = about two left.',
              style: text.bodySmall,
            ),
            const SizedBox(height: Gap.sm),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (var rpe = 5; rpe <= 10; rpe++)
                  ChoiceChip(
                    label: Text('$rpe'),
                    selected: set.difficulty == rpe,
                    showCheckmark: false,
                    onSelected: (_) => Navigator.pop(
                      context,
                      _SetDifficulty(set.difficulty == rpe ? null : rpe),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Gap.lg),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => Navigator.pop(context, const _DeleteSet()),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete set'),
            ),
          ],
        ),
      ),
    );
  }
}
