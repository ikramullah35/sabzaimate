import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

abstract final class AppTheme {
  /// Urdu glyphs come from this bundled font; Latin text is unaffected.
  static const List<String> _urduFont = ['NotoNaskhArabic'];

  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    final Color bg = dark ? const Color(0xFF0F1712) : const Color(0xFFF7F9F7);
    final Color surface = dark ? const Color(0xFF17211A) : AppColors.white;
    final Color surface2 = dark ? const Color(0xFF1D2A22) : AppColors.lightGreen;
    final Color text = dark ? const Color(0xFFF1F6F3) : AppColors.darkText;
    final Color muted = dark ? const Color(0xFFA7B6AE) : AppColors.mutedText;
    final Color border = dark ? const Color(0xFF2A3A31) : AppColors.border;

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.primaryDark,
      surface: surface,
      onSurface: text,
      error: AppColors.error,
      outline: border,
      outlineVariant: dark ? const Color(0xFF233128) : AppColors.softBorder,
      surfaceContainerHighest: surface2,
    );

    final ThemeData base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness, fontFamilyFallback: _urduFont);
    // Letter spacing is left at zero because it breaks joined Urdu letters.
    final TextTheme tt = base.textTheme.apply(bodyColor: text, displayColor: text).copyWith(
      displaySmall: TextStyle(fontFamilyFallback: _urduFont, fontSize: 32, height: 1.15, fontWeight: FontWeight.w800, color: text),
      headlineMedium: TextStyle(fontFamilyFallback: _urduFont, fontSize: 28, height: 1.2, fontWeight: FontWeight.w800, color: text),
      headlineSmall: TextStyle(fontFamilyFallback: _urduFont, fontSize: 22, height: 1.25, fontWeight: FontWeight.w700, color: text),
      titleLarge: TextStyle(fontFamilyFallback: _urduFont, fontSize: 18, height: 1.3, fontWeight: FontWeight.w700, color: text),
      titleMedium: TextStyle(fontFamilyFallback: _urduFont, fontSize: 16, height: 1.35, fontWeight: FontWeight.w600, color: text),
      bodyMedium: TextStyle(fontFamilyFallback: _urduFont, fontSize: 14, height: 1.5, color: muted),
      bodySmall: TextStyle(fontFamilyFallback: _urduFont, fontSize: 12.5, height: 1.45, color: muted),
      labelLarge: const TextStyle(fontFamilyFallback: _urduFont, fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
    );

    OutlineInputBorder borderStyle(Color c, [double w = 1.2]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      textTheme: tt,
      cardColor: surface,
      dividerColor: scheme.outlineVariant,
      appBarTheme: AppBarTheme(backgroundColor: surface, foregroundColor: text, elevation: 0, surfaceTintColor: Colors.transparent),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: dark ? const Color(0xFF121B16) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(fontFamilyFallback: _urduFont, color: dark ? const Color(0xFF7F8E86) : AppColors.faintText, fontSize: 14.5),
        labelStyle: TextStyle(fontFamilyFallback: _urduFont, color: muted),
        border: borderStyle(border),
        enabledBorder: borderStyle(border),
        focusedBorder: borderStyle(AppColors.primary, 1.7),
        errorBorder: borderStyle(AppColors.error, 1.4),
        focusedErrorBorder: borderStyle(AppColors.error, 1.7),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontFamilyFallback: _urduFont, fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          foregroundColor: text,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontFamilyFallback: _urduFont, fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: dark ? const Color(0xFF24332A) : AppColors.softBorder)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamilyFallback: _urduFont, fontSize: 12, fontWeight: FontWeight.w600, color: text)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: dark ? const Color(0xFF223129) : AppColors.darkText, contentTextStyle: const TextStyle(fontFamilyFallback: _urduFont, color: Colors.white), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      dialogTheme: DialogThemeData(backgroundColor: surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: surface, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
      listTileTheme: ListTileThemeData(iconColor: AppColors.primary, textColor: text),
      switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null), trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : null)),
    );
  }
}



