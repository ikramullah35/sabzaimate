import 'package:material_ui/material_ui.dart';

/// Central colour palette for the SabziMate brand.
///
/// Keeping every colour here makes it easy to re-skin the app later and
/// guarantees that every screen stays visually consistent.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF16834A);
  static const Color primaryDark = Color(0xFF0E6237);
  static const Color primaryDeep = Color(0xFF0A4A2A);
  static const Color lightGreen = Color(0xFFEAF6EE);
  static const Color background = Color(0xFFF7F9F7);
  static const Color white = Color(0xFFFFFFFF);

  // Text
  static const Color darkText = Color(0xFF202B25);
  static const Color mutedText = Color(0xFF6B7A71);
  static const Color faintText = Color(0xFF93A29A);

  // Surfaces & lines
  static const Color border = Color(0xFFDCE6DE);
  static const Color softBorder = Color(0xFFE8EFE9);

  // Feedback
  static const Color error = Color(0xFFD94A4A);
  static const Color errorSurface = Color(0xFFFDECEC);
  static const Color success = Color(0xFF16834A);
  static const Color successSurface = Color(0xFFEAF6EE);

  // Illustration accents (vegetables)
  static const Color tomato = Color(0xFFE4572E);
  static const Color carrot = Color(0xFFF28C28);
  static const Color eggplant = Color(0xFF7D5BA6);
  static const Color amber = Color(0xFFF4C95D);
  static const Color leaf = Color(0xFF2FA05B);
  static const Color leafLight = Color(0xFF9BE3B5);
  static const Color crate = Color(0xFFE7C9A0);
  static const Color crateLine = Color(0xFFC9A574);
  static const Color demoSurface = Color(0xFFFFF7E6);
  static const Color demoBorder = Color(0xFFF0D9A6);
  static const Color demoText = Color(0xFF8A6116);

  static Color primaryShadow([double alpha = 0.28]) =>
      primary.withValues(alpha: alpha);
}

