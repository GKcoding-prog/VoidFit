import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/reminders/data/reminder_sync.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class VoidFitApp extends ConsumerWidget {
  const VoidFitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps scheduled reminders in step with settings, plan and challenge.
    ref.watch(reminderSyncProvider);
    return MaterialApp.router(
      title: 'VOIDFIT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
