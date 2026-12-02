import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController(this._database) : super(ThemeMode.light) {
    _ready = _restore();
    unawaited(
      _ready.catchError((Object error, StackTrace stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'Bible AI theme preference',
          ),
        );
      }),
    );
  }

  final AppDatabase _database;
  late final Future<void> _ready;

  Future<void> get ready => _ready;

  Future<void> setDarkMode(bool enabled) async {
    final mode = enabled ? ThemeMode.dark : ThemeMode.light;
    await _database.writePreference('theme_mode', mode.name);
    state = mode;
  }

  Future<void> _restore() async {
    final savedMode = await _database.readPreference('theme_mode');
    switch (savedMode) {
      case null:
        return;
      case 'light':
        state = ThemeMode.light;
        return;
      case 'dark':
        state = ThemeMode.dark;
        return;
      default:
        throw FormatException('Unknown saved theme mode "$savedMode".');
    }
  }
}
