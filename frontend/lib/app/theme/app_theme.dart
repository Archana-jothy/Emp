// get 4.7.3's GetMaterialApp expects package:flutter/material.dart ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class AppTheme {
  // Brand & Surface palette
  static const Color primary = Color(0xFF0F172A); // Deep slate
  static const Color accent = Color(0xFF2563EB); // Crisp blue
  static const Color canvas = Color(0xFFF4F6FA);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);

  // Required highlight palette: Active + >5 years employees in GREEN
  static const Color highlightGreenBg = Color(0xFFECFDF5);
  static const Color highlightGreenBorder = Color(0xFF10B981);
  static const Color highlightGreenBadge = Color(0xFF059669);
  static const Color highlightGreenText = Color(0xFF065F46);

  // Status accents
  static const Color inactiveBg = Color(0xFFF8FAFC);
  static const Color inactiveBadgeBg = Color(0xFFFEE2E2);
  static const Color inactiveBadgeText = Color(0xFFB91C1C);

  static ThemeData get lightTheme {
    final base = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: highlightGreenBadge,
        foregroundColor: Colors.white,
      ),
    );
  }
}
