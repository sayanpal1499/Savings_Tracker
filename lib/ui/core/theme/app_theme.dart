import 'package:flutter/material.dart';

/// Semantic color tokens inspired by 21st.dev Emerald Dark & ui-ux-pro-max Glassmorphism.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentBright,
    required this.accentSoft,
    required this.heatEmpty,
    required this.heat1,
    required this.heat2,
    required this.heat3,
    required this.heat4,
    required this.heroStart,
    required this.heroEnd,
    required this.isDark,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentBright;
  final Color accentSoft;
  final Color heatEmpty;
  final Color heat1;
  final Color heat2;
  final Color heat3;
  final Color heat4;
  final Color heroStart;
  final Color heroEnd;
  final bool isDark;

  static const dark = AppPalette(
    canvas: Color(0xFF050F0F),
    surface: Color(0xFF0B1A1A),
    surfaceElevated: Color(0xFF102424),
    border: Color(0xFF1E3F3F),
    textPrimary: Color(0xFFF0F7F6),
    textSecondary: Color(0xFF94B0AC),
    accent: Color(0xFF10B981),
    accentBright: Color(0xFF00E5BE),
    accentSoft: Color(0xFF0F2F2A),
    heatEmpty: Color(0xFF132626),
    heat1: Color(0xFF0E4D3E),
    heat2: Color(0xFF0F766E),
    heat3: Color(0xFF10B981),
    heat4: Color(0xFF00E5BE),
    heroStart: Color(0xFF072B24),
    heroEnd: Color(0xFF0D5C4B),
    isDark: true,
  );

  static const light = AppPalette(
    canvas: Color(0xFFF2F6F5),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFE7F3EF),
    border: Color(0xFFD5E4DF),
    textPrimary: Color(0xFF0D1B2A),
    textSecondary: Color(0xFF475569),
    accent: Color(0xFF059669),
    accentBright: Color(0xFF10B981),
    accentSoft: Color(0xFFD1FAE5),
    heatEmpty: Color(0xFFE2EBE8),
    heat1: Color(0xFFA7F3D0),
    heat2: Color(0xFF6EE7B7),
    heat3: Color(0xFF10B981),
    heat4: Color(0xFF047857),
    heroStart: Color(0xFF064E3B),
    heroEnd: Color(0xFF059669),
    isDark: false,
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? accentBright,
    Color? accentSoft,
    Color? heatEmpty,
    Color? heat1,
    Color? heat2,
    Color? heat3,
    Color? heat4,
    Color? heroStart,
    Color? heroEnd,
    bool? isDark,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      accent: accent ?? this.accent,
      accentBright: accentBright ?? this.accentBright,
      accentSoft: accentSoft ?? this.accentSoft,
      heatEmpty: heatEmpty ?? this.heatEmpty,
      heat1: heat1 ?? this.heat1,
      heat2: heat2 ?? this.heat2,
      heat3: heat3 ?? this.heat3,
      heat4: heat4 ?? this.heat4,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentBright: Color.lerp(accentBright, other.accentBright, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      heatEmpty: Color.lerp(heatEmpty, other.heatEmpty, t)!,
      heat1: Color.lerp(heat1, other.heat1, t)!,
      heat2: Color.lerp(heat2, other.heat2, t)!,
      heat3: Color.lerp(heat3, other.heat3, t)!,
      heat4: Color.lerp(heat4, other.heat4, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}

class AppTheme {
  static ThemeData dark() => _buildTheme(AppPalette.dark, Brightness.dark);

  static ThemeData light() => _buildTheme(AppPalette.light, Brightness.light);

  static ThemeData _buildTheme(AppPalette p, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: p.accent,
      primary: p.accent,
      secondary: p.accentBright,
      surface: p.surface,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceElevated,
        hintStyle: TextStyle(color: p.textSecondary),
        labelStyle: TextStyle(color: p.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.accentBright, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.isDark ? const Color(0xFF041411) : Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.accentSoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? p.accentBright : p.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? p.accentBright : p.textSecondary,
          );
        }),
      ),
    );
  }
}
