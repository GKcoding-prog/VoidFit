import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../data/exercise_repository.dart';

Future<void> showExerciseDetailSheet(BuildContext context, ExerciseDetails d) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      builder: (context, controller) => _ExerciseDetail(d, controller),
    ),
  );
}

class _ExerciseDetail extends StatelessWidget {
  const _ExerciseDetail(this.details, this.controller);
  final ExerciseDetails details;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final e = details.exercise;
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xxl),
      children: [
        Text(e.name, style: text.headlineSmall),
        const SizedBox(height: Gap.sm),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            _Tag(e.category.label),
            _Tag(e.difficulty.label),
            _Tag(e.equipment.label),
            _Tag('Tracks ${e.trackingType.label.toLowerCase()}'),
          ],
        ),
        const SizedBox(height: Gap.xl),
        Text('PRIMARY MUSCLE', style: text.labelSmall),
        const SizedBox(height: 4),
        Text(e.primaryMuscle.label, style: text.titleMedium),
        if (details.secondaryMuscles.isNotEmpty) ...[
          const SizedBox(height: Gap.lg),
          Text('SECONDARY MUSCLES', style: text.labelSmall),
          const SizedBox(height: 4),
          Text(
            details.secondaryMuscles.map((m) => m.label).join(', '),
            style: text.bodyMedium,
          ),
        ],
        const SizedBox(height: Gap.xl),
        Text('HOW TO PERFORM', style: text.labelSmall),
        const SizedBox(height: 4),
        Text(
          e.instructions.isEmpty ? 'No instructions added.' : e.instructions,
          style: text.bodyMedium!.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium),
    );
  }
}
