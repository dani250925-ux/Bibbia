import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'app_database.dart';
import '../../features/bible/domain/bible_search_normalizer.dart';

class BundledBibleImporter {
  BundledBibleImporter(this._database, {AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  final AppDatabase _database;
  final AssetBundle _bundle;

  Future<bool> importApprovedTranslation() async {
    final catalog = _asMap(
      jsonDecode(await _bundle.loadString('assets/bible/catalog.json')),
      'catalog',
    );
    final translations =
        _asList(catalog['translations'], 'catalog.translations');
    final approved = translations
        .map((entry) => _asMap(entry, 'catalog translation'))
        .where((entry) => entry['status'] == 'approved')
        .toList(growable: false);
    if (approved.length != 1) {
      throw const FormatException(
        'The Bible catalog must contain exactly one approved bundled edition.',
      );
    }
    final metadata = approved.single;
    final translationId = _string(metadata['id'], 'translation id');
    final canonId = _string(catalog['canonId'], 'catalog canon id');
    final assetName = _string(metadata['asset'], 'translation asset');
    final compressed = (await _bundle.load(assetName)).buffer.asUint8List();
    final source = _asMap(
      jsonDecode(utf8.decode(const GZipDecoder().decodeBytes(compressed))),
      'translation asset',
    );
    final books =
        _validateTranslation(source, metadata, translationId, canonId);

    return _database.transaction((transaction) async {
      final previous = await transaction.query(
        'imported_resources',
        where: 'resource_id = ?',
        whereArgs: [translationId],
        limit: 1,
      );
      final existingTranslation = await transaction.query(
        'bible_translations',
        where: 'id = ?',
        whereArgs: [translationId],
        limit: 1,
      );
      if (previous.isNotEmpty) {
        final sourceHash = previous.single['source_hash'];
        final recordCount = (previous.single['record_count'] as num).toInt();
        final counts = await _translationCounts(transaction, translationId);
        if (sourceHash == metadata['archiveSha256'] &&
            recordCount == books.$2 &&
            counts.$1 == books.$1 &&
            counts.$2 == books.$2 &&
            counts.$3 == books.$5 &&
            counts.$4 == books.$2) {
          await _ensureSearchIndex(transaction, translationId);
          return false;
        }
        throw StateError(
          'The installed $translationId import does not match the approved '
          'asset. The database was left unchanged.',
        );
      }
      if (existingTranslation.isNotEmpty) {
        throw StateError(
          'A partial $translationId import exists without its provenance '
          'record. The database was left unchanged.',
        );
      }

      await transaction.insert('bible_translations', {
        'id': translationId,
        'name': metadata['name'],
        'language_code': metadata['languageCode'],
        'position': metadata['position'],
        'source_url': metadata['sourceUrl'],
        'source_version': metadata['version'],
        'source_hash': metadata['archiveSha256'],
        'license_name': metadata['licenseName'],
        'license_text': metadata['licenseText'],
        'attribution': metadata['attribution'],
      });

      final booksBatch = transaction.batch();
      for (final book in books.$3) {
        booksBatch.insert('bible_books', {
          'translation_id': translationId,
          'id': book.id,
          'name': book.name,
          'testament': book.testament,
          'chapter_count': book.chapterCount,
          'position': book.position,
        });
      }
      await booksBatch.commit(noResult: true);

      for (final book in books.$3) {
        final omitted = book.omittedVerses;
        if (omitted.isEmpty) continue;
        final omittedBatch = transaction.batch();
        for (final verse in omitted) {
          omittedBatch.insert('bible_omitted_verses', {
            'translation_id': translationId,
            'book_id': book.id,
            'chapter': verse.chapter,
            'number': verse.number,
            'source_note': verse.note,
          });
        }
        await omittedBatch.commit(noResult: true);
      }

      var verseBatch = transaction.batch();
      var searchBatch = transaction.batch();
      var pendingVerses = 0;
      for (final book in books.$3) {
        for (var chapterIndex = 0;
            chapterIndex < book.chapters.length;
            chapterIndex++) {
          for (final verse in book.chapters[chapterIndex]) {
            final verseId =
                '$translationId:${book.id}:${chapterIndex + 1}:${verse.number}';
            verseBatch.insert('bible_verses', {
              'id': verseId,
              'translation_id': translationId,
              'book_id': book.id,
              'book_name': book.name,
              'book_position': book.position,
              'chapter': chapterIndex + 1,
              'number': verse.number,
              'text': verse.text,
            });
            searchBatch.insert('bible_verse_search', {
              'verse_id': verseId,
              'translation_id': translationId,
              'book_id': book.id,
              'normalized_text': BibleSearchNormalizer.normalize(verse.text),
            });
            pendingVerses++;
            if (pendingVerses == 500) {
              await verseBatch.commit(noResult: true);
              await searchBatch.commit(noResult: true);
              verseBatch = transaction.batch();
              searchBatch = transaction.batch();
              pendingVerses = 0;
            }
          }
        }
      }
      if (pendingVerses > 0) {
        await verseBatch.commit(noResult: true);
        await searchBatch.commit(noResult: true);
      }

      final importedAt = DateTime.now().toUtc().toIso8601String();
      await transaction.insert('imported_resources', {
        'resource_id': translationId,
        'resource_type': 'bible_translation',
        'source_url': metadata['sourceUrl'],
        'source_version': metadata['version'],
        'source_hash': metadata['archiveSha256'],
        'record_count': books.$2,
        'imported_at': importedAt,
        'metadata_json': jsonEncode({
          'canonId': source['canonId'],
          'bookCount': books.$1,
          'chapterCount': books.$4,
          'omittedVerseCount': books.$5,
          'attribution': metadata['attribution'],
          'licenseName': metadata['licenseName'],
        }),
      });
      return true;
    });
  }

  Future<void> _ensureSearchIndex(
    DatabaseExecutor database,
    String translationId,
  ) async {
    final verseCount = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM bible_verses WHERE translation_id = ?',
      [translationId],
    );
    final indexCount = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM bible_verse_search WHERE translation_id = ?',
      [translationId],
    );
    if ((verseCount.single['count'] as num) ==
        (indexCount.single['count'] as num)) {
      return;
    }

    await database.delete(
      'bible_verse_search',
      where: 'translation_id = ?',
      whereArgs: [translationId],
    );
    final rows = await database.query(
      'bible_verses',
      columns: ['id', 'translation_id', 'book_id', 'text'],
      where: 'translation_id = ?',
      whereArgs: [translationId],
      orderBy: 'book_position, chapter, number',
    );
    var batch = database.batch();
    var pending = 0;
    for (final row in rows) {
      batch.insert('bible_verse_search', {
        'verse_id': row['id'],
        'translation_id': row['translation_id'],
        'book_id': row['book_id'],
        'normalized_text':
            BibleSearchNormalizer.normalize(row['text']! as String),
      });
      pending++;
      if (pending == 500) {
        await batch.commit(noResult: true);
        batch = database.batch();
        pending = 0;
      }
    }
    if (pending > 0) await batch.commit(noResult: true);
  }

