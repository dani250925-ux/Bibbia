import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/core/database/bundled_bible_importer.dart';
import 'package:bible_ai/core/sync/local_sync_coordinator.dart';
import 'package:bible_ai/features/auth/data/local_identity_repository.dart';
import 'package:bible_ai/features/bible/data/local_bible_repository.dart';
import 'package:bible_ai/features/bible/domain/bible_verse.dart';
import 'package:bible_ai/features/plans/data/local_reading_plan_repository.dart';
import 'package:bible_ai/features/profile/data/local_account_data_repository.dart';
import 'package:bible_ai/features/prayers/data/local_prayer_repository.dart';
import 'package:bible_ai/features/user/data/local_user_data_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('outbox mutation is atomic, replay is idempotent and owner isolated',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    final note = harness.chapter.first;

    await harness.userData.saveNote(note, 'Local-only note');
    await harness.database.writePreference('locale', 'it');
    final localOutbox = await harness.database.raw.query('sync_outbox');
    expect(localOutbox, hasLength(2));
    expect(localOutbox.every((row) => row['owner_id'] == 'local'), isTrue);
    final localOperationId = localOutbox.first['operation_id'];

    await harness.identity.activateRemoteAccount('remote-user-a');
    expect(await harness.database.readPreference('locale'), isNull);
    await harness.database.writePreference('locale', 'en');
    expect(await harness.userData.watchNotes().first, isEmpty);
    await harness.userData.saveNote(note, 'Private note for A');
    final remoteOwner = await harness.identity.activeOwnerId;
    final remoteNotes = await harness.userData.watchNotes().first;
    expect(remoteNotes.single['note'], 'Private note for A');
    expect(remoteNotes.single['id'], startsWith('$remoteOwner::'));

    final otherOwner =
        await harness.identity.activateRemoteAccount('remote-user-b');
    expect(await harness.userData.watchNotes().first, isEmpty);
    await harness.userData.saveNote(note, 'Private note for B');
    expect(
      (await harness.userData.watchNotes().first).single['note'],
      'Private note for B',
    );
    await harness.identity.activateRemoteAccount('remote-user-a');
    expect(
      (await harness.userData.watchNotes().first).single['note'],
      'Private note for A',
    );
    expect(otherOwner, isNot(remoteOwner));

    await harness.identity.switchToLocalOnly();
    expect(await harness.userData.watchNotes().first, hasLength(1));
    expect(await harness.database.readPreference('locale'), 'it');
    expect(
      (await harness.userData.watchNotes().first).single['note'],
      'Local-only note',
    );
    expect(localOperationId, isNotNull);
  });

  test('explicit linking queues existing local records without merging',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.userData.saveNote(harness.chapter.first, 'Keep this local');
    await harness.database.writePreference('locale', 'it');
    final before = await harness.database.raw.query('sync_outbox');
    expect(before, hasLength(2));

    await harness.identity.linkCurrentAccount('remote-user-a');
    final after = await harness.database.raw.query('sync_outbox');
    expect(after, hasLength(2));
    expect(after.every((row) => row['owner_id'] == 'local'), isTrue);
    expect(
      after.map((row) => row['entity_type']).toSet(),
      {'note', 'preference'},
    );
    expect(await harness.identity.remoteUidFor('local'), 'remote-user-a');
    expect(
      (await harness.userData.watchNotes().first).single['note'],
      'Keep this local',
    );
  });

  test('pending outbox survives database close and replays after restart',
      () async {
    final harness = await _Harness.create();
    final databasePath = path.join(harness.directory.path, 'sync.sqlite3');
    await harness.identity.linkCurrentAccount('remote-user-a');
    await harness.userData.saveNote(harness.chapter.first, 'Survive restart');
    final operationId = (await harness.database.raw.query('sync_outbox'))
        .single['operation_id'];
    await harness.database.close();

    final reopened = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await reopened.close();
      await harness.directory.delete(recursive: true);
    });
    final transport = _FakeTransport();
    final coordinator = LocalSyncCoordinator(
      database: reopened,
      identity: LocalIdentityRepository(reopened),
      transport: transport,
    );
    expect((await coordinator.runOnce()).delivered, 1);
    expect(transport.operationIds, [operationId]);
    expect(await reopened.raw.query('sync_outbox'), isEmpty);
    expect(await reopened.raw.query('notes'), hasLength(1));
  });

  test('delivery retries with backoff and stable idempotency key', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.linkCurrentAccount('remote-user-a');
    await harness.userData.saveNote(harness.chapter.first, 'Offline note');
    final clock = _MutableClock(DateTime.utc(2026, 12, 1));
    final transport = _FakeTransport()..failNext = true;
    final coordinator = harness.coordinator(transport, clock: clock.call);

    final first = await coordinator.runOnce();
    expect(first.retried, 1);
    var pending = await harness.database.raw.query('sync_outbox');
    expect(pending.single['attempt_count'], 1);
    expect(pending.single['status'], 'pending');
    final operationId = pending.single['operation_id'];
    expect(pending.single['next_attempt_at'], isNotNull);
    expect(pending.single['last_error'], '_TransientFailure');
    expect(await harness.userData.watchNotes().first, hasLength(1));

    expect((await coordinator.runOnce()).delivered, 0);
    clock.advance(const Duration(seconds: 3));
    final replay = await coordinator.runOnce();
    expect(replay.delivered, 1);
    expect(transport.operationIds, [operationId, operationId]);
    pending = await harness.database.raw.query('sync_outbox');
    expect(pending, isEmpty);
    expect(await harness.userData.watchNotes().first, hasLength(1));
  });

  test('ambiguous delivery replay has one remote effect', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.linkCurrentAccount('remote-user-a');
    await harness.userData.saveNote(harness.chapter.first, 'Exactly once');
    final clock = _MutableClock(DateTime.utc(2026, 12, 1));
    final transport = _FakeTransport()..failAfterAcceptedNext = true;
    final coordinator = harness.coordinator(transport, clock: clock.call);

    expect((await coordinator.runOnce()).retried, 1);
    clock.advance(const Duration(seconds: 3));
    expect((await coordinator.runOnce()).delivered, 1);
    expect(transport.operationIds, hasLength(2));
    expect(transport.writeCount, 1);
    expect(await harness.database.raw.query('sync_outbox'), isEmpty);
  });

  test('overlapping sync requests share one active delivery', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.linkCurrentAccount('remote-user-a');
    await harness.userData.saveNote(harness.chapter.first, 'One delivery');
    final transport = _FakeTransport()..applyGate = Completer<void>();
    final coordinator = harness.coordinator(transport);

    final first = coordinator.runOnce();
    final second = coordinator.runOnce();
    expect(identical(first, second), isTrue);
    transport.applyGate!.complete();
    await Future.wait([first, second]);
    expect(transport.operationIds, hasLength(1));
    expect(transport.writeCount, 1);
  });

  test('private entity mutations replay without duplicate remote effects',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.linkCurrentAccount('remote-user-a');
    final verse = harness.chapter.first;
    await harness.userData.toggleSavedVerse(verse);
    await harness.userData.toggleHighlight(verse);
    await harness.userData.saveNote(verse, 'Keep this note');
    await harness.userData.saveReadingPosition(
      verse.bookId,
      verse.chapter,
      translationId: verse.translationId,
    );
    await harness.database.raw.insert('reading_plans', {
      'id': 'sync-plan',
      'title': 'Sync plan',
      'description': '',
      'duration_days': 1,
      'day_count': 1,
    });
    final plans = LocalReadingPlanRepository(harness.database);
    await plans.startPlan('sync-plan');
    await plans.completeDay('sync-plan', 1);
    final prayers = LocalPrayerRepository(harness.database);
    final prayerId = await prayers.createPrayer(
      title: 'Private request',
      content: 'Remember this request.',
    );
    await prayers.addAnswer(prayerId, 'A private answer');
    await prayers.deletePrayer(prayerId);
    await harness.userData.toggleSavedVerse(verse);
    await harness.userData.toggleHighlight(verse);
    await harness.database.writePreference('locale', 'it');

    final initialOutbox = await harness.database.raw.query('sync_outbox');
    final operationCount = initialOutbox.length;
    final clock = _MutableClock(DateTime.utc(2027, 1, 1));
    final transport = _FakeTransport()..failAfterAcceptedEvery = true;
    final coordinator = harness.coordinator(transport, clock: clock.call);

    expect((await coordinator.runOnce()).retried, operationCount);
    expect(transport.writeCount, operationCount);
    clock.advance(const Duration(days: 1));
    expect((await coordinator.runOnce()).delivered, operationCount);
    expect(transport.operationIds, hasLength(operationCount * 2));
    expect(transport.writeCount, operationCount);
    expect(await harness.database.raw.query('sync_outbox'), isEmpty);
    expect(
      (await harness.database.raw.query('sync_tombstones'))
          .map((row) => row['entity_type'])
          .toSet(),
      containsAll({'bookmark', 'highlight', 'prayer', 'prayer_answer'}),
    );
    expect(await harness.userData.watchSavedVerses().first, isEmpty);
    expect(await harness.userData.watchHighlights().first, isEmpty);
    expect(await harness.userData.watchNotes().first, hasLength(1));
    expect(await prayers.watchPrayers().first, isEmpty);
    expect(await plans.watchActivePlan().first, isNotNull);
  });

  test('conflicts require a choice and keep-remote updates the local record',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.linkCurrentAccount('remote-user-a');
    final verse = harness.chapter.first;
    await harness.userData.saveNote(verse, 'Local note');
    final remote = <String, Object?>{
      'ownerId': 'remote-user-a',
      'entityType': 'note',
      'entityId': verse.id,
      'lastOperationId': 'remote-operation',
      'updatedAt': '2027-01-01T00:00:00.000Z',
      'deleted': false,
      'payload': {
        'verseId': verse.id,
        'translationId': verse.translationId,
        'bookId': verse.bookId,
        'bookName': verse.bookName,
        'chapter': verse.chapter,
        'number': verse.number,
        'reference': verse.reference,
        'note': 'Remote note',
        'updatedAt': '2027-01-01T00:00:00.000Z',
      },
    };
    final transport = _FakeTransport()..conflictNext = remote;
    final coordinator = harness.coordinator(transport);

    expect((await coordinator.runOnce()).conflicts, 1);
    final outbox = await harness.database.raw.query('sync_outbox');
    expect(outbox.single['status'], 'conflict');
    final status = await coordinator.watchStatus().first;
    expect(status.conflicts, 1);
    await coordinator.resolveConflict(
      outbox.single['operation_id']! as String,
      ConflictResolution.keepRemote,
    );
    expect(
      (await harness.userData.watchNotes().first).single['note'],
      'Remote note',
    );
    expect(await harness.database.raw.query('sync_outbox'), isEmpty);
    expect(await harness.database.raw.query('sync_conflicts'), isEmpty);
  });

  test('keep-local conflict resolution advances beyond remote clock', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.linkCurrentAccount('remote-user-a');
    final verse = harness.chapter.first;
    await harness.userData.saveNote(verse, 'Keep local');
    final remote = <String, Object?>{
      'ownerId': 'remote-user-a',
      'entityType': 'note',
      'entityId': verse.id,
      'lastOperationId': 'future-operation',
      'updatedAt': '2099-12-31T23:59:59.999999Z',
      'deleted': false,
      'payload': {
        'verseId': verse.id,
        'translationId': verse.translationId,
        'bookId': verse.bookId,
        'bookName': verse.bookName,
        'chapter': verse.chapter,
        'number': verse.number,
        'reference': verse.reference,
        'note': 'Keep remote',
        'updatedAt': '2099-12-31T23:59:59.999999Z',
      },
    };
    final transport = _FakeTransport()..conflictNext = remote;
    final coordinator = harness.coordinator(
      transport,
      clock: () => DateTime.utc(2026, 1, 1),
    );

    await coordinator.runOnce();
    final conflict = (await harness.database.raw.query('sync_outbox')).single;
    await coordinator.resolveConflict(
      conflict['operation_id']! as String,
      ConflictResolution.keepLocal,
    );

    final replacement =
        (await harness.database.raw.query('sync_outbox')).single;
    expect(
      DateTime.parse(replacement['created_at']! as String)
          .isAfter(DateTime.parse(remote['updatedAt']! as String)),
      isTrue,
    );
    expect(
      jsonDecode(replacement['payload']! as String)['note'],
      'Keep local',
    );
  });

  test('remote records are imported idempotently into the owned namespace',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.activateRemoteAccount('remote-user-a');
    final verse = harness.chapter.first;
    final remote = <String, Object?>{
      'ownerId': 'remote-user-a',
      'entityType': 'note',
      'entityId': verse.id,
      'lastOperationId': 'server-operation-1',
      'updatedAt': '2026-12-01T10:00:00.000Z',
      'deleted': false,
      'payload': {
        'verseId': verse.id,
        'translationId': verse.translationId,
        'bookId': verse.bookId,
        'bookName': verse.bookName,
        'chapter': verse.chapter,
        'number': verse.number,
        'reference': verse.reference,
        'note': 'Downloaded private note',
        'updatedAt': '2026-12-01T10:00:00.000Z',
      },
    };
    final transport = _FakeTransport()..remoteRecords = [remote];
    final coordinator = harness.coordinator(transport);

    await coordinator.runOnce();
    expect(
      (await harness.userData.watchNotes().first).single['note'],
      'Downloaded private note',
    );
    await coordinator.runOnce();
    expect(await harness.userData.watchNotes().first, hasLength(1));
  });

  test('remote preference records import into the active owner namespace',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    final remoteOwner =
        await harness.identity.activateRemoteAccount('remote-user-a');
    final transport = _FakeTransport()
      ..remoteRecords = [
        {
          'ownerId': 'remote-user-a',
          'entityType': 'preference',
          'entityId': 'locale',
          'lastOperationId': 'preference-operation-1',
          'updatedAt': '2026-12-01T10:00:00.000Z',
          'deleted': false,
          'payload': {
            'key': 'locale',
            'value': 'it',
            'updatedAt': '2026-12-01T10:00:00.000Z',
          },
        },
      ];

    await harness.coordinator(transport).runOnce();
    expect(await harness.database.readPreference('locale'), 'it');
    final preferences = await harness.database.raw.query('account_preferences');
    expect(preferences.single['owner_id'], remoteOwner);
  });

  test('remote fetch cannot restore data after deletion is requested',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.identity.activateRemoteAccount('remote-user-a');
    final verse = harness.chapter.first;
    final remote = <String, Object?>{
      'ownerId': 'remote-user-a',
      'entityType': 'note',
      'entityId': verse.id,
      'lastOperationId': 'remote-note',
      'updatedAt': '2026-12-01T10:00:00.000Z',
      'deleted': false,
      'payload': {
        'verseId': verse.id,
        'translationId': verse.translationId,
        'bookId': verse.bookId,
        'bookName': verse.bookName,
        'chapter': verse.chapter,
        'number': verse.number,
        'reference': verse.reference,
        'note': 'Must not return after deletion',
        'updatedAt': '2026-12-01T10:00:00.000Z',
      },
    };
    final transport = _FakeTransport()
      ..fetchGate = Completer<List<Map<String, Object?>>>()
      ..fetchStarted = Completer<void>();
    final coordinator = harness.coordinator(transport);
    final run = coordinator.runOnce();
    await transport.fetchStarted!.future;

    final accountData = LocalAccountDataRepository(harness.database);
    final ownerId = await accountData.requestCurrentAccountDeletion();
    transport.fetchGate!.complete([remote]);
    await run;

    final account = await harness.database.raw.query(
      'local_accounts',
      columns: ['deletion_state'],
      where: 'id = ?',
      whereArgs: [ownerId],
    );
    expect(account.single['deletion_state'], 'pending');
    expect(
      await harness.database.raw.query(
        'notes',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
      ),
      isEmpty,
    );
    expect(
      await harness.database.raw.query(
        'sync_state',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
      ),
      isEmpty,
    );
  });

  test('bookmark delete persists a tombstone with no verse text', () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    final verse = harness.chapter.first;
    await harness.userData.toggleSavedVerse(verse);
    await harness.userData.toggleSavedVerse(verse);
    final tombstones = await harness.database.raw.query('sync_tombstones');
    final operations = await harness.database.raw.query(
      'sync_outbox',
      where: 'operation_type = ?',
      whereArgs: ['delete'],
    );

    expect(tombstones, hasLength(1));
    expect(tombstones.single['owner_id'], 'local');
    expect(operations, hasLength(1));
    expect(operations.single['entity_type'], 'bookmark');
    expect(operations.single['payload'], isNot(contains(verse.text)));
    expect(await harness.userData.watchSavedVerses().first, isEmpty);
  });

  test('plan completion is scoped and repeated delivery does not duplicate',
      () async {
    final harness = await _Harness.create();
    addTearDown(harness.close);
    await harness.database.raw.insert('reading_plans', {
      'id': 'plan-a',
      'title': 'Plan A',
      'description': '',
      'duration_days': 1,
      'day_count': 1,
    });
    final plans = LocalReadingPlanRepository(harness.database);
    await plans.startPlan('plan-a');
    await plans.completeDay('plan-a', 1);
    await plans.completeDay('plan-a', 1);
    expect(
      await harness.database.raw.query(
        'sync_outbox',
        where: 'entity_type = ?',
        whereArgs: ['plan_completion'],
      ),
      hasLength(1),
    );
    await harness.identity.activateRemoteAccount('remote-user-a');
    expect(await plans.watchActivePlan().first, isNull);
    await plans.startPlan('plan-a');
    await plans.completeDay('plan-a', 1);
    expect(
      await harness.database.raw.query(
        'account_plan_progress',
        where: 'owner_id = ?',
        whereArgs: [await harness.identity.activeOwnerId],
      ),
      hasLength(1),
    );
  });

  test('outbox failure rolls back the local mutation transaction', () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-rollback-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'rollback.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    final userData = LocalUserDataRepository(database);
    await database.raw.execute('''
      CREATE TRIGGER reject_sync_outbox
      BEFORE INSERT ON sync_outbox BEGIN
        SELECT RAISE(ABORT, 'outbox unavailable');
      END
    ''');
    const verse = BibleVerse(
      id: 'engwebp:john:3:16',
      translationId: 'engwebp',
      bookId: 'john',
      bookName: 'John',
      chapter: 3,
      number: 16,
      text: 'Example verse text',
    );

    await expectLater(
      userData.saveNote(verse, 'Must roll back'),
      throwsA(isA<DatabaseException>()),
    );
    expect(await database.raw.query('notes'), isEmpty);
    expect(await database.raw.query('sync_outbox'), isEmpty);
  });
}

