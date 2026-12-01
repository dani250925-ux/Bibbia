import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/local_sync_outbox.dart';
import '../../auth/data/local_identity_repository.dart';

class LocalAccountDataRepository {
  LocalAccountDataRepository(this._database)
      : _identity = LocalIdentityRepository(_database),
        _outbox = const LocalSyncOutbox();

  final AppDatabase _database;
  final LocalIdentityRepository _identity;
  final LocalSyncOutbox _outbox;

  /// Export only this namespace's user-authored data; omit Bible verse text,
  /// auth identifiers, tokens, outbox payloads, and internal diagnostics.
  Future<String> exportCurrentAccountJson() async {
    final ownerId = await _identity.activeOwnerId;
    final data = <String, Object?>{
      'formatVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'bookmarks': await _exportRows(
        'bookmarks',
        ownerId,
        const [
          'verse_id',
          'translation_id',
          'book_id',
          'book_name',
          'chapter',
          'verse_number',
          'reference',
          'created_at',
        ],
      ),
      'highlights': await _exportRows(
        'highlights',
        ownerId,
        const [
          'verse_id',
          'translation_id',
          'book_id',
          'book_name',
          'chapter',
          'verse_number',
          'reference',
          'color',
          'created_at',
        ],
      ),
      'notes': await _exportRows(
        'notes',
        ownerId,
        const [
          'verse_id',
          'translation_id',
          'book_id',
          'book_name',
          'chapter',
          'verse_number',
          'reference',
          'note',
          'updated_at',
        ],
      ),
      'readingPosition': await _exportRows(
        'account_reading_position',
        ownerId,
        const ['translation_id', 'book_id', 'chapter', 'updated_at'],
        ownerColumn: 'owner_id',
      ),
      'readingHistory': await _exportRows(
        'account_reading_history',
        ownerId,
        const [
          'read_date',
          'translation_id',
          'book_id',
          'chapter',
          'read_at',
        ],
        ownerColumn: 'owner_id',
      ),
      'planSessions': await _exportRows(
        'account_plan_sessions',
        ownerId,
        const ['plan_id', 'started_at'],
        ownerColumn: 'owner_id',
      ),
      'planProgress': await _exportRows(
        'account_plan_progress',
        ownerId,
        const ['plan_id', 'day', 'completed_at'],
        ownerColumn: 'owner_id',
      ),
      'readingReminders': await _exportRows(
        'reading_reminders',
        ownerId,
        const ['id', 'plan_id', 'enabled', 'local_time', 'weekday_mask'],
      ),
      'prayers': await _exportRows(
        'prayers',
        ownerId,
        const ['id', 'title', 'content', 'status', 'created_at', 'updated_at'],
      ),
      'prayerAnswers': await _exportRows(
        'prayer_answers',
        ownerId,
        const ['id', 'prayer_id', 'note', 'answered_at'],
      ),
      'preferences': await _exportRows(
        'account_preferences',
        ownerId,
        const ['key', 'value', 'updated_at'],
        ownerColumn: 'owner_id',
      ),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Delete local records immediately and durably queue remote deletion.
  ///
  /// A cloud-linked account stays pending until the server-side client
  /// transport confirms Firestore data and Firebase Auth deletion.
  Future<String> requestCurrentAccountDeletion() async {
    late String ownerId;
    late bool cloudLinked;
    await _database.transaction((transaction) async {
      ownerId = await _activeOwner(transaction);
      final account = await transaction.query(
        'local_accounts',
        columns: ['remote_uid', 'deletion_state'],
        where: 'id = ?',
        whereArgs: [ownerId],
        limit: 1,
      );
      if (account.isEmpty || account.single['deletion_state'] != 'active') {
        throw StateError('The selected account is not available for deletion.');
      }
      cloudLinked = account.single['remote_uid'] != null;
      final now = DateTime.now().toUtc().toIso8601String();

      for (final table in const [
        'bookmarks',
        'highlights',
        'notes',
        'reading_history',
        'reading_plan_progress',
        'reading_position',
        'reading_reminders',
        'prayers',
        'prayer_answers',
        'user_preferences',
        'account_reading_position',
        'account_reading_history',
        'account_plan_sessions',
        'account_plan_progress',
        'account_preferences',
      ]) {
        await transaction.delete(
          table,
          where: 'owner_id = ?',
          whereArgs: [ownerId],
        );
      }
      await transaction.delete(
        'sync_conflicts',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
      );
      await transaction.delete(
        'sync_outbox',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
      );
      await transaction.delete(
        'sync_tombstones',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
      );
      await transaction.delete(
        'sync_state',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
      );

      if (cloudLinked) {
        await _outbox.enqueue(
          transaction,
          ownerId: ownerId,
          entityType: 'account_deletion',
          entityId: 'account',
          operationType: 'delete',
          payload: {'requestedAt': now},
          revision: now,
        );
        await transaction.update(
          'local_accounts',
          {'deletion_state': 'pending'},
          where: 'id = ?',
          whereArgs: [ownerId],
        );
      } else {
        await transaction.update(
          'local_accounts',
          {'deletion_state': 'confirmed'},
          where: 'id = ?',
          whereArgs: [ownerId],
        );
      }
      if (!cloudLinked) {
        final localOwner =
            'local:${DateTime.now().toUtc().microsecondsSinceEpoch}';
        await transaction.insert('local_accounts', {
          'id': localOwner,
          'kind': 'local',
          'created_at': now,
        });
        await transaction.update(
          'app_state',
          {'value': localOwner},
          where: 'key = ?',
          whereArgs: ['active_owner_id'],
        );
      }
    });
    return ownerId;
  }

  Future<bool> hasPendingCloudDeletion(String ownerId) async {
    final rows = await _database.raw.query(
      'local_accounts',
      columns: ['deletion_state'],
      where: 'id = ?',
      whereArgs: [ownerId],
      limit: 1,
    );
    return rows.isNotEmpty && rows.single['deletion_state'] == 'pending';
  }

  Future<int> pendingCloudDeletionCount() async {
    final rows = await _database.raw.rawQuery(
      'SELECT COUNT(*) AS count FROM local_accounts '
      'WHERE deletion_state = ? AND remote_uid IS NOT NULL',
      ['pending'],
    );
    return (rows.single['count']! as num).toInt();
  }

  Future<List<Map<String, Object?>>> _exportRows(
    String table,
    String ownerId,
    List<String> columns, {
    String ownerColumn = 'owner_id',
  }) async {
    final rows = await _database.raw.query(
      table,
      columns: columns,
      where: '$ownerColumn = ?',
      whereArgs: [ownerId],
    );
    return rows;
  }

  Future<String> _activeOwner(Transaction transaction) async {
    final rows = await transaction.query(
      'app_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['active_owner_id'],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('No active local identity is set.');
    return rows.single['value']! as String;
  }
}
