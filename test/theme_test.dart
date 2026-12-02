import 'package:bible_ai/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme', () {
    test('light uses a warm paper palette with readable ink', () {
      final theme = AppTheme.light();

      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF8F6F0));
      expect(theme.colorScheme.surface, const Color(0xFFFFFEFB));
      expect(theme.colorScheme.onSurface, const Color(0xFF2D2A25));
      expect(theme.textTheme.bodyMedium?.fontFamily, 'sans-serif');
    });

    test('dark uses charcoal surfaces, never absolute black', () {
      final theme = AppTheme.dark();

      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF222528));
      expect(theme.colorScheme.surface, const Color(0xFF2A2D30));
      expect(theme.colorScheme.onSurface, const Color(0xFFF1EEE7));
      expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFF000000)));
      expect(theme.colorScheme.surface, isNot(const Color(0xFF000000)));
    });

    test('bibleSerif is a reusable generic-serif reading style', () {
      const color = Color(0xFF123456);
      final style = AppTheme.bibleSerif(
        color: color,
        fontSize: 21,
        height: 1.6,
      );

      expect(style.fontFamily, 'serif');
      expect(style.color, color);
      expect(style.fontSize, 21);
      expect(style.height, 1.6);
    });
  });
}
