import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/core/theme/theme_mode_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('light is the default and dark preference survives database reopen',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-theme-mode-');
    final databasePath = path.join(directory.path, 'theme.sqlite3');
    addTearDown(() => directory.delete(recursive: true));

    final database = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    final controller = ThemeModeController(database);
    addTearDown(controller.dispose);
    await controller.ready;
    expect(controller.state, ThemeMode.light);

    await controller.setDarkMode(true);
    expect(controller.state, ThemeMode.dark);
    await database.close();

    final reopened = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(reopened.close);
    final restoredController = ThemeModeController(reopened);
    addTearDown(restoredController.dispose);
    await restoredController.ready;
    expect(restoredController.state, ThemeMode.dark);
  });
}