class _Harness {
  _Harness(this.directory, this.database, this.identity, this.userData,
      this.chapter);

  final Directory directory;
  final AppDatabase database;
  final LocalIdentityRepository identity;
  final LocalUserDataRepository userData;
  final List<dynamic> chapter;

  static Future<_Harness> create() async {
    final directory = await Directory.systemTemp.createTemp('bible-ai-sync-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'sync.sqlite3'),
      factory: databaseFactoryFfi,
    );
    await BundledBibleImporter(database).importApprovedTranslation();
    final chapter =
        await LocalBibleRepository(database).getChapter('engwebp', 'john', 3);
    return _Harness(
      directory,
      database,
      LocalIdentityRepository(database),
      LocalUserDataRepository(database),
      chapter,
    );
  }

  LocalSyncCoordinator coordinator(
    SyncTransport transport, {
    DateTime Function()? clock,
  }) =>
      LocalSyncCoordinator(
        database: database,
        identity: identity,
        transport: transport,
        clock: clock,
      );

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

class _TransientFailure implements Exception {}

class _FakeTransport implements SyncTransport {
  final List<String> operationIds = [];
  final Set<String> deliveredOperationIds = {};
  int writeCount = 0;
  List<Map<String, Object?>> remoteRecords = const [];
  bool failNext = false;
  bool failAfterAcceptedNext = false;
  bool failAfterAcceptedEvery = false;
  Completer<void>? applyGate;
  Completer<List<Map<String, Object?>>>? fetchGate;
  Completer<void>? fetchStarted;
  Map<String, Object?>? conflictNext;

  @override
  Future<void> apply(
    SyncOperation operation, {
    required String remoteUid,
  }) async {
    operationIds.add(operation.operationId);
    final conflict = conflictNext;
    if (conflict != null) {
      conflictNext = null;
      throw SyncConflictException(conflict);
    }
    if (failNext) {
      failNext = false;
      throw _TransientFailure();
    }
    final gate = applyGate;
    if (gate != null) await gate.future;
    if (!deliveredOperationIds.add(operation.operationId)) return;
    writeCount++;
    if (failAfterAcceptedEvery || failAfterAcceptedNext) {
      failAfterAcceptedNext = false;
      throw _TransientFailure();
    }
  }

  @override
  Future<List<Map<String, Object?>>> fetchRecords({
    required String remoteUid,
  }) async {
    final started = fetchStarted;
    if (started != null && !started.isCompleted) started.complete();
    final gate = fetchGate;
    return gate == null ? remoteRecords : gate.future;
  }
}
