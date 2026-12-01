import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._(this._database);

  static const schemaVersion = 2;

  final Database _database;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Database get raw => _database;

  static Future<AppDatabase> open({
    String? databasePath,
    DatabaseFactory? factory,
    @visibleForTesting int version = schemaVersion,
  }) async {
    if (version < 1 || version > schemaVersion) {
      throw ArgumentError.value(version, 'version', 'Unsupported schema');
    }

    final factoryToUse = factory ?? databaseFactory;
    final resolvedPath = databasePath ??
        path.join(
          await factoryToUse.getDatabasesPath(),
          'bible_ai.sqlite3',
        );
    final database = await factoryToUse.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (database) => database.execute('PRAGMA foreign_keys = ON'),
        onCreate: (database, version) => _migrate(database, 0, version),
        onUpgrade: _migrate,
        onDowngrade: (database, oldVersion, newVersion) async {
          throw StateError(
            'Database downgrade from $oldVersion to $newVersion is not '
            'supported. Existing user data was not modified.',
          );
        },
      ),
    );
    return AppDatabase._(database);
  }

  Stream<T> watch<T>(Future<T> Function() load) async* {
    final changes = _changes.stream;
    yield await load();
    await for (final _ in changes) {
      yield await load();
    }
  }

  Future<T> transaction<T>(Future<T> Function(Transaction) action) async {
    final result = await _database.transaction<T>(action);
    notifyChanged();
    return result;
  }

  void notifyChanged() => _changes.add(null);

  Future<String?> readPreference(String key) async {
    final rows = await _database.query(
      'user_preferences',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> writePreference(String key, String value) async {
    await _database.insert(
      'user_preferences',
      {
        'key': key,
        'value': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    notifyChanged();
  }

  Future<void> close() async {
    await _database.close();
    await _changes.close();
  }

  static Future<void> _migrate(
    DatabaseExecutor database,
    int oldVersion,
    int newVersion,
  ) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      switch (version) {
        case 1:
          await _createVersionOne(database);
          break;
        case 2:
          await _createVersionTwo(database);
          break;
        default:
          throw StateError(
              'No database migration exists for version $version.');
      }
    }
  }

  static Future<void> _createVersionOne(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE bible_translations (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        language_code TEXT NOT NULL,
        position INTEGER NOT NULL,
        source_url TEXT NOT NULL,
        source_version TEXT NOT NULL,
        source_hash TEXT NOT NULL,
        license_name TEXT NOT NULL,
        license_text TEXT NOT NULL,
        attribution TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE bible_books (
        translation_id TEXT NOT NULL,
        id TEXT NOT NULL,
        name TEXT NOT NULL,
        testament TEXT NOT NULL,
        chapter_count INTEGER NOT NULL CHECK (chapter_count > 0),
        position INTEGER NOT NULL,
        PRIMARY KEY (translation_id, id),
        FOREIGN KEY (translation_id) REFERENCES bible_translations(id)
      )
    ''');
    await database.execute('''
      CREATE TABLE bible_verses (
        id TEXT PRIMARY KEY NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        book_name TEXT NOT NULL,
        book_position INTEGER NOT NULL,
        chapter INTEGER NOT NULL CHECK (chapter > 0),
        number INTEGER NOT NULL CHECK (number > 0),
        text TEXT NOT NULL,
        audio_url TEXT,
        UNIQUE (translation_id, book_id, chapter, number)
      )
    ''');
    await database.execute('''
      CREATE INDEX bible_verses_chapter_order
      ON bible_verses (translation_id, book_id, chapter, number)
    ''');
    await database.execute('''
      CREATE INDEX bible_verses_canon_order
      ON bible_verses (translation_id, book_position, chapter, number)
    ''');
    await database.execute('''
      CREATE TABLE bible_omitted_verses (
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        number INTEGER NOT NULL,
        source_note TEXT NOT NULL,
        PRIMARY KEY (translation_id, book_id, chapter, number)
      )
    ''');
    await database.execute('''
      CREATE TABLE bible_references (
        id TEXT PRIMARY KEY NOT NULL,
        source_verse_id TEXT NOT NULL,
        target_verse_id TEXT NOT NULL,
        source TEXT NOT NULL,
        note TEXT
      )
    ''');
    await database.execute('''
      CREATE TABLE imported_resources (
        resource_id TEXT PRIMARY KEY NOT NULL,
        resource_type TEXT NOT NULL,
        source_url TEXT NOT NULL,
        source_version TEXT NOT NULL,
        source_hash TEXT NOT NULL,
        record_count INTEGER NOT NULL,
        imported_at TEXT NOT NULL,
        metadata_json TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE user_profile (
        id TEXT PRIMARY KEY NOT NULL,
        display_name TEXT,
        email TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.insert('user_profile', {
      'id': 'local',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    await database.execute('''
      CREATE TABLE user_preferences (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE reading_position (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE reading_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        read_date TEXT NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        read_at TEXT NOT NULL,
        UNIQUE (read_date, translation_id, book_id, chapter)
      )
    ''');
    await database.execute('''
      CREATE INDEX reading_history_date ON reading_history (read_date DESC)
    ''');
    await database.execute('''
      CREATE TABLE bookmarks (
        id TEXT PRIMARY KEY NOT NULL,
        verse_id TEXT NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        book_name TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        verse_number INTEGER NOT NULL,
        text TEXT NOT NULL,
        reference TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE highlights (
        id TEXT PRIMARY KEY NOT NULL,
        verse_id TEXT NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        book_name TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        verse_number INTEGER NOT NULL,
        text TEXT NOT NULL,
        reference TEXT NOT NULL,
        color TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY NOT NULL,
        verse_id TEXT NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        book_name TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        verse_number INTEGER NOT NULL,
        text TEXT NOT NULL,
        reference TEXT NOT NULL,
        note TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE reading_plans (
        id TEXT PRIMARY KEY NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        duration_days INTEGER NOT NULL CHECK (duration_days > 0),
        day_count INTEGER NOT NULL CHECK (day_count > 0)
      )
    ''');
    await database.execute('''
      CREATE TABLE reading_plan_sessions (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        plan_id TEXT NOT NULL,
        started_at TEXT NOT NULL,
        FOREIGN KEY (plan_id) REFERENCES reading_plans(id)
      )
    ''');
    await database.execute('''
      CREATE TABLE reading_plan_progress (
        plan_id TEXT NOT NULL,
        day INTEGER NOT NULL CHECK (day > 0),
        completed_at TEXT NOT NULL,
        PRIMARY KEY (plan_id, day),
        FOREIGN KEY (plan_id) REFERENCES reading_plans(id)
      )
    ''');
    await database.execute('''
      CREATE TABLE reading_reminders (
        id TEXT PRIMARY KEY NOT NULL,
        plan_id TEXT,
        enabled INTEGER NOT NULL CHECK (enabled IN (0, 1)),
        local_time TEXT NOT NULL,
        weekday_mask INTEGER NOT NULL,
        FOREIGN KEY (plan_id) REFERENCES reading_plans(id)
      )
    ''');
    await database.execute('''
      CREATE TABLE prayers (
        id TEXT PRIMARY KEY NOT NULL,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE prayer_answers (
        id TEXT PRIMARY KEY NOT NULL,
        prayer_id TEXT NOT NULL,
        note TEXT NOT NULL,
        answered_at TEXT NOT NULL,
        FOREIGN KEY (prayer_id) REFERENCES prayers(id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE content_cache (
        cache_key TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT NOT NULL,
        payload TEXT NOT NULL,
        cached_at TEXT NOT NULL,
        expires_at TEXT
      )
    ''');
    await database.execute('''
      CREATE TABLE sync_outbox (
        operation_id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation_type TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at TEXT NOT NULL,
        attempt_count INTEGER NOT NULL DEFAULT 0,
        next_attempt_at TEXT,
        last_error TEXT
      )
    ''');
    await database.execute('''
      CREATE TABLE sync_tombstones (
        owner_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation_id TEXT NOT NULL,
        deleted_at TEXT NOT NULL,
        PRIMARY KEY (owner_id, entity_type, entity_id)
      )
    ''');
  }

  static Future<void> _createVersionTwo(DatabaseExecutor database) async {
    await database.execute('''
      CREATE VIRTUAL TABLE bible_verses_fts USING fts4(
        text,
        tokenize=unicode61 'remove_diacritics=2'
      )
    ''');
    await database.execute('''
      CREATE TRIGGER bible_verses_fts_insert
      AFTER INSERT ON bible_verses BEGIN
        INSERT INTO bible_verses_fts(docid, text)
        VALUES (new.rowid, new.text);
      END
    ''');
    await database.execute('''
      CREATE TRIGGER bible_verses_fts_delete
      AFTER DELETE ON bible_verses BEGIN
        DELETE FROM bible_verses_fts WHERE docid = old.rowid;
      END
    ''');
    await database.execute('''
      CREATE TRIGGER bible_verses_fts_update
      AFTER UPDATE OF text ON bible_verses BEGIN
        DELETE FROM bible_verses_fts WHERE docid = old.rowid;
        INSERT INTO bible_verses_fts(docid, text)
        VALUES (new.rowid, new.text);
      END
    ''');
    await database.execute('''
      INSERT INTO bible_verses_fts(docid, text)
      SELECT rowid, text FROM bible_verses
    ''');
  }
}
