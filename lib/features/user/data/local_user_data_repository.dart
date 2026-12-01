import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/local_sync_outbox.dart';
import '../../bible/domain/bible_verse.dart';
import '../domain/user_data_repository.dart';

class LocalUserDataRepository implements UserDataRepository {
  LocalUserDataRepository(this._database) : _outbox = const LocalSyncOutbox();

  final AppDatabase _database;
  final LocalSyncOutbox _outbox;

  @override
  Future<void> toggleSavedVerse(BibleVerse verse) async {
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final rowId = _rowId(ownerId, verse.id);
      final existing = await transaction.query(
        'bookmarks',
        columns: ['id'],
        where: 'id = ? AND owner_id = ?',
        whereArgs: [rowId, ownerId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await transaction.delete(
          'bookmarks',
          where: 'id = ?',
          whereArgs: [rowId],
        );
        final deletedAt = _now();
        await _outbox.enqueue(
          transaction,
          ownerId: ownerId,
          entityType: 'bookmark',
          entityId: verse.id,
          operationType: 'delete',
          payload: {'verseId': verse.id, 'deletedAt': deletedAt},
          revision: deletedAt,
        );
        return;
      }
      final createdAt = _now();
      final fields = {
        ..._verseFields(verse, ownerId),
        'created_at': createdAt,
      };
      await transaction.insert('bookmarks', fields);
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'bookmark',
        entityId: verse.id,
        operationType: 'upsert',
        payload: {
          ..._syncVerseFields(verse),
          'createdAt': createdAt,
        },
        revision: createdAt,
      );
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
    final normalized = note.trim();
    if (normalized.length > 10000) {
      throw ArgumentError.value(
        note,
        'note',
        'Note must not exceed 10000 characters.',
      );
    }
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final updatedAt = _now();
      await transaction.insert(
        'notes',
        {
          ..._verseFields(verse, ownerId),
          'note': normalized,
          'updated_at': updatedAt,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'note',
        entityId: verse.id,
        operationType: 'upsert',
        payload: {
          ..._syncVerseFields(verse),
          'note': normalized,
          'updatedAt': updatedAt,
        },
        revision: updatedAt,
      );
    });
  }

  @override
  Future<void> toggleHighlight(BibleVerse verse) async {
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final rowId = _rowId(ownerId, verse.id);
      final existing = await transaction.query(
        'highlights',
        columns: ['id'],
        where: 'id = ? AND owner_id = ?',
        whereArgs: [rowId, ownerId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await transaction.delete(
          'highlights',
          where: 'id = ?',
          whereArgs: [rowId],
        );
        final deletedAt = _now();
        await _outbox.enqueue(
          transaction,
          ownerId: ownerId,
          entityType: 'highlight',
          entityId: verse.id,
          operationType: 'delete',
          payload: {'verseId': verse.id, 'deletedAt': deletedAt},
          revision: deletedAt,
        );
        return;
      }
      final createdAt = _now();
      await transaction.insert('highlights', {
        ..._verseFields(verse, ownerId),
        'color': '#E7C768',
        'created_at': createdAt,
      });
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'highlight',
        entityId: verse.id,
        operationType: 'upsert',
        payload: {
          ..._syncVerseFields(verse),
          'color': '#E7C768',
          'createdAt': createdAt,
        },
        revision: createdAt,
      );
    });
  }

  @override
  Future<void> saveHighlight(BibleVerse verse, String color) async {
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(color)) {
      throw ArgumentError.value(color, 'color', 'Expected a six-digit hex.');
    }
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final createdAt = _now();
      await transaction.insert(
        'highlights',
        {
          ..._verseFields(verse, ownerId),
          'color': color.toUpperCase(),
          'created_at': createdAt,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'highlight',
        entityId: verse.id,
        operationType: 'upsert',
        payload: {
          ..._syncVerseFields(verse),
          'color': color.toUpperCase(),
          'createdAt': createdAt,
        },
        revision: createdAt,
      );
    });
  }

  @override
  Future<void> deleteSavedVerse(BibleVerse verse) =>
      _deletePrivateRecord('bookmarks', 'bookmark', verse);

  @override
  Future<void> deleteHighlight(BibleVerse verse) =>
      _deletePrivateRecord('highlights', 'highlight', verse);

  @override
  Future<void> deleteNote(BibleVerse verse) =>
      _deletePrivateRecord('notes', 'note', verse);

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
      final ownerId = await _activeOwner(transaction);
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
        'account_reading_position',
        {
          'owner_id': ownerId,
          'translation_id': selectedTranslation,
          'book_id': bookId,
          'chapter': chapter,
          'updated_at': timestamp,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await transaction.insert(
        'account_reading_history',
        {
          'owner_id': ownerId,
          'read_date': date,
          'translation_id': selectedTranslation,
          'book_id': bookId,
          'chapter': chapter,
          'read_at': timestamp,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'reading_position',
        entityId: 'current',
        operationType: 'upsert',
        payload: {
          'translationId': selectedTranslation,
          'bookId': bookId,
          'chapter': chapter,
          'updatedAt': timestamp,
        },
        revision: timestamp,
      );
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'reading_history',
        entityId: '$date:$selectedTranslation:$bookId:$chapter',
        operationType: 'upsert',
        payload: {
          'readDate': date,
          'translationId': selectedTranslation,
          'bookId': bookId,
          'chapter': chapter,
          'readAt': timestamp,
        },
        revision: timestamp,
      );
    });
  }

  @override
  Future<Map<String, Object?>?> getReadingPosition() async {
    final ownerId = await _activeOwner();
    final rows = await _database.raw.query(
      'account_reading_position',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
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
        final ownerId = await _activeOwner();
        final rows = await _database.raw.query(
          table,
          where: 'owner_id = ?',
          whereArgs: [ownerId],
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
    final ownerId = await _activeOwner();
    final rows = await _database.raw.rawQuery(
      'SELECT DISTINCT read_date FROM account_reading_history '
      'WHERE owner_id = ? ORDER BY read_date DESC',
      [ownerId],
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

  Map<String, Object?> _verseFields(BibleVerse verse, String ownerId) => {
        'id': _rowId(ownerId, verse.id),
        'owner_id': ownerId,
        'verse_id': verse.id,
        'translation_id': verse.translationId,
        'book_id': verse.bookId,
        'book_name': verse.bookName,
        'chapter': verse.chapter,
        'verse_number': verse.number,
        'text': verse.text,
        'reference': verse.reference,
      };

  Map<String, Object?> _syncVerseFields(BibleVerse verse) => {
        'verseId': verse.id,
        'translationId': verse.translationId,
        'bookId': verse.bookId,
        'bookName': verse.bookName,
        'chapter': verse.chapter,
        'number': verse.number,
        'reference': verse.reference,
      };

  String _rowId(String ownerId, String id) =>
      ownerId == 'local' ? id : '$ownerId::$id';

  Future<void> _deletePrivateRecord(
    String table,
    String entityType,
    BibleVerse verse,
  ) async {
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      await transaction.delete(
        table,
        where: 'id = ? AND owner_id = ?',
        whereArgs: [_rowId(ownerId, verse.id), ownerId],
      );
      final deletedAt = _now();
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: entityType,
        entityId: verse.id,
        operationType: 'delete',
        payload: {'verseId': verse.id, 'deletedAt': deletedAt},
        revision: deletedAt,
      );
    });
  }

  Future<String> _activeOwner([Transaction? transaction]) async {
    final rows = transaction == null
        ? await _database.raw.query(
            'app_state',
            columns: ['value'],
            where: 'key = ?',
            whereArgs: ['active_owner_id'],
            limit: 1,
          )
        : await transaction.query(
            'app_state',
            columns: ['value'],
            where: 'key = ?',
            whereArgs: ['active_owner_id'],
            limit: 1,
          );
    if (rows.isEmpty) throw StateError('No active local identity is set.');
    final ownerId = rows.single['value']! as String;
    final accounts = transaction == null
        ? await _database.raw.query(
            'local_accounts',
            columns: ['deletion_state'],
            where: 'id = ?',
            whereArgs: [ownerId],
            limit: 1,
          )
        : await transaction.query(
            'local_accounts',
            columns: ['deletion_state'],
            where: 'id = ?',
            whereArgs: [ownerId],
            limit: 1,
          );
    if (accounts.isEmpty || accounts.single['deletion_state'] != 'active') {
      throw StateError('The selected local identity is not active.');
    }
    return ownerId;
  }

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
