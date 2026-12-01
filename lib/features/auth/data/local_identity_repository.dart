import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/local_sync_outbox.dart';

class IdentityCollisionException implements Exception {
  const IdentityCollisionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Keeps the device's private records partitioned from Firebase auth state.
///
/// Signing into an unmapped Firebase account creates/selects a separate owner
/// namespace. Linking is a distinct, explicit operation and never merges rows.
class LocalIdentityRepository {
  LocalIdentityRepository(this._database)
      : _outbox = const LocalSyncOutbox();

  final AppDatabase _database;
  final LocalSyncOutbox _outbox;

  Future<String> get activeOwnerId async {
    final row = await _database.raw.query(
      'app_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['active_owner_id'],
      limit: 1,
    );
    if (row.isEmpty) throw StateError('No active local identity is set.');
    return row.single['value']! as String;
  }

  Future<List<Map<String, Object?>>> listAccounts() async =>
      _database.raw.query('local_accounts', orderBy: 'created_at, id');

  /// Link the currently selected local namespace to [remoteUid].
  ///
  /// If that Firebase account is already mapped to any other local namespace,
  /// reject instead of merging or reassigning private data.
  Future<void> linkCurrentAccount(String remoteUid) async {
    _validateRemoteUid(remoteUid);
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final existing = await transaction.query(
        'local_accounts',
        columns: ['id'],
        where: 'remote_uid = ?',
        whereArgs: [remoteUid],
        limit: 1,
      );
      if (existing.isNotEmpty && existing.single['id'] != ownerId) {
        throw const IdentityCollisionException(
          'This Firebase account already owns a different local data space. '
          'No records were merged or moved.',
        );
      }
      final current = await transaction.query(
        'local_accounts',
        columns: ['remote_uid', 'deletion_state'],
        where: 'id = ?',
        whereArgs: [ownerId],
        limit: 1,
      );
      if (current.isEmpty ||
          current.single['deletion_state'] != 'active') {
        throw StateError('The selected local account is not active.');
      }
      final linkedUid = current.single['remote_uid'] as String?;
      if (linkedUid != null && linkedUid != remoteUid) {
        throw const IdentityCollisionException(
          'This local data space is already linked to another Firebase '
          'account. Unlinking or merging is not automatic.',
        );
      }
      if (linkedUid == null) {
        await _enqueueExistingData(transaction, ownerId);
      }
      await transaction.update(
        'local_accounts',
        {
          'kind': 'cloud',
          'remote_uid': remoteUid,
          'linked_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [ownerId],
      );
    });
  }

  Future<void> _enqueueExistingData(
    Transaction transaction,
    String ownerId,
  ) async {
    final bookmarks = await transaction.query(
      'bookmarks',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in bookmarks) {
      final revision = row['created_at']! as String;
      final verseId = row['verse_id']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'bookmark',
        entityId: verseId,
        operationType: 'upsert',
        revision: revision,
        payload: {
          'verseId': verseId,
          'translationId': row['translation_id'],
          'bookId': row['book_id'],
          'bookName': row['book_name'],
          'chapter': row['chapter'],
          'number': row['verse_number'],
          'reference': row['reference'],
          'createdAt': revision,
        },
      );
    }

