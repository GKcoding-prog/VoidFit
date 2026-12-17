import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reminder_settings.dart';

const _key = 'reminder_settings_v1';

/// Reminder preferences, persisted on the device.
class ReminderSettingsNotifier extends AsyncNotifier<ReminderSettings> {
  @override
  Future<ReminderSettings> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const ReminderSettings();
    try {
      final json = jsonDecode(raw);
      if (json is Map<String, Object?>) return ReminderSettings.fromJson(json);
    } catch (_) {
      // Corrupt value: start from defaults.
    }
    return const ReminderSettings();
  }

  Future<void> save(ReminderSettings next) async {
    state = AsyncData(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(next.toJson()));
  }
}

final reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
      ReminderSettingsNotifier.new,
    );
