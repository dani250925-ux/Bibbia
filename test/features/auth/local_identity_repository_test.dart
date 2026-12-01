import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/features/auth/data/local_identity_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('remote sign-in switches namespaces without moving local data',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-identity-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'identity.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    final identity = LocalIdentityRepository(database);

    await database.raw.insert('bookmarks', {
      'id': 'engwebp:john:3:16',
      'verse_id': 'engwebp:john:3:16',
      'translation_id': 'engwebp',
      'book_id': 'john',
      'book_name': 'John',
      'chapter': 3,
      'verse_number': 16,
      'text': 'Private local data',
      'reference': 'John 3:16',
      'created_at': '2026-01-01T00:00:00.000Z',
    });

    final cloudOwner = await identity.activateRemoteAccount('firebase-user-a');
    expect(await identity.activeOwnerId, cloudOwner);
    expect(cloudOwner, isNot('local'));
    expect(
      await database.raw.query('bookmarks', where: 'owner_id = ?', whereArgs: [
        'local',
      ]),
      hasLength(1),
    );
    expect(
      await database.raw.query('bookmarks', where: 'owner_id = ?', whereArgs: [
        cloudOwner,
      ]),
      isEmpty,
    );

    await identity.switchToLocalOnly();
    expect(await identity.activeOwnerId, 'local');
  });

  test('link collision refuses implicit merge or namespace reassignment',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-collision-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'identity.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    final identity = LocalIdentityRepository(database);

    final firstOwner = await identity.activateRemoteAccount('firebase-user-a');
    await identity.switchToLocalOnly();
    await expectLater(
      identity.linkCurrentAccount('firebase-user-a'),
      throwsA(isA<IdentityCollisionException>()),
    );
    expect(await identity.activeOwnerId, 'local');
    expect(await identity.activateRemoteAccount('firebase-user-a'), firstOwner);
    expect(
      (await identity.listAccounts())
          .where((account) => account['remote_uid'] == 'firebase-user-a'),
      hasLength(1),
    );
  });

  test('explicit link keeps data owner-bound and sign-out selects clean space',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-link-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'identity.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    final identity = LocalIdentityRepository(database);

    await identity.linkCurrentAccount('firebase-user-a');
    expect(await identity.activeOwnerId, 'local');
    expect(await identity.remoteUidFor('local'), 'firebase-user-a');
    await identity.switchToLocalOnly();
    final signedOutOwner = await identity.activeOwnerId;
    expect(signedOutOwner, isNot('local'));
    expect(await identity.remoteUidFor(signedOutOwner), isEmpty);
    expect(
      (await identity.listAccounts())
          .where((account) => account['remote_uid'] == 'firebase-user-a'),
      hasLength(1),
    );
  });
}
