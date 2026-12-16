import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import 'exercise_browser.dart';
import 'exercise_form_screen.dart';

class ExerciseLibraryScreen extends StatelessWidget {
  const ExerciseLibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exercise library')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showExerciseForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Custom exercise'),
      ),
      body: ExerciseBrowser(
        onSelected: (d) => context.push(Routes.exercise(d.exercise.id)),
      ),
    );
  }
}

/// Full-screen exercise picker. Returns the selected exercise id.
Future<int?> pickExercise(
  BuildContext context, {
  Set<int> alreadyAdded = const {},
}) {
  return Navigator.of(context, rootNavigator: true).push<int>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => Scaffold(
        appBar: AppBar(
          title: const Text('Add exercise'),
          actions: [
            TextButton.icon(
              onPressed: () async {
                final id = await showExerciseForm(ctx);
                if (id != null && ctx.mounted) Navigator.pop(ctx, id);
              },
              icon: const Icon(Icons.add),
              label: const Text('New'),
            ),
          ],
        ),
        body: ExerciseBrowser(
          trailingIcon: Icons.add_circle_outline,
          excludeIds: alreadyAdded,
          onSelected: (d) => Navigator.pop(ctx, d.exercise.id),
        ),
      ),
    ),
  );
}
