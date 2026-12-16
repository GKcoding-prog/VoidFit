import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/section_header.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/latest_workout_card.dart';
import 'widgets/nutrition_today_card.dart';
import 'widgets/records_card.dart';
import 'widgets/training_week_card.dart';
import 'widgets/transformation_card.dart';
import 'widgets/upcoming_session_card.dart';
import 'widgets/weight_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.lg,
            Gap.page,
            Gap.xxl,
          ),
          children: const [
            DashboardHeader(),
            SizedBox(height: Gap.xl),
            TrainingWeekCard(),
            SizedBox(height: Gap.md),
            WeightCard(),
            SectionHeader('Training'),
            UpcomingSessionCard(),
            SizedBox(height: Gap.md),
            LatestWorkoutCard(),
            SizedBox(height: Gap.md),
            RecordsCard(),
            SectionHeader('Today'),
            NutritionTodayCard(),
            SectionHeader('Transformation'),
            TransformationCard(),
          ],
        ),
      ),
    );
  }
}
