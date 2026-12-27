import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color ink = Color(0xFF182334);
  static const Color inkDark = Color(0xFF101827);
  static const Color slate = Color(0xFF64748B);
  static const Color subtle = Color(0xFF7E8B9E);
  static const Color blueInk = Color(0xFF245783);
  static const Color gradientStart = Color(0xFF387FE9);
  static const Color gradientEnd = Color(0xFF52CDE9);
  static const Color capsuleBg = Color(0xFF05070A);
  static const Color capsuleInactive = Color(0xFF26292E);
  static const Color capsuleActive = Color(0xFF009FE3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFF7F8FA);
  static const Color border = Color(0xFFE2EAF3);
  static const Color lightBlueCard = Color(0xFFEAF4FF);
  static const Color lightBlueBorder = Color(0xFFDCEAF9);

  // Semantic status colors (exact Figma)
  static const Color amberBg = Color(0xFFFFF1DC);
  static const Color amberText = Color(0xFFB45309);
  static const Color blueBg = Color(0xFFEAF4FF);
  static const Color blueText = Color(0xFF245783);
  static const Color greenBg = Color(0xFFE6F5EC);
  static const Color greenText = Color(0xFF15803D);
  static const Color redBg = Color(0xFFFEE2E2);
  static const Color redText = Color(0xFFDC2626);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment(-0.85, -0.5),
    end: Alignment(0.85, 0.5),
    colors: [gradientStart, gradientEnd],
  );
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.gradientStart,
        surface: AppColors.surface,
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        iconTheme: const IconThemeData(color: AppColors.ink),
      ),
    );
  }
}
