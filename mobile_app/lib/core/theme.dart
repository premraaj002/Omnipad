import 'package:flutter/material.dart';

abstract final class OmniTheme {
  static const Color bgDark = Color(0xFF0A0E17);
  static const Color surface = Color(0xFF131A29);
  static const Color surfaceElevated = Color(0xFF1C2538);
  static const Color border = Color(0xFF28354F);
  static const Color accentCyan = Color(0xFF38BDF8);
  static const Color accentEmerald = Color(0xFF10B981);
  static const Color accentViolet = Color(0xFF8B5CF6);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentRose = Color(0xFFF43F5E);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF94A3B8);

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: accentCyan,
        secondary: accentViolet,
        surface: surface,
        error: accentRose,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgDark,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: accentCyan,
        thumbColor: accentCyan,
        inactiveTrackColor: border,
      ),
    );
  }
}
