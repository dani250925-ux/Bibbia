import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const bibleSerifFamily = 'serif';
  static const _uiFontFamily = 'sans-serif';

  static const _lightInk = Color(0xFF2D2A25);
  static const _lightPrimary = Color(0xFF75603E);
  static const _lightSecondary = Color(0xFF697660);
  static const _lightSurface = Color(0xFFFFFEFB);
  static const _lightCanvas = Color(0xFFF8F6F0);
  static const _lightContainer = Color(0xFFF0ECE2);

  static const _darkInk = Color(0xFFF1EEE7);
  static const _darkPrimary = Color(0xFFD7C18F);
  static const _darkSecondary = Color(0xFFB4C0A5);
  static const _darkSurface = Color(0xFF2A2D30);
  static const _darkCanvas = Color(0xFF222528);
  static const _darkContainer = Color(0xFF34383A);

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: _lightPrimary,
      onPrimary: Color(0xFFFFFCF5),
      primaryContainer: Color(0xFFF0E6D3),
      onPrimaryContainer: Color(0xFF3A3226),
      secondary: _lightSecondary,
      onSecondary: Color(0xFFFFFCF5),
      secondaryContainer: Color(0xFFE7EADF),
      onSecondaryContainer: Color(0xFF30382B),
      tertiary: Color(0xFF8C7068),
      onTertiary: Color(0xFFFFFCF5),
      tertiaryContainer: Color(0xFFEADDD9),
      onTertiaryContainer: Color(0xFF4B3936),
      error: Color(0xFFB3261E),
      onError: Color(0xFFFFFCF5),
      errorContainer: Color(0xFFF9DEDC),
      onErrorContainer: Color(0xFF410E0B),
      surface: _lightSurface,
      onSurface: _lightInk,
      surfaceContainerHighest: Color(0xFFEAE6DC),
      surfaceContainerHigh: _lightContainer,
      surfaceContainer: Color(0xFFF4F1E9),
      surfaceContainerLow: Color(0xFFFAF8F3),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      onSurfaceVariant: Color(0xFF625D52),
      outline: Color(0xFF827B6F),
      outlineVariant: Color(0xFFE3DED4),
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
      fontFamily: _uiFontFamily,
      scaffoldBackgroundColor: _lightCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _lightCanvas,
        foregroundColor: _lightInk,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _lightSurface,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              color: states.contains(WidgetState.selected)
                  ? scheme.onSurface
                  : scheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            )),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: _darkPrimary,
      onPrimary: Color(0xFF302414),
      primaryContainer: Color(0xFF514832),
      onPrimaryContainer: Color(0xFFF2DEB8),
      secondary: _darkSecondary,
      onSecondary: Color(0xFF253023),
      secondaryContainer: Color(0xFF454D40),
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
      surfaceContainerHighest: Color(0xFF3D4143),
      surfaceContainerHigh: Color(0xFF393D3F),
      surfaceContainer: _darkContainer,
      surfaceContainerLow: Color(0xFF2F3335),
      surfaceContainerLowest: Color(0xFF292C2F),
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
      fontFamily: _uiFontFamily,
      scaffoldBackgroundColor: _darkCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _darkCanvas,
        foregroundColor: _darkInk,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _darkSurface,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              color: states.contains(WidgetState.selected)
                  ? scheme.onSurface
                  : scheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            )),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