  Future<(int, int, int, int)> _translationCounts(
    DatabaseExecutor database,
    String translationId,
  ) async {
    final books = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM bible_books WHERE translation_id = ?',
      [translationId],
    );
    final verses = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM bible_verses WHERE translation_id = ?',
      [translationId],
    );
    final omissions = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM bible_omitted_verses WHERE translation_id = ?',
      [translationId],
    );
    final indexedVerses = await database.rawQuery(
      '''
      SELECT COUNT(*) AS count
      FROM bible_verses_fts
      JOIN bible_verses AS v ON v.rowid = bible_verses_fts.docid
      WHERE v.translation_id = ?
      ''',
      [translationId],
    );
    return (
      (books.single['count'] as num).toInt(),
      (verses.single['count'] as num).toInt(),
      (omissions.single['count'] as num).toInt(),
      (indexedVerses.single['count'] as num).toInt(),
    );
  }

  (int, int, List<_ImportedBook>, int, int) _validateTranslation(
    Map<String, Object?> source,
    Map<String, Object?> metadata,
    String translationId,
    String canonId,
  ) {
    if (source['id'] != translationId || source['canonId'] != canonId) {
      throw const FormatException(
        'The translation asset does not match its catalog canon or id.',
      );
    }
    final sourceBooks = _asList(source['books'], 'translation.books');
    final expectedBookCount = _integer(metadata, 'expectedBookCount');
    final expectedChapterCount = _integer(metadata, 'expectedChapterCount');
    final expectedVerseCount = _integer(metadata, 'expectedVerseCount');
    final expectedOmittedCount =
        _integer(metadata, 'expectedOmittedVerseCount');
    if (sourceBooks.length != expectedBookCount) {
      throw FormatException(
        'Expected $expectedBookCount books, found ${sourceBooks.length}.',
      );
    }

    final importedBooks = <_ImportedBook>[];
    var chapterCount = 0;
    var verseCount = 0;
    var omittedCount = 0;
    for (var index = 0; index < sourceBooks.length; index++) {
      final sourceBook = _asMap(sourceBooks[index], 'book ${index + 1}');
      final chapters = _asList(sourceBook['chapters'], 'book chapters');
      final omitted = _asList(
        sourceBook['omittedVerses'] ?? const <Object?>[],
        'omitted verses',
      ).map(_ImportedOmittedVerse.fromJson).toList(growable: false);
      final importedBook = _ImportedBook(
        id: _string(sourceBook['id'], 'book id'),
        name: _string(sourceBook['name'], 'book name'),
        testament: _string(sourceBook['testament'], 'testament'),
        chapterCount: _integer(sourceBook, 'chapterCount'),
        position: _integer(sourceBook, 'position'),
        chapters: chapters
            .map((chapter) => _asList(chapter, 'chapter verses')
                .map(_ImportedVerse.fromJson)
                .toList(growable: false))
            .toList(growable: false),
        omittedVerses: omitted,
      );
      if (importedBook.position != index + 1 ||
          importedBook.chapterCount != importedBook.chapters.length ||
          importedBook.chapters.any((chapter) => chapter.isEmpty)) {
        throw FormatException(
          'Book ${importedBook.id} has an invalid canonical order or chapter count.',
        );
      }
      for (final chapter in importedBook.chapters) {
        final verseNumbers = chapter.map((verse) => verse.number).toSet();
        if (verseNumbers.length != chapter.length) {
          throw FormatException(
            'Book ${importedBook.id} contains duplicate verse numbers.',
          );
        }
      }
      chapterCount += importedBook.chapterCount;
      verseCount += importedBook.chapters.fold<int>(
        0,
        (total, chapter) => total + chapter.length,
      );
      omittedCount += omitted.length;
      importedBooks.add(importedBook);
    }
    if (chapterCount != expectedChapterCount ||
        verseCount != expectedVerseCount ||
        omittedCount != expectedOmittedCount) {
      throw FormatException(
        'Bible content completeness check failed: '
        '$chapterCount chapters, $verseCount verses, $omittedCount omissions.',
      );
    }
    return (
      importedBooks.length,
      verseCount,
      importedBooks,
      chapterCount,
      omittedCount,
    );
  }

  Map<String, Object?> _asMap(Object? value, String label) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return Map<String, Object?>.from(value);
    throw FormatException('$label must be a JSON object.');
  }

  List<Object?> _asList(Object? value, String label) {
    if (value is List<Object?>) return value;
    throw FormatException('$label must be a JSON array.');
  }

  String _string(Object? value, String label) {
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('$label must be a non-empty string.');
  }

  int _integer(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is num && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    throw FormatException('$key must be an integer.');
  }
}

