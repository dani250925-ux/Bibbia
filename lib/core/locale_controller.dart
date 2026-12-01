import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database/app_database.dart';

class LocaleController extends StateNotifier<Locale?> {
  LocaleController(this._database) : super(null) {
    unawaited(
      _restore().catchError((Object error, StackTrace stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'Bible AI locale storage',
          ),
        );
      }),
    );
  }

  final AppDatabase _database;

  Future<void> setLocale(Locale locale) async {
    await _database.writePreference('locale', locale.languageCode);
    state = locale;
  }

  Future<void> _restore() async {
    var savedLanguageCode = await _database.readPreference('locale');
    if (savedLanguageCode == null) {
      final legacyPreferences = await SharedPreferences.getInstance();
      savedLanguageCode = legacyPreferences.getString('locale');
      if (savedLanguageCode != null) {
        await _database.writePreference('locale', savedLanguageCode);
      }
    }
    if (state == null && savedLanguageCode != null) {
      state = Locale(savedLanguageCode);
    }
  }
}
