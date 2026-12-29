import 'package:flutter/material.dart';

/// The app's palette. Blue is for actions and selection only; amber is
/// reserved for coins. Everything else is ink on white.
class AppColors {
  static const Color primaryColor = Color(0xFF2A5FA5);
  static const Color primarySoft = Color(0xFFEAF1FA);

  /// Brand orange, for small highlights. Too light for text: use [coin].
  static const Color accentColor = Color(0xFFF9BA73);

  static const Color backgroundColor = Color(0xFFF5F6F8);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE2E6EB);
  static const Color fieldBorder = Color(0xFFC9D0D8);

  static const Color textColor = Color(0xFF17212E);
  static const Color textMuted = Color(0xFF5A6675);
  static const Color textFaint = Color(0xFF7A8594);

  static const Color coin = Color(0xFF8A4B08);
  static const Color coinSoft = Color(0xFFFFF3E2);
  static const Color success = Color(0xFF1C7A4A);
  static const Color successSoft = Color(0xFFE7F5ED);
  static const Color danger = Color(0xFFBA2F26);
  static const Color dangerSoft = Color(0xFFFCECEA);
}

/// Spacing steps, in multiples of four.
class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Side margin of every page.
  static const double page = 16;

  /// Content stops growing past this on tablets.
  static const double maxWidth = 640;
}

class AppRadius {
  static const double control = 10;
  static const double card = 12;
  static const double sheet = 20;
}
