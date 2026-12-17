/// A wall-clock time of day.
class ReminderTime {
  const ReminderTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  final int hour;
  final int minute;

  String get label =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is ReminderTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}

/// What the user wants to be reminded about. Everything is off by default —
/// nothing is scheduled (or asked of the OS) until the user opts in.
class ReminderSettings {
  const ReminderSettings({
    this.workoutEnabled = false,
    this.workoutTime = const ReminderTime(18, 0),
    this.waterEnabled = false,
    this.waterStartHour = 9,
    this.waterEndHour = 21,
    this.waterIntervalHours = 3,
    this.weighInEnabled = false,
    this.weighInWeekday = DateTime.monday,
    this.weighInTime = const ReminderTime(8, 0),
    this.checkInEnabled = false,
    this.checkInWeekday = DateTime.sunday,
    this.checkInTime = const ReminderTime(19, 0),
  });

  final bool workoutEnabled;
  final ReminderTime workoutTime;

  final bool waterEnabled;

  /// Water reminders run from [waterStartHour] to [waterEndHour] inclusive,
  /// every [waterIntervalHours].
  final int waterStartHour;
  final int waterEndHour;
  final int waterIntervalHours;

  final bool weighInEnabled;

  /// ISO weekday, 1 = Monday.
  final int weighInWeekday;
  final ReminderTime weighInTime;

  final bool checkInEnabled;
  final int checkInWeekday;
  final ReminderTime checkInTime;

  bool get anyEnabled =>
      workoutEnabled || waterEnabled || weighInEnabled || checkInEnabled;

  ReminderSettings copyWith({
    bool? workoutEnabled,
    ReminderTime? workoutTime,
    bool? waterEnabled,
    int? waterStartHour,
    int? waterEndHour,
    int? waterIntervalHours,
    bool? weighInEnabled,
    int? weighInWeekday,
    ReminderTime? weighInTime,
    bool? checkInEnabled,
    int? checkInWeekday,
    ReminderTime? checkInTime,
  }) => ReminderSettings(
    workoutEnabled: workoutEnabled ?? this.workoutEnabled,
    workoutTime: workoutTime ?? this.workoutTime,
    waterEnabled: waterEnabled ?? this.waterEnabled,
    waterStartHour: waterStartHour ?? this.waterStartHour,
    waterEndHour: waterEndHour ?? this.waterEndHour,
    waterIntervalHours: waterIntervalHours ?? this.waterIntervalHours,
    weighInEnabled: weighInEnabled ?? this.weighInEnabled,
    weighInWeekday: weighInWeekday ?? this.weighInWeekday,
    weighInTime: weighInTime ?? this.weighInTime,
    checkInEnabled: checkInEnabled ?? this.checkInEnabled,
    checkInWeekday: checkInWeekday ?? this.checkInWeekday,
    checkInTime: checkInTime ?? this.checkInTime,
  );

  Map<String, Object> toJson() => {
    'workoutEnabled': workoutEnabled,
    'workoutTime': [workoutTime.hour, workoutTime.minute],
    'waterEnabled': waterEnabled,
    'waterStartHour': waterStartHour,
    'waterEndHour': waterEndHour,
    'waterIntervalHours': waterIntervalHours,
    'weighInEnabled': weighInEnabled,
    'weighInWeekday': weighInWeekday,
    'weighInTime': [weighInTime.hour, weighInTime.minute],
    'checkInEnabled': checkInEnabled,
    'checkInWeekday': checkInWeekday,
    'checkInTime': [checkInTime.hour, checkInTime.minute],
  };

  /// Tolerant of missing or malformed values: anything unreadable falls back
  /// to its default, so a corrupt preference never blocks the app.
  factory ReminderSettings.fromJson(Map<String, Object?> json) {
    const d = ReminderSettings();
    bool b(String k, bool def) => json[k] is bool ? json[k]! as bool : def;
    int i(String k, int def, int min, int max) {
      final v = json[k];
      return v is int && v >= min && v <= max ? v : def;
    }

    ReminderTime t(String k, ReminderTime def) {
      final v = json[k];
      if (v is List && v.length == 2 && v[0] is int && v[1] is int) {
        final h = v[0] as int;
        final m = v[1] as int;
        if (h >= 0 && h < 24 && m >= 0 && m < 60) return ReminderTime(h, m);
      }
      return def;
    }

    final start = i('waterStartHour', d.waterStartHour, 0, 23);
    final end = i('waterEndHour', d.waterEndHour, 0, 23);
    return ReminderSettings(
      workoutEnabled: b('workoutEnabled', d.workoutEnabled),
      workoutTime: t('workoutTime', d.workoutTime),
      waterEnabled: b('waterEnabled', d.waterEnabled),
      waterStartHour: end >= start ? start : d.waterStartHour,
      waterEndHour: end >= start ? end : d.waterEndHour,
      waterIntervalHours: i('waterIntervalHours', d.waterIntervalHours, 1, 12),
      weighInEnabled: b('weighInEnabled', d.weighInEnabled),
      weighInWeekday: i('weighInWeekday', d.weighInWeekday, 1, 7),
      weighInTime: t('weighInTime', d.weighInTime),
      checkInEnabled: b('checkInEnabled', d.checkInEnabled),
      checkInWeekday: i('checkInWeekday', d.checkInWeekday, 1, 7),
      checkInTime: t('checkInTime', d.checkInTime),
    );
  }
}
