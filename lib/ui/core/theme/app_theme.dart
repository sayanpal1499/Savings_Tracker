import 'package:flutter/material.dart';

/// Forest Emerald palette inspired by the 365-Day Savings Challenge Tracker.
class AppColors {
  static const forestDark = Color(0xFF1B4332);
  static const emerald = Color(0xFF2D6A4F);
  static const emeraldLight = Color(0xFF40916C);
  static const mint = Color(0xFF52B788);
  static const mintSoft = Color(0xFF95D5B2);
  static const mintSurface = Color(0xFFD8F3DC);
  static const offWhite = Color(0xFFF8F9FA);
  static const cardBorder = Color(0xFFE2E8F0);
  static const slateText = Color(0xFF475569);
  static const darkText = Color(0xFF0F172A);
  static const amberAccent = Color(0xFFF59E0B);

  // Heatmap intensity levels (0 = empty, 1..4 = saved intensity)
  static const heatEmptyLight = Color(0xFFEDF2F7);
  static const heatEmptyDark = Color(0xFF1E293B);
  static const heatLevel1 = Color(0xFFB7E4C7);
  static const heatLevel2 = Color(0xFF74C69D);
  static const heatLevel3 = Color(0xFF40916C);
  static const heatLevel4 = Color(0xFF1B4332);
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      primary: AppColors.emerald,
      secondary: AppColors.mint,
      surface: Colors.white,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.offWhite,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.forestDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.offWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.emerald, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.emerald,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
    );
  }
}