    final highlights = await transaction.query(
      'highlights',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in highlights) {
      final revision = row['created_at']! as String;
      final verseId = row['verse_id']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'highlight',
        entityId: verseId,
        operationType: 'upsert',
        revision: revision,
        payload: {
          'verseId': verseId,
          'translationId': row['translation_id'],
          'bookId': row['book_id'],
          'bookName': row['book_name'],
          'chapter': row['chapter'],
          'number': row['verse_number'],
          'reference': row['reference'],
          'color': row['color'],
          'createdAt': revision,
        },
      );
    }

    final notes = await transaction.query(
      'notes',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in notes) {
      final revision = row['updated_at']! as String;
      final verseId = row['verse_id']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'note',
        entityId: verseId,
        operationType: 'upsert',
        revision: revision,
        payload: {
          'verseId': verseId,
          'translationId': row['translation_id'],
          'bookId': row['book_id'],
          'bookName': row['book_name'],
          'chapter': row['chapter'],
          'number': row['verse_number'],
          'reference': row['reference'],
          'note': row['note'],
          'updatedAt': revision,
        },
      );
    }

    final session = await transaction.query(
      'account_plan_sessions',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      limit: 1,
    );
    if (session.isNotEmpty) {
      final row = session.single;
      final revision = row['started_at']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'plan_session',
        entityId: 'active',
        operationType: 'upsert',
        revision: revision,
        payload: {'planId': row['plan_id'], 'startedAt': revision},
      );
    }

    final progress = await transaction.query(
      'account_plan_progress',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in progress) {
      final revision = row['completed_at']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'plan_completion',
        entityId: '${row['plan_id']}:${row['day']}',
        operationType: 'upsert',
        revision: revision,
        payload: {
          'planId': row['plan_id'],
          'day': row['day'],
          'completedAt': revision,
        },
      );
    }

    final position = await transaction.query(
      'account_reading_position',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      limit: 1,
    );
    if (position.isNotEmpty) {
      final row = position.single;
      final revision = row['updated_at']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'reading_position',
        entityId: 'current',
        operationType: 'upsert',
        revision: revision,
        payload: {
          'translationId': row['translation_id'],
          'bookId': row['book_id'],
          'chapter': row['chapter'],
          'updatedAt': revision,
        },
      );
    }

    final history = await transaction.query(
      'account_reading_history',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in history) {
      final revision = row['read_at']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'reading_history',
        entityId:
            '${row['read_date']}:${row['translation_id']}:${row['book_id']}:${row['chapter']}',
        operationType: 'upsert',
        revision: revision,
        payload: {
          'readDate': row['read_date'],
          'translationId': row['translation_id'],
          'bookId': row['book_id'],
          'chapter': row['chapter'],
          'readAt': revision,
        },
      );
    }

    final prayers = await transaction.query(
      'prayers',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in prayers) {
      final prayerId = _logicalId(ownerId, row['id']! as String);
      final revision = row['updated_at']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'prayer',
        entityId: prayerId,
        operationType: 'upsert',
        revision: revision,
        payload: {
          'title': row['title'],
          'content': row['content'],
          'status': row['status'],
          'createdAt': row['created_at'],
          'updatedAt': revision,
        },
      );
    }

    final answers = await transaction.query(
      'prayer_answers',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in answers) {
      final answerId = _logicalId(ownerId, row['id']! as String);
      final prayerId = _logicalId(ownerId, row['prayer_id']! as String);
      final revision = row['answered_at']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'prayer_answer',
        entityId: answerId,
        operationType: 'upsert',
        revision: revision,
        payload: {
          'prayerId': prayerId,
          'note': row['note'],
          'answeredAt': revision,
        },
      );
    }

    final preferences = await transaction.query(
      'account_preferences',
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    for (final row in preferences) {
      final revision = row['updated_at']! as String;
      final key = row['key']! as String;
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'preference',
        entityId: key,
        operationType: 'upsert',
        revision: revision,
        payload: {
          'key': key,
          'value': row['value'],
          'updatedAt': revision,
        },
      );
    }
  }

  /// Activate an isolated namespace for an authenticated Firebase UID.
  Future<String> activateRemoteAccount(String remoteUid) async {
    _validateRemoteUid(remoteUid);
    late String ownerId;
    await _database.transaction((transaction) async {
      final matches = await transaction.query(
        'local_accounts',
        columns: ['id', 'deletion_state'],
        where: 'remote_uid = ?',
        whereArgs: [remoteUid],
        limit: 1,
      );
      if (matches.isNotEmpty) {
        if (matches.single['deletion_state'] == 'confirmed') {
          throw StateError(
            'This account was deleted and cannot be activated.',
          );
        }
        ownerId = matches.single['id']! as String;
      } else {
        ownerId = 'cloud:${base64Url.encode(utf8.encode(remoteUid))}';
        await transaction.insert('local_accounts', {
          'id': ownerId,
          'kind': 'cloud',
          'remote_uid': remoteUid,
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'linked_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
      await _setActive(transaction, ownerId);
    });
    return ownerId;
  }

  Future<void> switchToLocalOnly() async {
    await _database.transaction((transaction) async {
      final local = await transaction.query(
        'local_accounts',
        columns: ['id'],
        where: 'kind = ? AND remote_uid IS NULL AND deletion_state = ?',
        whereArgs: ['local', 'active'],
        orderBy: 'created_at, id',
        limit: 1,
      );
      if (local.isEmpty) {
        final ownerId =
            'local:${DateTime.now().toUtc().microsecondsSinceEpoch}';
        await transaction.insert('local_accounts', {
          'id': ownerId,
          'kind': 'local',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        await _setActive(transaction, ownerId);
      } else {
        await _setActive(transaction, local.single['id']! as String);
      }
    });
  }

  Future<String> remoteUidFor(String ownerId) async {
    final rows = await _database.raw.query(
      'local_accounts',
      columns: ['remote_uid'],
      where: 'id = ? AND deletion_state IN (?, ?)',
      whereArgs: [ownerId, 'active', 'pending'],
      limit: 1,
    );
    return rows.isEmpty ? '' : (rows.single['remote_uid'] as String? ?? '');
  }

  Future<String> _activeOwner(Transaction transaction) async {
    final row = await transaction.query(
      'app_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['active_owner_id'],
      limit: 1,
    );
    if (row.isEmpty) throw StateError('No active local identity is set.');
    return row.single['value']! as String;
  }

  Future<void> _setActive(Transaction transaction, String ownerId) async {
    await transaction.update(
      'app_state',
      {'value': ownerId},
      where: 'key = ?',
      whereArgs: ['active_owner_id'],
    );
  }

  void _validateRemoteUid(String remoteUid) {
    if (remoteUid.isEmpty || remoteUid.length > 128) {
      throw ArgumentError.value(remoteUid, 'remoteUid', 'Invalid UID.');
    }
  }

  String _logicalId(String ownerId, String rowId) =>
      ownerId == 'local' ? rowId : rowId.substring(ownerId.length + 2);
}
