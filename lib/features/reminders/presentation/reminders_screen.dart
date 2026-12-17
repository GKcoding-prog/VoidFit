import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/vf_card.dart';
import '../data/reminder_scheduler.dart';
import '../data/reminder_settings_store.dart';
import '../domain/reminder_settings.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheduler = ref.watch(reminderSchedulerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: AsyncValueView(
        value: ref.watch(reminderSettingsProvider),
        data: (s) => ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.sm,
            Gap.page,
            Gap.xxl,
          ),
          children: [
            if (!scheduler.isSupported)
              const VfCard(
                child: Text(
                  'Reminders need the mobile app. They are not available in '
                  'the web version.',
                ),
              )
            else ...[
              Text(
                'Reminders are local notifications from this device. Nothing '
                'leaves your phone.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Gap.lg),
              _WorkoutTile(settings: s),
              const SizedBox(height: Gap.sm),
              _WaterTile(settings: s),
              const SizedBox(height: Gap.sm),
              _WeighInTile(settings: s),
              const SizedBox(height: Gap.sm),
              _CheckInTile(settings: s),
              const SizedBox(height: Gap.lg),
              if (s.anyEnabled)
                OutlinedButton.icon(
                  onPressed: () => scheduler.showTest(),
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Send a test notification'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Turns a reminder on or off. Turning on asks for notification permission
/// first; if it is refused the reminder stays off and the user is told why.
Future<void> _toggle(
  BuildContext context,
  WidgetRef ref,
  ReminderSettings current,
  bool on,
  ReminderSettings Function(ReminderSettings) change,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final notifier = ref.read(reminderSettingsProvider.notifier);
  if (on) {
    final scheduler = ref.read(reminderSchedulerProvider);
    final granted =
        await scheduler.hasPermission() || await scheduler.requestPermission();
    if (!granted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are blocked. Allow them for VOIDFIT in your '
            'system settings to use reminders.',
          ),
        ),
      );
      return;
    }
  }
  await notifier.save(change(current));
}

Future<ReminderTime?> _pickTime(
  BuildContext context,
  ReminderTime initial,
) async {
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
  );
  return t == null ? null : ReminderTime(t.hour, t.minute);
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onChanged,
    required this.children,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return VfCard(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: Column(
        children: [
          SwitchListTile(
            value: enabled,
            onChanged: onChanged,
            title: Text(title),
            subtitle: Text(subtitle),
          ),
          if (enabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.time,
    required this.onPick,
  });

  final String label;
  final ReminderTime time;
  final ValueChanged<ReminderTime> onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        OutlinedButton(
          onPressed: () async {
            final t = await _pickTime(context, time);
            if (t != null) onPick(t);
          },
          child: Text(time.label),
        ),
      ],
    );
  }
}

class _WeekdayRow extends StatelessWidget {
  const _WeekdayRow({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Text('Day')),
        DropdownButton<int>(
          value: value,
          items: [
            for (var d = 1; d <= 7; d++)
              DropdownMenuItem(value: d, child: Text(weekdayName(d))),
          ],
          onChanged: (d) {
            if (d != null) onChanged(d);
          },
        ),
      ],
    );
  }
}

class _WorkoutTile extends ConsumerWidget {
  const _WorkoutTile({required this.settings});
  final ReminderSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(reminderSettingsProvider.notifier);
    return _ReminderCard(
      title: 'Workout days',
      subtitle: 'On each day your plan has a workout',
      enabled: settings.workoutEnabled,
      onChanged: (on) => _toggle(
        context,
        ref,
        settings,
        on,
        (s) => s.copyWith(workoutEnabled: on),
      ),
      children: [
        _TimeRow(
          label: 'Time',
          time: settings.workoutTime,
          onPick: (t) => n.save(settings.copyWith(workoutTime: t)),
        ),
      ],
    );
  }
}

class _WaterTile extends ConsumerWidget {
  const _WaterTile({required this.settings});
  final ReminderSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(reminderSettingsProvider.notifier);
    String hour(int h) => '${h.toString().padLeft(2, '0')}:00';
    return _ReminderCard(
      title: 'Water',
      subtitle:
          'Every ${settings.waterIntervalHours} h, '
          '${hour(settings.waterStartHour)}–${hour(settings.waterEndHour)}',
      enabled: settings.waterEnabled,
      onChanged: (on) => _toggle(
        context,
        ref,
        settings,
        on,
        (s) => s.copyWith(waterEnabled: on),
      ),
      children: [
        Row(
          children: [
            const Expanded(child: Text('From')),
            DropdownButton<int>(
              value: settings.waterStartHour,
              items: [
                for (var h = 0; h <= settings.waterEndHour; h++)
                  DropdownMenuItem(value: h, child: Text(hour(h))),
              ],
              onChanged: (h) {
                if (h != null) n.save(settings.copyWith(waterStartHour: h));
              },
            ),
          ],
        ),
        Row(
          children: [
            const Expanded(child: Text('Until')),
            DropdownButton<int>(
              value: settings.waterEndHour,
              items: [
                for (var h = settings.waterStartHour; h <= 23; h++)
                  DropdownMenuItem(value: h, child: Text(hour(h))),
              ],
              onChanged: (h) {
                if (h != null) n.save(settings.copyWith(waterEndHour: h));
              },
            ),
          ],
        ),
        Row(
          children: [
            const Expanded(child: Text('Every')),
            DropdownButton<int>(
              value: settings.waterIntervalHours,
              items: [
                for (final h in const [1, 2, 3, 4, 6])
                  DropdownMenuItem(
                    value: h,
                    child: Text(h == 1 ? '1 hour' : '$h hours'),
                  ),
              ],
              onChanged: (h) {
                if (h != null) n.save(settings.copyWith(waterIntervalHours: h));
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _WeighInTile extends ConsumerWidget {
  const _WeighInTile({required this.settings});
  final ReminderSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(reminderSettingsProvider.notifier);
    return _ReminderCard(
      title: 'Weigh-in',
      subtitle:
          'Weekly, ${weekdayName(settings.weighInWeekday)} at '
          '${settings.weighInTime.label}',
      enabled: settings.weighInEnabled,
      onChanged: (on) => _toggle(
        context,
        ref,
        settings,
        on,
        (s) => s.copyWith(weighInEnabled: on),
      ),
      children: [
        _WeekdayRow(
          value: settings.weighInWeekday,
          onChanged: (d) => n.save(settings.copyWith(weighInWeekday: d)),
        ),
        _TimeRow(
          label: 'Time',
          time: settings.weighInTime,
          onPick: (t) => n.save(settings.copyWith(weighInTime: t)),
        ),
      ],
    );
  }
}

class _CheckInTile extends ConsumerWidget {
  const _CheckInTile({required this.settings});
  final ReminderSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(reminderSettingsProvider.notifier);
    return _ReminderCard(
      title: 'Weekly check-in',
      subtitle:
          'During a challenge, ${weekdayName(settings.checkInWeekday)} at '
          '${settings.checkInTime.label}',
      enabled: settings.checkInEnabled,
      onChanged: (on) => _toggle(
        context,
        ref,
        settings,
        on,
        (s) => s.copyWith(checkInEnabled: on),
      ),
      children: [
        _WeekdayRow(
          value: settings.checkInWeekday,
          onChanged: (d) => n.save(settings.copyWith(checkInWeekday: d)),
        ),
        _TimeRow(
          label: 'Time',
          time: settings.checkInTime,
          onPick: (t) => n.save(settings.copyWith(checkInTime: t)),
        ),
      ],
    );
  }
}
