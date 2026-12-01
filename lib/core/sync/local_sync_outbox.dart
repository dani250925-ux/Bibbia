import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

class LocalSyncOutbox {
  const LocalSyncOutbox();

  Future<String> enqueue(
    Transaction transaction, {
    required String ownerId,
    required String entityType,
    required String entityId,
    required String operationType,
    required Map<String, Object?> payload,
    required String revision,
  }) async {
    final operationId = base64Url.encode(
      utf8.encode(
        '$ownerId|$entityType|$entityId|$operationType|$revision',
      ),
    );
    if (operationType == 'delete') {
      await transaction.insert(
        'sync_tombstones',
        {
          'owner_id': ownerId,
          'entity_type': entityType,
          'entity_id': entityId,
          'operation_id': operationId,
          'deleted_at': revision,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else if (operationType == 'upsert') {
      await transaction.delete(
        'sync_tombstones',
        where: 'owner_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [ownerId, entityType, entityId],
      );
    }
    await transaction.insert(
      'sync_outbox',
      {
        'operation_id': operationId,
        'owner_id': ownerId,
        'entity_type': entityType,
        'entity_id': entityId,
        'operation_type': operationType,
        'payload': jsonEncode(payload),
        'created_at': revision,
        'status': 'pending',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return operationId;
  }
}
