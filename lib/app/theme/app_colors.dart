import 'package:material_ui/material_ui.dart';

/// VOIDFIT colour tokens.
abstract final class AppColors {
  static const background = Color(0xFF0B0B0E);
  static const backgroundSecondary = Color(0xFF111116);
  static const surface = Color(0xFF17171D);
  static const surfaceElevated = Color(0xFF202027);

  static const accent = Color(0xFFE53945);
  static const accentMuted = Color(0x33E53945); // 20% accent for tracks/fills

  static const textPrimary = Color(0xFFF5F5F5);
  static const textSecondary = Color(0xFFA1A1AA);
  static const textTertiary = Color(0xFF71717A);

  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);

  /// Restrained hairline for card borders and dividers.
  static const border = Color(0xFF26262E);

  /// Neutral track behind progress indicators.
  static const track = Color(0xFF2A2A32);

  /// Secondary data colour (water), distinct from the accent.
  static const info = Color(0xFF38BDF8);
}
