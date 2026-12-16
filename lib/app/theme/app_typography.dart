import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppFonts {
  static const heading = 'SpaceGrotesk';
  static const body = 'Inter';
  static const tabular = [FontFeature.tabularFigures()];
}

/// Text theme: Space Grotesk for display/headlines/titles, Inter for body
/// and labels.
TextTheme buildTextTheme() {
  const h = AppFonts.heading;
  const b = AppFonts.body;
  const primary = AppColors.textPrimary;
  const secondary = AppColors.textSecondary;
  return const TextTheme(
    displayLarge: TextStyle(
      fontFamily: h,
      fontSize: 48,
      fontWeight: FontWeight.w700,
      height: 1.05,
      letterSpacing: -1.5,
      color: primary,
    ),
    displayMedium: TextStyle(
      fontFamily: h,
      fontSize: 38,
      fontWeight: FontWeight.w700,
      height: 1.1,
      letterSpacing: -1,
      color: primary,
    ),
    displaySmall: TextStyle(
      fontFamily: h,
      fontSize: 30,
      fontWeight: FontWeight.w700,
      height: 1.1,
      letterSpacing: -0.5,
      color: primary,
    ),
    headlineMedium: TextStyle(
      fontFamily: h,
      fontSize: 26,
      fontWeight: FontWeight.w700,
      height: 1.15,
      letterSpacing: -0.5,
      color: primary,
    ),
    headlineSmall: TextStyle(
      fontFamily: h,
      fontSize: 22,
      fontWeight: FontWeight.w600,
      height: 1.2,
      color: primary,
    ),
    titleLarge: TextStyle(
      fontFamily: h,
      fontSize: 19,
      fontWeight: FontWeight.w600,
      height: 1.25,
      color: primary,
    ),
    titleMedium: TextStyle(
      fontFamily: h,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: primary,
    ),
    titleSmall: TextStyle(
      fontFamily: b,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: primary,
    ),
    bodyLarge: TextStyle(
      fontFamily: b,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: primary,
    ),
    bodyMedium: TextStyle(
      fontFamily: b,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: primary,
    ),
    bodySmall: TextStyle(
      fontFamily: b,
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.4,
      color: secondary,
    ),
    labelLarge: TextStyle(
      fontFamily: b,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      color: primary,
    ),
    labelMedium: TextStyle(
      fontFamily: b,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.4,
      color: secondary,
    ),
    labelSmall: TextStyle(
      fontFamily: b,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.1,
      color: secondary,
    ),
  );
}

extension StatTextStyles on TextTheme {
  /// Large statistic numerals with fixed-width digits.
  TextStyle get statLarge =>
      displaySmall!.copyWith(fontFeatures: AppFonts.tabular);
  TextStyle get statMedium =>
      headlineSmall!.copyWith(fontFeatures: AppFonts.tabular);
  TextStyle get statSmall =>
      titleMedium!.copyWith(fontFeatures: AppFonts.tabular);

  /// Uppercase overline used above sections and stats.
  TextStyle get overline => labelSmall!;
}
