import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/enums.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../goals/data/goals_repository.dart';
import '../../profile/data/profile_repository.dart';
import '../../progress/data/body_metrics_repository.dart';
import '../../progress/domain/weight_trend.dart';
import '../../transformation/data/challenge_repository.dart';
import '../../transformation/domain/challenge_progress.dart';
import '../../workouts/data/workout_stats_repository.dart';
import '../../workouts/domain/personal_records.dart';
import '../../workouts/domain/session_models.dart';
import '../../workouts/domain/training_stats.dart';

class WeightOverview {
  const WeightOverview({
    required this.currentKg,
    required this.isFromProfileBaseline,
    required this.lastLoggedAt,
    required this.weeklyChange,
  });

  final double currentKg;

  /// True when no weigh-in exists and the profile starting weight is shown.
  final bool isFromProfileBaseline;
  final DateTime? lastLoggedAt;
  final WeeklyWeightChange? weeklyChange;
}

final weightOverviewProvider = Provider<AsyncValue<WeightOverview>>((ref) {
  final entries = ref.watch(weightEntriesProvider);
  final profile = ref.watch(profileProvider);
  final now = ref.watch(clockProvider)();
  if (entries.hasError) return AsyncError(entries.error!, entries.stackTrace!);
  if (profile.hasError) return AsyncError(profile.error!, profile.stackTrace!);
  final list = entries.value;
  final p = profile.value;
  if (list == null || p == null) return const AsyncLoading();
  if (list.isEmpty) {
    return AsyncData(
      WeightOverview(
        currentKg: p.startingWeightKg,
        isFromProfileBaseline: true,
        lastLoggedAt: null,
        weeklyChange: null,
      ),
    );
  }
  return AsyncData(
    WeightOverview(
      currentKg: list.last.weightKg,
      isFromProfileBaseline: false,
      lastLoggedAt: list.last.recordedAt,
      weeklyChange: weeklyWeightChange(list, now),
    ),
  );
});

final completedSessionTimesProvider = StreamProvider<List<DateTime>>(
  (ref) =>
      ref.watch(workoutStatsRepositoryProvider).watchCompletedSessionTimes(),
);

class TrainingOverview {
  const TrainingOverview({
    required this.sessionsThisWeek,
    required this.weeklyTarget,
    required this.streakDays,
    required this.totalSessions,
  });

  final int sessionsThisWeek;
  final int? weeklyTarget;
  final int streakDays;
  final int totalSessions;
}

final trainingOverviewProvider = Provider<AsyncValue<TrainingOverview>>((ref) {
  final times = ref.watch(completedSessionTimesProvider);
  final targets = ref.watch(activeTargetsProvider);
  final now = ref.watch(clockProvider)();
  return times.whenData((list) {
    final target = targets.value?[GoalType.weeklyWorkouts];
    return TrainingOverview(
      sessionsThisWeek: sessionsThisWeek(list, now),
      weeklyTarget: target?.round(),
      streakDays: trainingStreak(list, now),
      totalSessions: list.length,
    );
  });
});

final latestSessionProvider = StreamProvider<SessionSummary?>(
  (ref) =>
      ref.watch(workoutStatsRepositoryProvider).watchLatestCompletedSession(),
);

final _activeScheduleProvider = StreamProvider<List<ScheduledDay>>(
  (ref) => ref.watch(workoutStatsRepositoryProvider).watchActiveSchedule(),
);

final _completedTodayDayIdsProvider = StreamProvider<Set<int>>((ref) {
  final today = ref.watch(clockProvider)().startOfDay;
  return ref
      .watch(workoutStatsRepositoryProvider)
      .watchCompletedDayIdsSince(today);
});

final upcomingSessionProvider = Provider<AsyncValue<UpcomingSession?>>((ref) {
  final schedule = ref.watch(_activeScheduleProvider);
  final doneToday = ref.watch(_completedTodayDayIdsProvider).value ?? const {};
  final now = ref.watch(clockProvider)();
  return schedule.whenData(
    (days) => nextScheduledSession(days, now, completedTodayDayIds: doneToday),
  );
});

final _setPerformancesProvider = StreamProvider<List<SetPerformance>>(
  (ref) =>
      ref.watch(workoutStatsRepositoryProvider).watchCompletedSetPerformances(),
);

final recentRecordsProvider = Provider<AsyncValue<List<PersonalRecord>>>((ref) {
  return ref
      .watch(_setPerformancesProvider)
      .whenData((sets) => detectPersonalRecords(sets).take(3).toList());
});

final challengeProgressProvider = Provider<AsyncValue<ChallengeProgress?>>((
  ref,
) {
  final now = ref.watch(clockProvider)();
  return ref
      .watch(activeChallengeProvider)
      .whenData(
        (c) => c == null
            ? null
            : challengeProgress(
                start: c.startDate,
                weeks: c.durationWeeks,
                now: now,
              ),
      );
});
