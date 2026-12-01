import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/features/auth/data/local_identity_repository.dart';
import 'package:bible_ai/features/prayers/data/local_prayer_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('prayer and answer changes queue atomically and stay owner scoped',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-prayers-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'prayers.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    final identity = LocalIdentityRepository(database);
    final prayers = LocalPrayerRepository(database);
    final prayerId = await prayers.createPrayer(
      title: 'Wisdom',
      content: 'Help me choose well.',
    );
    await prayers.addAnswer(prayerId, 'A private update');
    expect(await prayers.watchPrayers().first, hasLength(1));
    expect(
      await database.raw.query('sync_outbox'),
      hasLength(2),
    );

    await identity.activateRemoteAccount('remote-user-a');
    expect(await prayers.watchPrayers().first, isEmpty);
    final cloudPrayerId = await prayers.createPrayer(
      title: 'Cloud prayer',
      content: 'Private to this account.',
    );
    final cloudOwner = await identity.activeOwnerId;
    await identity.switchToLocalOnly();
    expect((await prayers.watchPrayers().first).single['id'], prayerId);
    await prayers.deletePrayer(prayerId);

    final deletes = await database.raw.query(
      'sync_outbox',
      where: 'owner_id = ? AND operation_type = ?',
      whereArgs: ['local', 'delete'],
    );
    expect(deletes, hasLength(2));
    expect(
      deletes.map((row) => row['entity_type']).toSet(),
      {'prayer', 'prayer_answer'},
    );
    expect(await prayers.watchPrayers().first, isEmpty);
    expect(
      await database.raw.query(
        'prayers',
        where: 'owner_id = ?',
        whereArgs: [cloudOwner],
      ),
      hasLength(1),
    );
    expect(
      (await database.raw.query(
        'prayers',
        where: 'owner_id = ?',
        whereArgs: [cloudOwner],
      ))
          .single['id'],
      startsWith('$cloudOwner::$cloudPrayerId'),
    );
  });

  test('invalid prayer updates do not alter local data or enqueue a mutation',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('bible-ai-prayer-validation-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'prayers.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    final prayers = LocalPrayerRepository(database);
    final id = await prayers.createPrayer(
      title: 'Original request',
      content: 'Keep this text.',
    );

    await expectLater(
      prayers.updatePrayer(
        id: id,
        title: ' ',
        content: 'Changed',
        status: 'active',
      ),
      throwsArgumentError,
    );
    await expectLater(
      prayers.updatePrayer(
        id: id,
        title: 'Changed',
        content: 'Changed',
        status: 'unsupported',
      ),
      throwsArgumentError,
    );
    expect(await prayers.watchPrayers().first, hasLength(1));
    expect(
      (await prayers.watchPrayers().first).single['title'],
      'Original request',
    );
    expect(await database.raw.query('sync_outbox'), hasLength(1));
  });
}
