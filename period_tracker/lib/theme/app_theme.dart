import 'package:flutter/material.dart';

import '../services/cycle_store.dart';

/// Colour palette: warm rose + lavender, with mint and gold accents.
class AppColors {
  AppColors._();

  static const rose = Color(0xFFEF5B86); // period / primary
  static const roseDeep = Color(0xFFC93C68);
  static const blush = Color(0xFFFFDCE6);
  static const lavender = Color(0xFF9B8CFF); // follicular
  static const plum = Color(0xFFB36AD6); // luteal
  static const mint = Color(0xFF3CC7AE); // fertile
  static const gold = Color(0xFFFFB84D); // ovulation
  static const sky = Color(0xFF6FB7F5);

  static const cream = Color(0xFFFFF7F6);
  static const nightBg = Color(0xFF1C1622);
  static const nightCard = Color(0xFF2A2132);

  static Color forPhase(Phase p) {
    switch (p) {
      case Phase.period:
        return rose;
      case Phase.follicular:
        return lavender;
      case Phase.fertile:
        return mint;
      case Phase.ovulation:
        return gold;
      case Phase.luteal:
        return plum;
      case Phase.late:
        return sky;
      case Phase.none:
        return lavender;
    }
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.rose,
      brightness: b,
    ).copyWith(primary: dark ? const Color(0xFFFF8FB0) : AppColors.rose);

    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      colorScheme: scheme,
      brightness: b,
      scaffoldBackgroundColor: dark ? AppColors.nightBg : AppColors.cream,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: dark ? Colors.white : const Color(0xFF3B2340),
        titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: dark ? Colors.white : const Color(0xFF3B2340),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? AppColors.nightCard : Colors.white,
        indicatorColor: AppColors.rose.withAlpha(dark ? 90 : 40),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(
              fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.rose,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        selectedColor: AppColors.rose.withAlpha(dark ? 110 : 50),
        showCheckmark: false,
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: AppColors.rose,
        thumbColor: AppColors.rose,
        inactiveTrackColor: AppColors.rose.withAlpha(50),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

extension AppThemeContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get cardColor => isDark ? AppColors.nightCard : Colors.white;
  Color get inkColor => isDark ? Colors.white : const Color(0xFF3B2340);
  Color get mutedColor =>
      isDark ? const Color(0xFFB9AEC2) : const Color(0xFF8A7A90);
}
