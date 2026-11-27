import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const _navy = Color(0xFF14243A);
  static const _gold = Color(0xFFD8B66A);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _navy,
      brightness: Brightness.light,
      primary: _navy,
      secondary: _gold,
      surface: const Color(0xFFFFFEFB),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF8F7F2),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF8F7F2),
        foregroundColor: _navy,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _gold,
      brightness: Brightness.dark,
      primary: const Color(0xFFE7D39C),
      secondary: _gold,
      surface: const Color(0xFF1D2A3A),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF111B28),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF111B28),
        foregroundColor: Color(0xFFF5F1E6),
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
