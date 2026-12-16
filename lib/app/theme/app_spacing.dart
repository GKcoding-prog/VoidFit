import 'package:material_ui/material_ui.dart';

/// 4-pt spacing scale and shared radii.
abstract final class Gap {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal page padding.
  static const double page = 20;
}

abstract final class Radii {
  static const double card = 20;
  static const double control = 14;
  static const double pill = 999;

  static final cardBorder = BorderRadius.circular(card);
  static final controlBorder = BorderRadius.circular(control);
}
