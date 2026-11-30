import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.cosmicBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.brandPink,
        secondary: AppColors.brandCyan,
        tertiary: AppColors.brandYellow,
        surface: AppColors.surfaceNight,
        onPrimary: AppColors.surfaceWhite,
        onSecondary: AppColors.inkNavy,
        onSurface: AppColors.surfaceWhite,
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).apply(
        bodyColor: AppColors.surfaceWhite,
        displayColor: AppColors.surfaceWhite,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceNight,
        contentTextStyle: GoogleFonts.nunito(
          color: AppColors.surfaceWhite,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.brandCyan, width: 1.5),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData get light => dark;
}
