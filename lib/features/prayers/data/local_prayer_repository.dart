import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/local_sync_outbox.dart';

class LocalPrayerRepository {
  LocalPrayerRepository(this._database) : _outbox = const LocalSyncOutbox();

  final AppDatabase _database;
  final LocalSyncOutbox _outbox;

  Stream<List<Map<String, Object?>>> watchPrayers() =>
      _database.watch(() async {
        final ownerId = await _activeOwner();
        final rows = await _database.raw.query(
          'prayers',
          where: 'owner_id = ?',
          whereArgs: [ownerId],
          orderBy: 'updated_at DESC',
        );
        return rows
            .map((row) => {
                  ...row,
                  'id': _logicalId(ownerId, row['id']! as String),
                })
            .toList(growable: false);
      });

  Future<String> createPrayer({
    required String title,
    required String content,
    String status = 'active',
  }) async {
    final normalizedTitle = title.trim();
    final normalizedContent = content.trim();
    if (normalizedTitle.isEmpty || normalizedTitle.length > 160) {
      throw ArgumentError.value(title, 'title', 'Title must be 1–160 chars.');
    }
    if (normalizedContent.length > 10000) {
      throw ArgumentError.value(
        content,
        'content',
        'Prayer content is too long.',
      );
    }
    if (!const {'active', 'answered', 'archived'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported prayer status.');
    }

    late String prayerId;
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final now = DateTime.now().toUtc().toIso8601String();
      prayerId = 'prayer:${DateTime.now().toUtc().microsecondsSinceEpoch}';
      final rowId = _rowId(ownerId, prayerId);
      await transaction.insert('prayers', {
        'id': rowId,
        'owner_id': ownerId,
        'title': normalizedTitle,
        'content': normalizedContent,
        'status': status,
        'created_at': now,
        'updated_at': now,
      });
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'prayer',
        entityId: prayerId,
        operationType: 'upsert',
        payload: {
          'title': normalizedTitle,
          'content': normalizedContent,
          'status': status,
          'createdAt': now,
          'updatedAt': now,
        },
        revision: now,
      );
    });
    return prayerId;
  }

  Future<void> updatePrayer({
    required String id,
    required String title,
    required String content,
    required String status,
  }) async {
    final normalizedTitle = title.trim();
    final normalizedContent = content.trim();
    if (normalizedTitle.isEmpty || normalizedTitle.length > 160) {
      throw ArgumentError.value(title, 'title', 'Title must be 1–160 chars.');
    }
    if (normalizedContent.length > 10000) {
      throw ArgumentError.value(
        content,
        'content',
        'Prayer content is too long.',
      );
    }
    if (!const {'active', 'answered', 'archived'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported prayer status.');
    }
    final ownerId = await _activeOwner();
    final rowId = _rowId(ownerId, id);
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((transaction) async {
      await _activeOwner(transaction);
      final changed = await transaction.update(
        'prayers',
        {
          'title': normalizedTitle,
          'content': normalizedContent,
          'status': status,
          'updated_at': now,
        },
        where: 'id = ? AND owner_id = ?',
        whereArgs: [rowId, ownerId],
      );
      if (changed == 0) throw StateError('Prayer not found for this account.');
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'prayer',
        entityId: id,
        operationType: 'upsert',
        payload: {
          'title': normalizedTitle,
          'content': normalizedContent,
          'status': status,
          'updatedAt': now,
        },
        revision: now,
      );
    });
  }

  Future<void> deletePrayer(String id) async {
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final rowId = _rowId(ownerId, id);
      final prayer = await transaction.query(
        'prayers',
        columns: ['id'],
        where: 'id = ? AND owner_id = ?',
        whereArgs: [rowId, ownerId],
        limit: 1,
      );
      if (prayer.isEmpty) return;
      final answers = await transaction.query(
        'prayer_answers',
        columns: ['id'],
        where: 'owner_id = ? AND prayer_id = ?',
        whereArgs: [ownerId, rowId],
      );
      final deletedAt = DateTime.now().toUtc().toIso8601String();
      for (final answer in answers) {
        await _outbox.enqueue(
          transaction,
          ownerId: ownerId,
          entityType: 'prayer_answer',
          entityId: _logicalId(ownerId, answer['id']! as String),
          operationType: 'delete',
          payload: {'deletedAt': deletedAt},
          revision: deletedAt,
        );
      }
      await transaction.delete(
        'prayers',
        where: 'id = ? AND owner_id = ?',
        whereArgs: [rowId, ownerId],
      );
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'prayer',
        entityId: id,
        operationType: 'delete',
        payload: {'deletedAt': deletedAt},
        revision: deletedAt,
      );
    });
  }

  Future<String> addAnswer(String prayerId, String note) async {
    final normalized = note.trim();
    if (normalized.isEmpty || normalized.length > 5000) {
      throw ArgumentError.value(
        note,
        'note',
        'Answer note must be 1–5000 chars.',
      );
    }
    late String answerId;
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final prayerRowId = _rowId(ownerId, prayerId);
      final prayer = await transaction.query(
        'prayers',
        columns: ['id'],
        where: 'id = ? AND owner_id = ?',
        whereArgs: [prayerRowId, ownerId],
        limit: 1,
      );
      if (prayer.isEmpty) {
        throw StateError('Prayer not found for this account.');
      }
      final now = DateTime.now().toUtc().toIso8601String();
      answerId = 'answer:${DateTime.now().toUtc().microsecondsSinceEpoch}';
      await transaction.insert('prayer_answers', {
        'id': _rowId(ownerId, answerId),
        'owner_id': ownerId,
        'prayer_id': prayerRowId,
        'note': normalized,
        'answered_at': now,
      });
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'prayer_answer',
        entityId: answerId,
        operationType: 'upsert',
        payload: {
          'prayerId': prayerId,
          'note': normalized,
          'answeredAt': now,
        },
        revision: now,
      );
    });
    return answerId;
  }

  Future<String> _activeOwner([Transaction? transaction]) async {
    final state = transaction == null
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
    if (state.isEmpty) throw StateError('No active local identity is set.');
    final ownerId = state.single['value']! as String;
    final account = transaction == null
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
    if (account.isEmpty || account.single['deletion_state'] != 'active') {
      throw StateError('The selected local identity is not active.');
    }
    return ownerId;
  }

  String _rowId(String ownerId, String id) =>
      ownerId == 'local' ? id : '$ownerId::$id';

  String _logicalId(String ownerId, String rowId) =>
      ownerId == 'local' ? rowId : rowId.substring(ownerId.length + 2);
}
