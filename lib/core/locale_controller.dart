import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends StateNotifier<Locale?> {
  LocaleController() : super(null) {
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

  Future<void> setLocale(Locale locale) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('locale', locale.languageCode);
    state = locale;
  }

  Future<void> _restore() async {
    final preferences = await SharedPreferences.getInstance();
    final savedLanguageCode = preferences.getString('locale');
    if (state == null && savedLanguageCode != null) {
      state = Locale(savedLanguageCode);
    }
  }
}
