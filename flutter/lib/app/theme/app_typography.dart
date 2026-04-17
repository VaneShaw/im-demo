import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTypography {
  const AppTypography._();

  static TextTheme buildTextTheme(TextTheme base) {
    final inter = GoogleFonts.interTextTheme(
      base,
    ).apply(bodyColor: AppColors.onSurface, displayColor: AppColors.onSurface);

    return inter.copyWith(
      headlineMedium: GoogleFonts.plusJakartaSans(
        textStyle: inter.headlineMedium,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.12,
      ),
      headlineSmall: GoogleFonts.plusJakartaSans(
        textStyle: inter.headlineSmall,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.15,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        textStyle: inter.titleLarge,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
      titleMedium: inter.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
      bodyLarge: inter.bodyLarge?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodyMedium: inter.bodyMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.onSurfaceVariant,
      ),
      labelLarge: inter.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: inter.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurfaceVariant,
      ),
      labelSmall: inter.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: AppColors.onSurfaceVariant,
      ),
    );
  }
}
