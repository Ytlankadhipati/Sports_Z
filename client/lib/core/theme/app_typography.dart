import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Inter, weights 400/500/600/700 only.
class AppText {
  AppText._();

  static TextStyle _inter(double size, FontWeight w, {Color? color}) =>
      GoogleFonts.inter(
          fontSize: size, fontWeight: w, color: color ?? AppColors.textPrimary);

  static final displayLarge = _inter(32, FontWeight.w700);
  static final displayMedium = _inter(28, FontWeight.w700);
  static final h1 = _inter(24, FontWeight.w700);
  static final h2 = _inter(20, FontWeight.w600);
  static final h3 = _inter(18, FontWeight.w600);
  static final h4 = _inter(16, FontWeight.w600);
  static final bodyLarge = _inter(16, FontWeight.w400);
  static final bodyMedium = _inter(14, FontWeight.w400);
  static final bodySmall =
      _inter(13, FontWeight.w400, color: AppColors.textSecondary);
  static final labelLarge = _inter(14, FontWeight.w500);
  static final labelMedium = _inter(12, FontWeight.w500);
  static final labelSmall = _inter(11, FontWeight.w500);
  static final button = _inter(14, FontWeight.w600);
  static final statistic = _inter(24, FontWeight.w700);

  static TextTheme get textTheme => TextTheme(
        displayLarge: displayLarge,
        displayMedium: displayMedium,
        headlineLarge: h1,
        headlineMedium: h2,
        headlineSmall: h3,
        titleMedium: h4,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        bodySmall: bodySmall,
        labelLarge: labelLarge,
        labelMedium: labelMedium,
        labelSmall: labelSmall,
      );
}