class _ImportedBook {
  const _ImportedBook({
    required this.id,
    required this.name,
    required this.testament,
    required this.chapterCount,
    required this.position,
    required this.chapters,
    required this.omittedVerses,
  });

  final String id;
  final String name;
  final String testament;
  final int chapterCount;
  final int position;
  final List<List<_ImportedVerse>> chapters;
  final List<_ImportedOmittedVerse> omittedVerses;
}

class _ImportedVerse {
  const _ImportedVerse(this.number, this.text);

  final int number;
  final String text;

  factory _ImportedVerse.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('A Bible verse must be a JSON object.');
    }
    final number = value['n'];
    final text = value['t'];
    if (number is! num ||
        !number.isFinite ||
        number != number.roundToDouble() ||
        number < 1 ||
        text is! String ||
        text.trim().isEmpty) {
      throw const FormatException('A Bible verse has invalid number or text.');
    }
    return _ImportedVerse(number.toInt(), text);
  }
}

class _ImportedOmittedVerse {
  const _ImportedOmittedVerse(this.chapter, this.number, this.note);

  final int chapter;
  final int number;
  final String note;

  factory _ImportedOmittedVerse.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'An omitted verse record must be a JSON object.',
      );
    }
    final chapter = value['chapter'];
    final number = value['number'];
    final note = value['note'];
    if (chapter is! num ||
        number is! num ||
        !chapter.isFinite ||
        !number.isFinite ||
        chapter != chapter.roundToDouble() ||
        number != number.roundToDouble() ||
        chapter < 1 ||
        number < 1 ||
        note is! String ||
        note.trim().isEmpty) {
      throw const FormatException('An omitted verse record is invalid.');
    }
    return _ImportedOmittedVerse(
      chapter.toInt(),
      number.toInt(),
      note,
    );
  }
}
