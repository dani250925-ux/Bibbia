import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/features/bible/data/local_reader_preferences_repository.dart';
import 'package:bible_ai/features/bible/domain/reader_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('reader settings persist across database reopen', () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-reader-settings-');
    final databasePath = path.join(directory.path, 'settings.sqlite3');
    addTearDown(() => directory.delete(recursive: true));

    final database = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    const preferences = ReaderPreferences(
      fontSize: 24,
      lineHeight: 1.8,
      horizontalMargin: 24,
      nightMode: true,
      comparisonTranslationId: 'other-edition',
    );
    await LocalReaderPreferencesRepository(database).save(preferences);
    await database.close();

    final reopened = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(reopened.close);
    expect(
      await LocalReaderPreferencesRepository(reopened).load(),
      equals(preferences),
    );
  });

  test('invalid persisted reader settings are surfaced', () {
    expect(
      () => ReaderPreferences.fromJson('{"fontSize": 80}'),
      throwsFormatException,
    );
    expect(
      () => ReaderPreferences.fromJson('[]'),
      throwsFormatException,
    );
  });
}
