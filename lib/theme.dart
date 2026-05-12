// Design color reference — main theme is in core/theme/app_theme.dart
// ignore_for_file: unused_element
import 'package:flutter/material.dart';

class AppColors {
  // Primary palette — matches Claude design
  static const Color primary = Color(0xFF5B5EFF);
  static const Color primaryLight = Color(0xFF7B7EFF);
  static const Color primaryDark = Color(0xFF4040DD);

  // Auth gradient colors
  static const Color gradientStart = Color(0xFF6B6FF5);
  static const Color gradientEnd = Color(0xFF8B8FFF);

  // Green accent (log hours)
  static const Color green = Color(0xFF4CAF50);
  static const Color greenLight = Color(0xFF66BB6A);

  // Text
  static const Color textDark = Color(0xFF1A1A2E);
  static const Color textGrey = Color(0xFF666680);
  static const Color textLight = Color(0xFF9999AA);

  // Background
  static const Color background = Color(0xFFF8F8FC);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFEEEEF5);

  // Category chips
  static const Color chipBg = Color(0xFFF0F0FF);
  static const Color chipSelected = Color(0xFF5B5EFF);
}

class VCThemeHelper {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.background,
      ),
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Poppins',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.textDark),
        titleTextStyle: TextStyle(
          color: AppColors.textDark,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          fontFamily: 'Poppins',
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.textLight, fontFamily: 'Poppins'),
      ),
    );
  }
}
