import 'dart:convert';
import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/core/database/bundled_bible_importer.dart';
import 'package:bible_ai/core/sync/local_sync_coordinator.dart';
import 'package:bible_ai/features/auth/data/local_identity_repository.dart';
import 'package:bible_ai/features/bible/data/local_bible_repository.dart';
import 'package:bible_ai/features/profile/data/local_account_data_repository.dart';
import 'package:bible_ai/features/user/data/local_user_data_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('export contains only current owner data and omits verse text',
      () async {
    final harness = await _AccountHarness.create();
    addTearDown(harness.close);
    final verse = harness.verse;

    await harness.userData.toggleSavedVerse(verse);
    await harness.userData.saveNote(verse, 'My private reflection');
    await harness.database.raw.insert('reading_reminders', {
      'id': 'reminder-local',
      'plan_id': null,
      'enabled': 1,
      'local_time': '08:30',
      'weekday_mask': 127,
      'owner_id': 'local',
    });
    final localExport =
        jsonDecode(await harness.accountData.exportCurrentAccountJson())
            as Map<String, dynamic>;
    expect(localExport['notes'], hasLength(1));
    expect(
      (localExport['notes'] as List).single['note'],
      'My private reflection',
    );
    expect(jsonEncode(localExport), contains('My private reflection'));
    expect(jsonEncode(localExport), isNot(contains(verse.text)));
    expect(jsonEncode(localExport), isNot(contains('remoteUid')));
    expect(localExport['readingReminders'], hasLength(1));

    await harness.identity.activateRemoteAccount('second-user');
    final secondExport =
        jsonDecode(await harness.accountData.exportCurrentAccountJson())
            as Map<String, dynamic>;
    expect(secondExport['notes'], isEmpty);
    expect(secondExport['bookmarks'], isEmpty);
  });

  test('offline deletion clears local data and retries cloud tombstone safely',
      () async {
    final harness = await _AccountHarness.create();
    addTearDown(harness.close);
    await harness.identity.linkCurrentAccount('deleting-user');
    final ownerId = await harness.identity.activeOwnerId;
    await harness.userData.toggleSavedVerse(harness.verse);
    await harness.userData.saveNote(harness.verse, 'Delete me locally');
    await harness.database.raw.insert('reading_plans', {
      'id': 'delete-plan',
      'title': 'Delete plan',
      'description': '',
      'duration_days': 1,
      'day_count': 1,
    });
    await harness.database.raw.insert('reading_plan_progress', {
      'plan_id': 'delete-plan',
      'day': 1,
      'completed_at': '2026-12-01T10:00:00.000Z',
      'owner_id': ownerId,
    });
    await harness.database.raw.insert('reading_reminders', {
      'id': 'delete-reminder',
      'plan_id': 'delete-plan',
      'enabled': 1,
      'local_time': '08:30',
      'weekday_mask': 127,
      'owner_id': ownerId,
    });
    await harness.database.raw.insert('prayers', {
      'id': 'prayer-1',
      'owner_id': ownerId,
      'title': 'Private prayer',
      'content': 'Delete this too',
      'status': 'active',
      'created_at': '2026-12-01T10:00:00.000Z',
      'updated_at': '2026-12-01T10:00:00.000Z',
    });

    final requestedOwner =
        await harness.accountData.requestCurrentAccountDeletion();
    expect(requestedOwner, ownerId);
    expect(await harness.accountData.hasPendingCloudDeletion(ownerId), isTrue);
    for (final table in const [
      'bookmarks',
      'notes',
      'prayers',
      'reading_plan_progress',
      'reading_reminders',
    ]) {
      expect(
        await harness.database.raw.query(
          table,
          where: 'owner_id = ?',
          whereArgs: [ownerId],
        ),
        isEmpty,
      );
    }
    final deletion = await harness.database.raw.query('sync_outbox');
    expect(deletion, hasLength(1));
    expect(deletion.single['entity_type'], 'account_deletion');
    expect(deletion.single['operation_type'], 'delete');
    expect(deletion.single['payload'], isNot(contains('Delete me locally')));

    await harness.identity.switchToLocalOnly();
    final cleanLocalOwner = await harness.identity.activeOwnerId;
    await harness.identity.activateRemoteAccount('deleting-user');
    expect(await harness.identity.activeOwnerId, ownerId);
    expect(
      await harness.database.raw.query(
        'notes',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
      ),
      isEmpty,
    );

    final clock = _MutableClock(DateTime.utc(2026, 12, 1));
    final transport = _DeletionTransport()..failNext = true;
    final coordinator = LocalSyncCoordinator(
      database: harness.database,
      identity: harness.identity,
      transport: transport,
      clock: clock.call,
    );
    expect((await coordinator.runOnce()).retried, 1);
    expect(await harness.accountData.hasPendingCloudDeletion(ownerId), isTrue);
    clock.advance(const Duration(seconds: 3));
    expect((await coordinator.runOnce()).delivered, 1);
    expect(transport.fetchCount, 0);
    expect(await harness.accountData.hasPendingCloudDeletion(ownerId), isFalse);
    expect(await harness.database.raw.query('sync_outbox'), isEmpty);

    await harness.identity.switchToLocalOnly();
    expect(await harness.identity.activeOwnerId, cleanLocalOwner);
  });
}

class _AccountHarness {
  _AccountHarness(
    this.directory,
    this.database,
    this.identity,
    this.userData,
    this.accountData,
    this.verse,
  );

  final Directory directory;
  final AppDatabase database;
  final LocalIdentityRepository identity;
  final LocalUserDataRepository userData;
  final LocalAccountDataRepository accountData;
  final dynamic verse;

  static Future<_AccountHarness> create() async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-account-data-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'account.sqlite3'),
      factory: databaseFactoryFfi,
    );
    await BundledBibleImporter(database).importApprovedTranslation();
    final verses =
        await LocalBibleRepository(database).getChapter('engwebp', 'john', 3);
    return _AccountHarness(
      directory,
      database,
      LocalIdentityRepository(database),
      LocalUserDataRepository(database),
      LocalAccountDataRepository(database),
      verses.first,
    );
  }

  Future<void> close() async {
    await database.close();
    await directory.delete(recursive: true);
  }
}

class _MutableClock {
  _MutableClock(this.value);
  DateTime value;
  DateTime call() => value;
  void advance(Duration duration) => value = value.add(duration);
}

class _DeletionTransport implements SyncTransport {
  bool failNext = false;
  int fetchCount = 0;

  @override
  Future<void> apply(
    SyncOperation operation, {
    required String remoteUid,
  }) async {
    if (failNext) {
      failNext = false;
      throw StateError('offline');
    }
    expect(operation.entityType, 'account_deletion');
    expect(remoteUid, 'deleting-user');
  }

  @override
  Future<List<Map<String, Object?>>> fetchRecords({
    required String remoteUid,
  }) async {
    fetchCount++;
    return const [];
  }
}
