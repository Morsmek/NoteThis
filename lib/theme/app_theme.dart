import 'package:flutter/material.dart';

class AppColors {
  // Dark vault theme matching original
  static const vaultBg = Color(0xFF0F1117);
  static const vaultSurface = Color(0xFF1A1D27);
  static const vaultElevated = Color(0xFF252837);
  static const vaultBorder = Color(0xFF2E3147);

  static const accentPrimary = Color(0xFF6366F1);
  static const accentHover = Color(0xFF4F52CC);

  static const textPrimary = Color(0xFFE8EAF6);
  static const textSecondary = Color(0xFF9599C2);
  static const textTertiary = Color(0xFF5A5E80);

  static const statusSuccess = Color(0xFF10B981);
  static const statusDanger = Color(0xFFEF4444);
  static const statusWarning = Color(0xFFF59E0B);
  static const statusInfo = Color(0xFF3B82F6);

  // Drawing colors
  static const drawColors = [
    Color(0xFF6366F1),
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFFFFFFFF),
  ];
}

class AppTheme {
  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.vaultBg,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accentPrimary,
          surface: AppColors.vaultSurface,
          error: AppColors.statusDanger,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.vaultSurface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.vaultElevated,
          hintStyle: const TextStyle(color: AppColors.textTertiary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.vaultBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.vaultBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.accentPrimary),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accentPrimary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: AppColors.textPrimary),
          bodyMedium: TextStyle(color: AppColors.textSecondary),
          titleLarge: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
          titleMedium: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500),
        ),
        dividerColor: AppColors.vaultBorder,
        cardTheme: CardThemeData(
          color: AppColors.vaultSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.vaultBorder),
          ),
        ),
        useMaterial3: true,
      );
}
