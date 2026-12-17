import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/exercises/presentation/exercise_detail_screen.dart';
import '../features/exercises/presentation/exercise_library_screen.dart';
import '../features/nutrition/presentation/nutrition_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/progress/presentation/progress_screen.dart';
import '../features/reminders/presentation/reminders_screen.dart';
import '../features/workouts/presentation/active/active_workout_screen.dart';
import '../features/workouts/presentation/analytics_screen.dart';
import '../features/workouts/presentation/history/history_screen.dart';
import '../features/workouts/presentation/history/session_detail_screen.dart';
import '../features/workouts/presentation/planner/day_planner_screen.dart';
import '../features/workouts/presentation/planner/weekly_planner_screen.dart';
import '../features/workouts/presentation/plans/day_editor_screen.dart';
import '../features/workouts/presentation/plans/plan_editor_screen.dart';
import '../features/workouts/presentation/records_screen.dart';
import '../features/workouts/presentation/train_screen.dart';
import 'shell/app_shell.dart';

abstract final class Routes {
  static const home = '/';
  static const train = '/train';
  static const progress = '/progress';
  static const nutrition = '/nutrition';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const reminders = '/profile/reminders';
  static const workout = '/workout';
  static const history = '/train/history';
  static const records = '/train/records';
  static const analytics = '/train/analytics';
  static const planner = '/train/week';
  static String plannerDay(int weekday) => '/train/week/$weekday';
  static const exercises = '/train/exercises';
  static String plan(int id) => '/train/plan/$id';
  static String planDay(int planId, int dayId) =>
      '/train/plan/$planId/day/$dayId';
  static String session(int id) => '/train/history/$id';
  static String exercise(int id) => '/train/exercise/$id';
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.home,
    routes: [
      GoRoute(
        path: Routes.workout,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ActiveWorkoutScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.train,
                builder: (context, state) => const TrainScreen(),
                routes: [
                  GoRoute(
                    path: 'exercises',
                    builder: (context, state) => const ExerciseLibraryScreen(),
                  ),
                  GoRoute(
                    path: 'plan/:id',
                    builder: (context, state) => PlanEditorScreen(
                      planId: int.parse(state.pathParameters['id']!),
                    ),
                    routes: [
                      GoRoute(
                        path: 'day/:dayId',
                        builder: (context, state) => DayEditorScreen(
                          planId: int.parse(state.pathParameters['id']!),
                          dayId: int.parse(state.pathParameters['dayId']!),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'history',
                    builder: (context, state) => const HistoryScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => SessionDetailScreen(
                          sessionId: int.parse(state.pathParameters['id']!),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'week',
                    builder: (context, state) => const WeeklyPlannerScreen(),
                    routes: [
                      GoRoute(
                        path: ':weekday',
                        builder: (context, state) => DayPlannerScreen(
                          weekday: int.parse(state.pathParameters['weekday']!),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'analytics',
                    builder: (context, state) => const AnalyticsScreen(),
                  ),
                  GoRoute(
                    path: 'records',
                    builder: (context, state) => const RecordsScreen(),
                  ),
                  GoRoute(
                    path: 'exercise/:id',
                    builder: (context, state) => ExerciseDetailScreen(
                      exerciseId: int.parse(state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.progress,
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.nutrition,
                builder: (context, state) => const NutritionScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: _rootKey,
                    builder: (context, state) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'reminders',
                    parentNavigatorKey: _rootKey,
                    builder: (context, state) => const RemindersScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
