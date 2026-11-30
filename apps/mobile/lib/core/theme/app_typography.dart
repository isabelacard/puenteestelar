import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography scale matching Fredoka (display/headings/buttons) and Nunito (body/inputs).
abstract final class AppTypography {
  static TextStyle displayHero({
    Color color = AppColors.surfaceWhite,
    double fontSize = 36,
    double height = 1.1,
  }) {
    return GoogleFonts.fredoka(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: height,
    );
  }

  static TextStyle headingLarge({
    Color color = AppColors.surfaceWhite,
    double fontSize = 26,
  }) {
    return GoogleFonts.fredoka(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.15,
    );
  }

  static TextStyle headingMedium({
    Color color = AppColors.surfaceWhite,
    double fontSize = 20,
  }) {
    return GoogleFonts.fredoka(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );
  }

  static TextStyle buttonLabel({
    Color color = AppColors.surfaceWhite,
    double fontSize = 18,
  }) {
    return GoogleFonts.fredoka(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.15,
    );
  }

  static TextStyle badgeLabel({
    Color color = AppColors.inkNavy,
    double fontSize = 13,
  }) {
    return GoogleFonts.fredoka(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.1,
    );
  }

  static TextStyle bodySubtitle({
    Color color = AppColors.textLight,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w400,
  }) {
    return GoogleFonts.nunito(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.35,
    );
  }

  static TextStyle bodyBold({
    Color color = AppColors.surfaceWhite,
    double fontSize = 15,
  }) {
    return GoogleFonts.nunito(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.25,
    );
  }

  static TextStyle inputText({
    Color color = AppColors.inkNavy,
    double fontSize = 16,
  }) {
    return GoogleFonts.nunito(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.2,
    );
  }

  static TextStyle caption({
    Color color = AppColors.textLight,
    double fontSize = 12,
  }) {
    return GoogleFonts.nunito(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.25,
    );
  }
}
