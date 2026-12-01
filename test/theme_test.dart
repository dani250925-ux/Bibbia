import 'package:bible_ai/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme', () {
    test('light uses a warm paper palette with readable ink', () {
      final theme = AppTheme.light();

      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF7F3E9));
      expect(theme.colorScheme.surface, const Color(0xFFFFFCF5));
      expect(theme.colorScheme.onSurface, const Color(0xFF2A2823));
    });

    test('dark uses charcoal surfaces, never absolute black', () {
      final theme = AppTheme.dark();

      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF17191B));
      expect(theme.colorScheme.surface, const Color(0xFF202326));
      expect(theme.colorScheme.onSurface, const Color(0xFFF2EEE5));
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
