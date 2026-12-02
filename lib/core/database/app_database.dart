import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common/sqlite_api.dart';

import 'platform_database_factory.dart';
import 'platform_fts4_support.dart';
import '../sync/local_sync_outbox.dart';

class AppDatabase {
  AppDatabase._(this._database);

  static const schemaVersion = 4;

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

    final factoryToUse = factory ?? platformDatabaseFactory;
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

  Stream<T> watch<T>(Future<T> Function() load) => Stream<T>.multi(
        (controller) {
          var cancelled = false;
          var refreshQueue = Future<void>.value();
          late final StreamSubscription<void> changes;

          void refresh() {
            refreshQueue = refreshQueue.then((_) async {
              if (cancelled) return;
              try {
                final value = await load();
                if (!cancelled) controller.add(value);
              } catch (error, stackTrace) {
                if (!cancelled) controller.addError(error, stackTrace);
              }
            });
          }

          changes = _changes.stream.listen((_) => refresh());
          controller.onCancel = () async {
            cancelled = true;
            await changes.cancel();
          };
          refresh();
        },
        isBroadcast: true,
      );

  Future<T> transaction<T>(Future<T> Function(Transaction) action) async {
    final result = await _database.transaction<T>(action);
    notifyChanged();
    return result;
  }

  void notifyChanged() => _changes.add(null);

