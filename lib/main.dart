import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_flutter_guide/workout_flutter_guide.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Credit for the exercise illustrations (CC BY-SA 4.0) on the licences page.
  WorkoutGuide.registerLicenses();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProviderScope(child: VoidFitApp()));
}
