import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../bible/domain/bible_verse.dart';
import '../domain/user_data_repository.dart';

class LocalUserDataRepository implements UserDataRepository {
  LocalUserDataRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> toggleSavedVerse(BibleVerse verse) async {
    await _database.transaction((transaction) async {
      final existing = await transaction.query(
        'bookmarks',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [verse.id],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await transaction.delete(
          'bookmarks',
          where: 'id = ?',
          whereArgs: [verse.id],
        );
        return;
      }
      await transaction.insert('bookmarks', {
        ..._verseFields(verse),
        'created_at': _now(),
      });
    });
  }

  @override
  Stream<List<Map<String, Object?>>> watchSavedVerses() =>
      _watchEntries('bookmarks', 'created_at');

  @override
  Stream<List<Map<String, Object?>>> watchHighlights() =>
      _watchEntries('highlights', 'created_at');

  @override
  Stream<List<Map<String, Object?>>> watchNotes() =>
      _watchEntries('notes', 'updated_at', includeNote: true);

  @override
  Future<void> saveNote(BibleVerse verse, String note) async {
    await _database.raw.insert(
      'notes',
      {
        ..._verseFields(verse),
        'note': note.trim(),
        'updated_at': _now(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _database.notifyChanged();
  }

  @override
  Future<void> toggleHighlight(BibleVerse verse) async {
    await _database.transaction((transaction) async {
      final existing = await transaction.query(
        'highlights',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [verse.id],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await transaction.delete(
          'highlights',
          where: 'id = ?',
          whereArgs: [verse.id],
        );
        return;
      }
      await transaction.insert('highlights', {
        ..._verseFields(verse),
        'color': '#E7C768',
        'created_at': _now(),
      });
    });
  }

  @override
  Future<void> saveReadingPosition(
    String bookId,
    int chapter, {
    String? translationId,
  }) async {
    if (chapter < 1) throw RangeError.value(chapter, 'chapter');
    final selectedTranslation = translationId ?? await _firstTranslationId();
    if (selectedTranslation == null) {
      throw StateError('No Bible edition is installed on this device.');
    }
    final now = DateTime.now();
    final timestamp = now.toUtc().toIso8601String();
    final date = _dateKey(now);
    await _database.transaction((transaction) async {
      final chapterExists = await transaction.query(
        'bible_books',
        columns: ['id'],
        where: 'translation_id = ? AND id = ? AND chapter_count >= ?',
        whereArgs: [selectedTranslation, bookId, chapter],
        limit: 1,
      );
      if (chapterExists.isEmpty) {
        throw StateError(
          'Cannot save a reading position for an uninstalled Bible chapter.',
        );
      }
      await transaction.insert(
        'reading_position',
        {
          'id': 1,
          'translation_id': selectedTranslation,
          'book_id': bookId,
          'chapter': chapter,
          'updated_at': timestamp,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await transaction.insert(
        'reading_history',
        {
          'read_date': date,
          'translation_id': selectedTranslation,
          'book_id': bookId,
          'chapter': chapter,
          'read_at': timestamp,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<Map<String, Object?>?> getReadingPosition() async {
    final rows = await _database.raw.query(
      'reading_position',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return {
      'translationId': row['translation_id'],
      'bookId': row['book_id'],
      'chapter': row['chapter'],
      'updatedAt': row['updated_at'],
    };
  }

  @override
  Stream<Map<String, Object?>?> watchReadingStats() =>
      _database.watch(_readingStats);

  Stream<List<Map<String, Object?>>> _watchEntries(
    String table,
    String timestampColumn, {
    bool includeNote = false,
  }) =>
      _database.watch(() async {
        final rows = await _database.raw.query(
          table,
          orderBy: '$timestampColumn DESC',
        );
        return rows
            .map((row) => _toEntry(row, table, includeNote))
            .toList(growable: false);
      });

  Map<String, Object?> _toEntry(
    Map<String, Object?> row,
    String table,
    bool includeNote,
  ) {
    final entry = <String, Object?>{
      'id': row['id'],
      'verseId': row['verse_id'],
      'translationId': row['translation_id'],
      'bookId': row['book_id'],
      'bookName': row['book_name'],
      'chapter': row['chapter'],
      'number': row['verse_number'],
      'text': row['text'],
      'reference': row['reference'],
    };
    if (table == 'bookmarks') entry['savedAt'] = row['created_at'];
    if (table == 'highlights') {
      entry['createdAt'] = row['created_at'];
      entry['color'] = row['color'];
    }
    if (table == 'notes') {
      entry['updatedAt'] = row['updated_at'];
      if (includeNote) entry['note'] = row['note'];
    }
    return entry;
  }

  Future<Map<String, Object?>?> _readingStats() async {
    final rows = await _database.raw.rawQuery(
      'SELECT DISTINCT read_date FROM reading_history ORDER BY read_date DESC',
    );
    final dates = rows.map((row) => row['read_date']! as String).toList();
    var streakDays = 0;
    if (dates.isNotEmpty) {
      final today = _dateKey(DateTime.now());
      final yesterday =
          _dateKey(DateTime.now().subtract(const Duration(days: 1)));
      if (dates.first == today || dates.first == yesterday) {
        var expected = DateTime.parse('${dates.first}T00:00:00Z');
        for (final date in dates) {
          if (date != _dateKey(expected)) break;
          streakDays++;
          expected = expected.subtract(const Duration(days: 1));
        }
      }
    }
    return {
      'streakDays': streakDays,
      'readingDays': dates.length,
    };
  }

  Map<String, Object?> _verseFields(BibleVerse verse) => {
        'id': verse.id,
        'verse_id': verse.id,
        'translation_id': verse.translationId,
        'book_id': verse.bookId,
        'book_name': verse.bookName,
        'chapter': verse.chapter,
        'verse_number': verse.number,
        'text': verse.text,
        'reference': verse.reference,
      };

  Future<String?> _firstTranslationId() async {
    final rows = await _database.raw.query(
      'bible_translations',
      columns: ['id'],
      orderBy: 'position',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['id']! as String;
  }

  String _dateKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _now() => DateTime.now().toUtc().toIso8601String();
}