  Future<String?> readPreference(String key) async {
    final ownerId = await _activeOwner();
    final rows = await _database.query(
      'account_preferences',
      columns: ['value'],
      where: 'owner_id = ? AND key = ?',
      whereArgs: [ownerId, key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> writePreference(String key, String value) async {
    await transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final updatedAt = DateTime.now().toUtc().toIso8601String();
      await transaction.insert(
        'account_preferences',
        {
          'owner_id': ownerId,
          'key': key,
          'value': value,
          'updated_at': updatedAt,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await const LocalSyncOutbox().enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'preference',
        entityId: key,
        operationType: 'upsert',
        payload: {'key': key, 'value': value, 'updatedAt': updatedAt},
        revision: updatedAt,
      );
    });
  }

  Future<String> _activeOwner([Transaction? transaction]) async {
    final rows = transaction == null
        ? await _database.query(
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
    final account = transaction == null
        ? await _database.query(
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
    if (account.isEmpty || account.single['deletion_state'] != 'active') {
      throw StateError('The selected local identity is not active.');
    }
    return ownerId;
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
        case 3:
          await _createVersionThree(database);
          break;
        case 4:
          await _createVersionFour(database);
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
    if (!platformSupportsFts4) {
      await database.execute('''
        CREATE VIEW bible_verses_fts AS
        SELECT rowid AS docid, text FROM bible_verses
      ''');
      return;
    }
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

  static Future<void> _createVersionThree(DatabaseExecutor database) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await database.execute('''
      CREATE TABLE local_accounts (
        id TEXT PRIMARY KEY NOT NULL,
        kind TEXT NOT NULL CHECK (kind IN ('local', 'cloud')),
        remote_uid TEXT UNIQUE,
        created_at TEXT NOT NULL,
        linked_at TEXT,
        deletion_state TEXT NOT NULL DEFAULT 'active'
          CHECK (deletion_state IN ('active', 'pending', 'confirmed'))
      )
    ''');
    await database.insert('local_accounts', {
      'id': 'local',
      'kind': 'local',
      'created_at': now,
    });
    await database.execute('''
      CREATE TABLE app_state (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL
      )
    ''');
    await database.insert('app_state', {
      'key': 'active_owner_id',
      'value': 'local',
    });

    for (final table in const [
      'bookmarks',
      'highlights',
      'notes',
      'reading_history',
      'reading_position',
      'reading_reminders',
      'prayers',
      'prayer_answers',
      'reading_plan_sessions',
      'reading_plan_progress',
      'user_preferences',
    ]) {
      await database.execute(
        "ALTER TABLE $table ADD COLUMN owner_id TEXT NOT NULL DEFAULT 'local'",
      );
    }

    await database.execute('''
      CREATE TABLE account_reading_position (
        owner_id TEXT PRIMARY KEY NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      INSERT INTO account_reading_position
        (owner_id, translation_id, book_id, chapter, updated_at)
      SELECT 'local', translation_id, book_id, chapter, updated_at
      FROM reading_position WHERE id = 1
    ''');
    await database.execute('''
      CREATE TABLE account_reading_history (
        owner_id TEXT NOT NULL,
        read_date TEXT NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        chapter INTEGER NOT NULL,
        read_at TEXT NOT NULL,
        PRIMARY KEY (owner_id, read_date, translation_id, book_id, chapter)
      )
    ''');
    await database.execute('''
      INSERT INTO account_reading_history
        (owner_id, read_date, translation_id, book_id, chapter, read_at)
      SELECT 'local', read_date, translation_id, book_id, chapter, read_at
      FROM reading_history
    ''');
    await database.execute('''
      CREATE INDEX account_reading_history_date
      ON account_reading_history (owner_id, read_date DESC)
    ''');
    await database.execute('''
      CREATE TABLE account_plan_sessions (
        owner_id TEXT PRIMARY KEY NOT NULL,
        plan_id TEXT NOT NULL,
        started_at TEXT NOT NULL,
        FOREIGN KEY (plan_id) REFERENCES reading_plans(id)
      )
    ''');
    await database.execute('''
      INSERT INTO account_plan_sessions (owner_id, plan_id, started_at)
      SELECT 'local', plan_id, started_at FROM reading_plan_sessions
    ''');
    await database.execute('''
      CREATE TABLE account_plan_progress (
        owner_id TEXT NOT NULL,
        plan_id TEXT NOT NULL,
        day INTEGER NOT NULL CHECK (day > 0),
        completed_at TEXT NOT NULL,
        PRIMARY KEY (owner_id, plan_id, day),
        FOREIGN KEY (plan_id) REFERENCES reading_plans(id)
      )
    ''');
    await database.execute('''
      INSERT INTO account_plan_progress (owner_id, plan_id, day, completed_at)
      SELECT 'local', plan_id, day, completed_at FROM reading_plan_progress
    ''');
    await database.execute('''
      CREATE TABLE account_preferences (
        owner_id TEXT NOT NULL,
        key TEXT NOT NULL,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (owner_id, key)
      )
    ''');
    await database.execute('''
      INSERT INTO account_preferences (owner_id, key, value, updated_at)
      SELECT 'local', key, value, updated_at FROM user_preferences
    ''');

    await database.execute('''
      ALTER TABLE sync_outbox
      ADD COLUMN status TEXT NOT NULL DEFAULT 'pending'
    ''');
    await database.execute('''
      CREATE INDEX sync_outbox_ready
      ON sync_outbox (owner_id, status, next_attempt_at, created_at)
    ''');
    await database.execute('''
      CREATE TABLE sync_conflicts (
        conflict_id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation_id TEXT NOT NULL,
        local_payload TEXT NOT NULL,
        remote_payload TEXT NOT NULL,
        detected_at TEXT NOT NULL,
        FOREIGN KEY (operation_id) REFERENCES sync_outbox(operation_id)
          ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE sync_state (
        owner_id TEXT PRIMARY KEY NOT NULL,
        last_error TEXT,
        last_attempt_at TEXT
      )
    ''');
  }

  static Future<void> _createVersionFour(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE bible_verse_search (
        verse_id TEXT PRIMARY KEY NOT NULL,
        translation_id TEXT NOT NULL,
        book_id TEXT NOT NULL,
        normalized_text TEXT NOT NULL,
        FOREIGN KEY (verse_id) REFERENCES bible_verses(id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE INDEX bible_verse_search_translation_book
      ON bible_verse_search (translation_id, book_id)
    ''');
    const plans = [
      {
        'id': 'plan_7_gospels',
        'title': 'plan_7_gospels',
        'description': '7',
        'duration_days': 7,
        'day_count': 7,
      },
      {
        'id': 'plan_30_gospels',
        'title': 'plan_30_gospels',
        'description': '30',
        'duration_days': 30,
        'day_count': 30,
      },
      {
        'id': 'plan_90_bible',
        'title': 'plan_90_bible',
        'description': '90',
        'duration_days': 90,
        'day_count': 90,
      },
    ];
    for (final plan in plans) {
      await database.insert(
        'reading_plans',
        plan,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }
}
