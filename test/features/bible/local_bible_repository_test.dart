import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/features/bible/data/local_bible_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('FTS search is case- and diacritic-insensitive and supports phrases',
      () async {
    final directory = await Directory.systemTemp.createTemp('bible-ai-search-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'search.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    await database.raw.insert('bible_translations', {
      'id': 'test',
      'name': 'Test translation',
      'language_code': 'en',
      'position': 1,
      'source_url': 'local:test',
      'source_version': 'test',
      'source_hash': 'test',
      'license_name': 'test',
      'license_text': 'test',
      'attribution': 'test',
    });
    await database.raw.insert('bible_books', {
      'translation_id': 'test',
      'id': 'genesis',
      'name': 'Genesis',
      'testament': 'old',
      'chapter_count': 1,
      'position': 1,
    });
    await database.raw.insert('bible_verses', {
      'id': 'test:genesis:1:1',
      'translation_id': 'test',
      'book_id': 'genesis',
      'book_name': 'Genesis',
      'book_position': 1,
      'chapter': 1,
      'number': 1,
      'text': 'Café by the blue river.',
    });
    await database.raw.insert('bible_verse_search', {
      'verse_id': 'test:genesis:1:1',
      'translation_id': 'test',
      'book_id': 'genesis',
      'normalized_text': 'cafe by the blue river',
    });
    await database.raw.insert('bible_verses', {
      'id': 'test:genesis:1:2',
      'translation_id': 'test',
      'book_id': 'genesis',
      'book_name': 'Genesis',
      'book_position': 1,
      'chapter': 1,
      'number': 2,
      'text': 'The blue river is calm.',
    });
    await database.raw.insert('bible_verse_search', {
      'verse_id': 'test:genesis:1:2',
      'translation_id': 'test',
      'book_id': 'genesis',
      'normalized_text': 'the blue river is calm',
    });

    final repository = LocalBibleRepository(database);
    final webFallbackRepository =
        LocalBibleRepository(database, useFts4: false);

    expect(
      (await repository.search('test', 'CAFE')).map((verse) => verse.id),
      ['test:genesis:1:1'],
    );
    expect(
      (await repository.search('test', 'blue river')).map((verse) => verse.id),
      ['test:genesis:1:1', 'test:genesis:1:2'],
    );
    expect(
      (await repository.search('test', 'river blue')).map((verse) => verse.id),
      ['test:genesis:1:1', 'test:genesis:1:2'],
    );
    expect(
      await repository.search('test', 'river blue', exactPhrase: true),
      isEmpty,
    );
    expect(await repository.search('test', '  -- '), isEmpty);
    expect(
      (await webFallbackRepository.search('test', 'BLUE'))
          .map((verse) => verse.id),
      ['test:genesis:1:1', 'test:genesis:1:2'],
    );
    expect(
      (await webFallbackRepository.search('test', 'blue river'))
          .map((verse) => verse.id),
      ['test:genesis:1:1', 'test:genesis:1:2'],
    );
    expect(
      await webFallbackRepository.search('test', 'river blue'),
      hasLength(2),
    );
    expect(
      await webFallbackRepository.search(
        'test',
        'river blue',
        exactPhrase: true,
      ),
      isEmpty,
    );
  });
}
