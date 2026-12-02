import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('watch streams support concurrent subscribers and refreshes', () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-watch-stream-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'watch.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });

    var loads = 0;
    final stream = database.watch(() async => ++loads);
    final firstValues = <int>[];
    final secondValues = <int>[];
    final firstSubscription = stream.listen(firstValues.add);
    final secondSubscription = stream.listen(secondValues.add);
    addTearDown(firstSubscription.cancel);
    addTearDown(secondSubscription.cancel);

    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(stream.isBroadcast, isTrue);
    expect(firstValues, hasLength(1));
    expect(secondValues, hasLength(1));

    database.notifyChanged();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(firstValues, hasLength(2));
    expect(secondValues, hasLength(2));
  });

  test('phase 6 migration seeds plans and preserves existing v3 data',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-v3-upgrade-');
    final databasePath = path.join(directory.path, 'v3.sqlite3');
    addTearDown(() => directory.delete(recursive: true));

    final versionThree = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
      version: 3,
    );
    await versionThree.raw.insert('reading_plans', {
      'id': 'user-plan',
      'title': 'Existing plan',
      'description': 'Keep this row',
      'duration_days': 5,
      'day_count': 5,
    });
    await versionThree.raw.insert('notes', {
      'id': 'saved-note',
      'owner_id': 'local',
      'verse_id': 'engwebp:john:3:16',
      'translation_id': 'engwebp',
      'book_id': 'john',
      'book_name': 'John',
      'chapter': 3,
      'verse_number': 16,
      'text': 'Bible text',
      'reference': 'John 3:16',
      'note': 'Preserve during the new migration',
      'updated_at': '2026-01-02T00:00:00.000Z',
    });
    await versionThree.close();

    final upgraded = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(upgraded.close);
    final plans = await upgraded.raw.query(
      'reading_plans',
      orderBy: 'duration_days',
    );
    expect(plans.map((row) => row['id']), [
      'user-plan',
      'plan_7_gospels',
      'plan_30_gospels',
      'plan_90_bible',
    ]);
    expect(
      (await upgraded.raw.query('notes')).single['note'],
      'Preserve during the new migration',
    );
    expect(await upgraded.raw.query('bible_verse_search'), isEmpty);
  });

  test('upgrades v2 private records and outbox into local account namespace',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-v2-upgrade-');
    final databasePath = path.join(directory.path, 'v2.sqlite3');
    addTearDown(() => directory.delete(recursive: true));

    final versionTwo = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
      version: 2,
    );
    await versionTwo.raw.insert('notes', {
      'id': 'engwebp:john:3:16',
      'verse_id': 'engwebp:john:3:16',
      'translation_id': 'engwebp',
      'book_id': 'john',
      'book_name': 'John',
      'chapter': 3,
      'verse_number': 16,
      'text': 'Bible text remains local',
      'reference': 'John 3:16',
      'note': 'Preserve this private note',
      'updated_at': '2026-01-02T00:00:00.000Z',
    });
    await versionTwo.raw.insert('user_preferences', {
      'key': 'locale',
      'value': 'it',
      'updated_at': '2026-01-02T00:00:00.000Z',
    });
    await versionTwo.raw.insert('sync_outbox', {
      'operation_id': 'stable-existing-op',
      'owner_id': 'local',
      'entity_type': 'note',
      'entity_id': 'engwebp:john:3:16',
      'operation_type': 'upsert',
      'payload': '{"note":"queued"}',
      'created_at': '2026-01-02T00:00:00.000Z',
      'attempt_count': 2,
      'next_attempt_at': '2026-01-02T00:00:02.000Z',
      'last_error': 'TransientFailure',
    });
    await versionTwo.close();

    final upgraded = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(upgraded.close);
    final note = (await upgraded.raw.query('notes')).single;
    expect(note['owner_id'], 'local');
    expect(note['note'], 'Preserve this private note');
    expect(note['text'], 'Bible text remains local');
    final preference = (await upgraded.raw.query('account_preferences')).single;
    expect(preference['owner_id'], 'local');
    expect(preference['value'], 'it');
    final outbox = (await upgraded.raw.query('sync_outbox')).single;
    expect(outbox['operation_id'], 'stable-existing-op');
    expect(outbox['status'], 'pending');
    expect(outbox['attempt_count'], 2);
    expect(await upgraded.raw.query('local_accounts'), hasLength(1));
    expect(
      (await upgraded.raw.query(
        'app_state',
        where: 'key = ?',
        whereArgs: ['active_owner_id'],
      ))
          .single['value'],
      'local',
    );
  });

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
