import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'date_utils.dart';

/// Time until the next local midnight, plus a small margin so the timer never
/// fires a hair before the date actually changes.
Duration untilNextMidnight(DateTime now) =>
    now.startOfNextDay.difference(now) + const Duration(seconds: 1);

/// The current local calendar day. Emits a new value when the date changes —
/// at midnight while the app is open, and when the app returns to the
/// foreground after the date moved on (timers can be suspended in the
/// background). Anything that depends on "today" watches this.
class CurrentDay extends Notifier<DateTime> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  DateTime build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      _timer?.cancel();
      WidgetsBinding.instance.removeObserver(this);
    });
    final now = ref.read(wallClockProvider)();
    _schedule(now);
    return now.startOfDay;
  }

  void _schedule(DateTime now) {
    _timer?.cancel();
    _timer = Timer(untilNextMidnight(now), _refresh);
  }

  void _refresh() {
    final now = ref.read(wallClockProvider)();
    if (!now.startOfDay.isSameDay(state)) state = now.startOfDay;
    _schedule(now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }
}

/// The real wall clock. Overridden in tests to simulate the date changing.
final wallClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final currentDayProvider = NotifierProvider<CurrentDay, DateTime>(
  CurrentDay.new,
);
