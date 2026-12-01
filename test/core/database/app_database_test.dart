import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('migrates schema v1 without losing data and rolls back a failed step',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-migration-');
    final databasePath = path.join(directory.path, 'migration.sqlite3');
    addTearDown(() => directory.delete(recursive: true));

    final versionOne = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
      version: 1,
    );
    await versionOne.raw.insert('bookmarks', {
      'id': 'engwebp:john:3:16',
      'verse_id': 'engwebp:john:3:16',
      'translation_id': 'engwebp',
      'book_id': 'john',
      'book_name': 'John',
      'chapter': 3,
      'verse_number': 16,
      'text': 'For God so loved the world.',
      'reference': 'John 3:16',
      'created_at': '2026-01-01T00:00:00.000Z',
    });
    await versionOne.raw.insert('bible_verses', {
      'id': 'engwebp:john:3:16',
      'translation_id': 'engwebp',
      'book_id': 'john',
      'book_name': 'John',
      'book_position': 43,
      'chapter': 3,
      'number': 16,
      'text': 'For God so loved the world.',
    });
    await versionOne.close();

    final collisionDatabase =
        await databaseFactoryFfi.openDatabase(databasePath);
    await collisionDatabase.execute('''
      CREATE TRIGGER bible_verses_fts_insert
      AFTER INSERT ON bible_verses BEGIN
        SELECT 1;
      END
    ''');
    await collisionDatabase.close();

    await expectLater(
      AppDatabase.open(
        databasePath: databasePath,
        factory: databaseFactoryFfi,
      ),
      throwsA(isA<DatabaseException>()),
    );

    final rolledBack = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
      version: 1,
    );
    expect(await rolledBack.raw.query('bookmarks'), hasLength(1));
    final ftsTables = await rolledBack.raw.rawQuery(
      "SELECT name FROM sqlite_master WHERE name = 'bible_verses_fts'",
    );
    expect(ftsTables, isEmpty);
    await rolledBack.raw.execute(
      'DROP TRIGGER bible_verses_fts_insert',
    );
    await rolledBack.close();

    final recovered = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    expect(await recovered.raw.query('bookmarks'), hasLength(1));
    final results = await recovered.raw.rawQuery(
      '''
      SELECT v.id FROM bible_verses_fts
      JOIN bible_verses AS v ON v.rowid = bible_verses_fts.docid
      WHERE bible_verses_fts MATCH ?
      ''',
      ['loved'],
    );
    expect(results.single['id'], 'engwebp:john:3:16');
    await recovered.close();
  });
}
