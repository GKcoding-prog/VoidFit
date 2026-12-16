import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_providers.dart';

/// A running rest period, defined by its end time so it stays correct while
/// the app is backgrounded.
class RestTimerState {
  const RestTimerState({required this.endsAt, required this.totalSeconds});

  final DateTime endsAt;
  final int totalSeconds;

  int remainingSeconds(DateTime now) {
    final ms = endsAt.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }
}

class RestTimerController extends Notifier<RestTimerState?> {
  @override
  RestTimerState? build() => null;

  DateTime get _now => ref.read(clockProvider)();

  void start(int seconds) {
    if (seconds <= 0) return;
    state = RestTimerState(
      endsAt: _now.add(Duration(seconds: seconds)),
      totalSeconds: seconds,
    );
  }

  /// Adds (or with a negative value, removes) time. Stops at zero.
  void adjust(int seconds) {
    final s = state;
    if (s == null) return;
    final endsAt = s.endsAt.add(Duration(seconds: seconds));
    if (!endsAt.isAfter(_now)) {
      state = null;
      return;
    }
    state = RestTimerState(
      endsAt: endsAt,
      totalSeconds: (s.totalSeconds + seconds).clamp(1, 3600),
    );
  }

  void stop() => state = null;
}

final restTimerProvider =
    NotifierProvider<RestTimerController, RestTimerState?>(
      RestTimerController.new,
    );
