import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/core/locale_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('migrates the legacy locale preference into SQLite', () async {
    SharedPreferences.setMockInitialValues({'locale': 'it'});
    final directory = await Directory.systemTemp.createTemp('bible-ai-locale-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'locale.sqlite3'),
      factory: databaseFactoryFfi,
    );
    final controller = LocaleController(database);
    addTearDown(() async {
      controller.dispose();
      await database.close();
      await directory.delete(recursive: true);
    });

    await expectLater(controller.stream, emits(const Locale('it')));
    expect(await database.readPreference('locale'), 'it');

    await controller.setLocale(const Locale('es'));
    expect(controller.state, const Locale('es'));
    expect(await database.readPreference('locale'), 'es');
  });
}
