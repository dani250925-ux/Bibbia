import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const bibleSerifFamily = 'serif';

  static const _lightInk = Color(0xFF2A2823);
  static const _lightPrimary = Color(0xFF765A35);
  static const _lightSecondary = Color(0xFF64715A);
  static const _lightSurface = Color(0xFFFFFCF5);
  static const _lightCanvas = Color(0xFFF7F3E9);
  static const _lightContainer = Color(0xFFF1EBDC);

  static const _darkInk = Color(0xFFF2EEE5);
  static const _darkPrimary = Color(0xFFDABF82);
  static const _darkSecondary = Color(0xFFA8B39B);
  static const _darkSurface = Color(0xFF202326);
  static const _darkCanvas = Color(0xFF17191B);
  static const _darkContainer = Color(0xFF292D30);

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: _lightPrimary,
      onPrimary: Color(0xFFFFFCF5),
      primaryContainer: Color(0xFFE9DCC4),
      onPrimaryContainer: Color(0xFF3D2E1D),
      secondary: _lightSecondary,
      onSecondary: Color(0xFFFFFCF5),
      secondaryContainer: Color(0xFFDDE3D5),
      onSecondaryContainer: Color(0xFF30382B),
      tertiary: Color(0xFF8A6A66),
      onTertiary: Color(0xFFFFFCF5),
      tertiaryContainer: Color(0xFFEADDD9),
      onTertiaryContainer: Color(0xFF4B3936),
      error: Color(0xFFB3261E),
      onError: Color(0xFFFFFCF5),
      errorContainer: Color(0xFFF9DEDC),
      onErrorContainer: Color(0xFF410E0B),
      surface: _lightSurface,
      onSurface: _lightInk,
      surfaceContainerHighest: Color(0xFFE5DFD2),
      surfaceContainerHigh: _lightContainer,
      surfaceContainer: Color(0xFFF3EFE5),
      surfaceContainerLow: Color(0xFFF9F6EE),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      onSurfaceVariant: Color(0xFF625D52),
      outline: Color(0xFF7D7668),
      outlineVariant: Color(0xFFCFC7B7),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFF34312C),
      onInverseSurface: Color(0xFFF6F1E8),
      inversePrimary: Color(0xFFE4C99B),
      surfaceTint: _lightPrimary,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _lightCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _lightCanvas,
        foregroundColor: _lightInk,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _lightCanvas,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: _darkPrimary,
      onPrimary: Color(0xFF302414),
      primaryContainer: Color(0xFF51432B),
      onPrimaryContainer: Color(0xFFF2DEB8),
      secondary: _darkSecondary,
      onSecondary: Color(0xFF253023),
      secondaryContainer: Color(0xFF414B3C),
      onSecondaryContainer: Color(0xFFD8E2CD),
      tertiary: Color(0xFFCDB6B0),
      onTertiary: Color(0xFF3C2F2C),
      tertiaryContainer: Color(0xFF554441),
      onTertiaryContainer: Color(0xFFE9D6D1),
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      errorContainer: Color(0xFF93000A),
      onErrorContainer: Color(0xFFFFDAD6),
      surface: _darkSurface,
      onSurface: _darkInk,
      surfaceContainerHighest: Color(0xFF3A3E41),
      surfaceContainerHigh: Color(0xFF34383B),
      surfaceContainer: _darkContainer,
      surfaceContainerLow: Color(0xFF1C1F21),
      surfaceContainerLowest: Color(0xFF141617),
      onSurfaceVariant: Color(0xFFC8C2B7),
      outline: Color(0xFF928D83),
      outlineVariant: Color(0xFF49463F),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFFE4DFD6),
      onInverseSurface: Color(0xFF30312F),
      inversePrimary: Color(0xFF765A35),
      surfaceTint: _darkPrimary,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _darkCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _darkCanvas,
        foregroundColor: _darkInk,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _darkCanvas,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  /// OS-provided generic serif for Bible prose. It requires no font asset,
  /// remains available offline, and is deliberately separate from UI text.
  static TextStyle bibleSerif({
    required Color color,
    double fontSize = 19,
    double height = 1.55,
  }) {
    return TextStyle(
      fontFamily: bibleSerifFamily,
      color: color,
      fontSize: fontSize,
      height: height,
    );
  }
}
