import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../features/auth/data/local_identity_repository.dart';
import '../database/app_database.dart';
import 'local_sync_outbox.dart';

class SyncOperation {
  const SyncOperation({
    required this.operationId,
    required this.ownerId,
    required this.entityType,
    required this.entityId,
    required this.operationType,
    required this.payload,
    required this.createdAt,
    required this.attemptCount,
  });

  factory SyncOperation.fromRow(Map<String, Object?> row) => SyncOperation(
        operationId: row['operation_id']! as String,
        ownerId: row['owner_id']! as String,
        entityType: row['entity_type']! as String,
        entityId: row['entity_id']! as String,
        operationType: row['operation_type']! as String,
        payload: Map<String, Object?>.from(
          jsonDecode(row['payload']! as String) as Map,
        ),
        createdAt: row['created_at']! as String,
        attemptCount: (row['attempt_count']! as num).toInt(),
      );

  final String operationId;
  final String ownerId;
  final String entityType;
  final String entityId;
  final String operationType;
  final Map<String, Object?> payload;
  final String createdAt;
  final int attemptCount;
}

class SyncConflictException implements Exception {
  const SyncConflictException(this.remotePayload);

  final Map<String, Object?> remotePayload;
}

abstract interface class SyncTransport {
  Future<void> apply(SyncOperation operation, {required String remoteUid});
  Future<List<Map<String, Object?>>> fetchRecords({
    required String remoteUid,
  });
}

class SyncRunResult {
  const SyncRunResult({
    required this.delivered,
    required this.conflicts,
    required this.retried,
    required this.cloudLinked,
  });

  final int delivered;
  final int conflicts;
  final int retried;
  final bool cloudLinked;
}

class SyncStatus {
  const SyncStatus({
    required this.cloudLinked,
    required this.pending,
    required this.conflicts,
    this.lastError,
  });

  final bool cloudLinked;
  final int pending;
  final int conflicts;
  final String? lastError;
}

class SyncConflictSummary {
  const SyncConflictSummary({
    required this.operationId,
    required this.entityType,
    required this.entityId,
  });

  final String operationId;
  final String entityType;
  final String entityId;
}

enum ConflictResolution { keepLocal, keepRemote }

class LocalSyncCoordinator {
  LocalSyncCoordinator({
    required AppDatabase database,
    required LocalIdentityRepository identity,
    required SyncTransport transport,
    DateTime Function()? clock,
    this.retryBase = const Duration(seconds: 2),
    this.retryMaximum = const Duration(hours: 1),
  })  : _database = database,
        _identity = identity,
        _transport = transport,
        _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final LocalIdentityRepository _identity;
  final SyncTransport _transport;
  final DateTime Function() _clock;
  final Duration retryBase;
  final Duration retryMaximum;
  final LocalSyncOutbox _outbox = const LocalSyncOutbox();
  Future<SyncRunResult>? _activeRun;

  Stream<SyncStatus> watchStatus() => _database.watch(_loadStatus);

  Stream<List<SyncConflictSummary>> watchConflicts() =>
      _database.watch(() async {
        final ownerId = await _identity.activeOwnerId;
        final rows = await _database.raw.query(
          'sync_conflicts',
          columns: ['operation_id', 'entity_type', 'entity_id'],
          where: 'owner_id = ?',
          whereArgs: [ownerId],
          orderBy: 'detected_at',
        );
        return rows
            .map(
              (row) => SyncConflictSummary(
                operationId: row['operation_id']! as String,
                entityType: row['entity_type']! as String,
                entityId: row['entity_id']! as String,
              ),
            )
            .toList(growable: false);
      });

  Future<SyncStatus> _loadStatus() async {
    final ownerId = await _identity.activeOwnerId;
    final remoteUid = await _identity.remoteUidFor(ownerId);
    final rows = await _database.raw.query(
      'sync_outbox',
      columns: ['status', 'last_error'],
      where: 'owner_id = ?',
      whereArgs: [ownerId],
    );
    final conflicts = rows.where((row) => row['status'] == 'conflict').length;
    final pending = remoteUid.isEmpty
        ? 0
        : rows.where((row) => row['status'] != 'conflict').length;
    final errors = rows
        .map((row) => row['last_error'] as String?)
        .whereType<String>()
        .toList();
    final syncState = await _database.raw.query(
      'sync_state',
      columns: ['last_error'],
      where: 'owner_id = ?',
      whereArgs: [ownerId],
      limit: 1,
    );
    return SyncStatus(
      cloudLinked: remoteUid.isNotEmpty,
      pending: pending,
      conflicts: conflicts,
      lastError: errors.isEmpty
          ? (syncState.isEmpty
              ? null
              : syncState.single['last_error'] as String?)
          : errors.last,
    );
  }

  Future<Duration?> nextRetryDelay() async {
    final ownerId = await _identity.activeOwnerId;
    if (await _identity.remoteUidFor(ownerId) == '') return null;
    final rows = await _database.raw.query(
      'sync_outbox',
      columns: ['next_attempt_at'],
      where: 'owner_id = ? AND status = ?',
      whereArgs: [ownerId, 'pending'],
      orderBy: 'next_attempt_at',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final nextAttemptAt = rows.single['next_attempt_at'] as String?;
    if (nextAttemptAt == null) return Duration.zero;
    final nextAttempt = DateTime.parse(nextAttemptAt);
    final delay = nextAttempt.difference(_clock().toUtc());
    return delay.isNegative ? Duration.zero : delay;
  }

  Future<void> _mergeRemoteRecord(
    String ownerId,
    String remoteUid,
    Map<String, Object?> remote,
  ) async {
    if (remote['ownerId'] != remoteUid) {
      throw const FormatException('Remote record belongs to another account.');
    }
    final entityType = remote['entityType'];
    final entityId = remote['entityId'];
    final operationId = remote['lastOperationId'];
    final revision = remote['updatedAt'];
    final payloadValue = remote['payload'];
    if (entityType is! String ||
        entityId is! String ||
        operationId is! String ||
        revision is! String ||
        payloadValue is! Map) {
      throw const FormatException('Remote record shape is invalid.');
    }
    final payload = Map<String, Object?>.from(payloadValue);
    final queued = await _database.raw.query(
      'sync_outbox',
      where: 'owner_id = ? AND entity_type = ? AND entity_id = ? '
          'AND status != ?',
      whereArgs: [ownerId, entityType, entityId, 'conflict'],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (queued.isNotEmpty) {
      final local = SyncOperation.fromRow(queued.single);
      if (local.operationId == operationId) return;
      if (revision.compareTo(local.createdAt) > 0) {
        await _persistConflict(local, remote);
      }
      return;
    }
    final remoteOperation = SyncOperation(
      operationId: operationId,
      ownerId: ownerId,
      entityType: entityType,
      entityId: entityId,
      operationType: remote['deleted'] == true ? 'delete' : 'upsert',
      payload: payload,
      createdAt: revision,
      attemptCount: 0,
    );
    await _database.transaction((transaction) async {
      final accounts = await transaction.query(
        'local_accounts',
        columns: ['deletion_state'],
        where: 'id = ?',
        whereArgs: [ownerId],
        limit: 1,
      );
      if (accounts.isEmpty || accounts.single['deletion_state'] != 'active') {
        return;
      }
      await _applyRemoteConflict(transaction, remoteOperation, remote);
    });
  }

  Future<SyncRunResult> runOnce() {
    final activeRun = _activeRun;
    if (activeRun != null) return activeRun;

    late final Future<SyncRunResult> run;
    run = _runOnce().whenComplete(() {
      if (identical(_activeRun, run)) _activeRun = null;
    });
    _activeRun = run;
    return run;
  }

  Future<SyncRunResult> _runOnce() async {
    final ownerId = await _identity.activeOwnerId;
    final remoteUid = await _identity.remoteUidFor(ownerId);
    if (remoteUid.isEmpty) {
      return const SyncRunResult(
        delivered: 0,
        conflicts: 0,
        retried: 0,
        cloudLinked: false,
      );
    }

    final pendingDeletions = await _database.raw.query(
      'sync_outbox',
      columns: ['operation_id'],
      where: 'owner_id = ? AND entity_type = ?',
      whereArgs: [ownerId, 'account_deletion'],
      limit: 1,
    );
    final deletingAccount = pendingDeletions.isNotEmpty;
    final now = _clock().toUtc();
    final rows = await _database.raw.query(
      'sync_outbox',
      where: 'owner_id = ? AND status IN (?, ?) '
          'AND (next_attempt_at IS NULL OR next_attempt_at <= ?)',
      whereArgs: [
        ownerId,
        'pending',
        'syncing',
        now.toIso8601String(),
      ],
      orderBy: 'created_at, operation_id',
    );
    var delivered = 0;
    var conflicts = 0;
    var retried = 0;
    var deletionConfirmed = false;
    for (final row in rows) {
      final operation = SyncOperation.fromRow(row);
      await _database.transaction((transaction) async {
        await transaction.update(
          'sync_outbox',
          {'status': 'syncing'},
          where: 'operation_id = ? AND owner_id = ?',
          whereArgs: [operation.operationId, ownerId],
        );
      });
      try {
        await _transport.apply(operation, remoteUid: remoteUid);
        await _database.transaction((transaction) async {
          await transaction.delete(
            'sync_outbox',
            where: 'operation_id = ? AND owner_id = ?',
            whereArgs: [operation.operationId, ownerId],
          );
          if (operation.entityType == 'account_deletion') {
            await transaction.update(
              'local_accounts',
              {'deletion_state': 'confirmed'},
              where: 'id = ? AND remote_uid = ? AND deletion_state = ?',
              whereArgs: [ownerId, remoteUid, 'pending'],
            );
            await transaction.delete(
              'sync_state',
              where: 'owner_id = ?',
              whereArgs: [ownerId],
            );
          }
        });
        if (operation.entityType == 'account_deletion') {
          deletionConfirmed = true;
        }
        delivered++;
      } on SyncConflictException catch (error) {
        await _persistConflict(operation, error.remotePayload);
        conflicts++;
      } catch (error) {
        await _persistRetry(operation, error);
        retried++;
      }
    }
    if (deletingAccount) {
      return SyncRunResult(
        delivered: delivered,
        conflicts: conflicts,
        retried: retried,
        cloudLinked: !deletionConfirmed,
      );
    }
    try {
      final remoteRecords = await _transport.fetchRecords(remoteUid: remoteUid);
      for (final record in remoteRecords) {
        await _mergeRemoteRecord(ownerId, remoteUid, record);
      }
      final accountStillActive =
          await _database.transaction((transaction) async {
        final accounts = await transaction.query(
          'local_accounts',
          columns: ['deletion_state'],
          where: 'id = ?',
          whereArgs: [ownerId],
          limit: 1,
        );
        if (accounts.isEmpty || accounts.single['deletion_state'] != 'active') {
          return false;
        }
        await transaction.insert(
          'sync_state',
          {
            'owner_id': ownerId,
            'last_error': null,
            'last_attempt_at': _clock().toUtc().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return true;
      });
      if (!accountStillActive) {
        final state = await _database.raw.query(
          'local_accounts',
          columns: ['deletion_state'],
          where: 'id = ?',
          whereArgs: [ownerId],
          limit: 1,
        );
        return SyncRunResult(
          delivered: delivered,
          conflicts: conflicts,
          retried: retried,
          cloudLinked:
              state.isNotEmpty && state.single['deletion_state'] == 'pending',
        );
      }
    } catch (error) {
      await _database.transaction((transaction) async {
        final accounts = await transaction.query(
          'local_accounts',
          columns: ['deletion_state'],
          where: 'id = ?',
          whereArgs: [ownerId],
          limit: 1,
        );
        if (accounts.isEmpty || accounts.single['deletion_state'] != 'active') {
          return;
        }
        await transaction.insert(
          'sync_state',
          {
            'owner_id': ownerId,
            'last_error': error.runtimeType.toString(),
            'last_attempt_at': _clock().toUtc().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      });
      if (retried == 0) retried++;
    }
    return SyncRunResult(
      delivered: delivered,
      conflicts: conflicts,
      retried: retried,
      cloudLinked: true,
    );
  }

  Future<void> resolveConflict(
    String operationId,
    ConflictResolution resolution,
  ) async {
    await _database.transaction((transaction) async {
      final rows = await transaction.query(
        'sync_outbox',
        where: 'operation_id = ? AND status = ?',
        whereArgs: [operationId, 'conflict'],
        limit: 1,
      );
      final conflictRows = await transaction.query(
        'sync_conflicts',
        where: 'operation_id = ?',
        whereArgs: [operationId],
        limit: 1,
      );
      if (rows.isEmpty || conflictRows.isEmpty) {
        throw StateError('The selected sync conflict no longer exists.');
      }
      final operation = SyncOperation.fromRow(rows.single);
      final conflict = conflictRows.single;
      if (resolution == ConflictResolution.keepRemote) {
        await _applyRemoteConflict(
          transaction,
          operation,
          Map<String, Object?>.from(
            jsonDecode(conflict['remote_payload']! as String) as Map,
          ),
        );
      } else {
        final remote = Map<String, Object?>.from(
          jsonDecode(conflict['remote_payload']! as String) as Map,
        );
        final revision = _revisionAfter(remote['updatedAt']);
        await transaction.delete(
          'sync_outbox',
          where: 'operation_id = ?',
          whereArgs: [operationId],
        );
        await _outbox.enqueue(
          transaction,
          ownerId: operation.ownerId,
          entityType: operation.entityType,
          entityId: operation.entityId,
          operationType: operation.operationType,
          payload: operation.payload,
          revision: revision,
        );
      }
      await transaction.delete(
        'sync_conflicts',
        where: 'operation_id = ?',
        whereArgs: [operationId],
      );
    });
  }

  String _revisionAfter(Object? remoteRevision) {
    final now = _clock().toUtc();
    final remote = remoteRevision is String
        ? DateTime.tryParse(remoteRevision)?.toUtc()
        : null;
    final revision = remote != null && !now.isAfter(remote)
        ? remote.add(const Duration(microseconds: 1))
        : now;
    return revision.toIso8601String();
  }

  Future<void> _persistConflict(
    SyncOperation operation,
    Map<String, Object?> remotePayload,
  ) async {
    final payload = jsonEncode(remotePayload);
    await _database.transaction((transaction) async {
      final accounts = await transaction.query(
        'local_accounts',
        columns: ['deletion_state'],
        where: 'id = ?',
        whereArgs: [operation.ownerId],
        limit: 1,
      );
      if (accounts.isEmpty || accounts.single['deletion_state'] != 'active') {
        return;
      }
      await transaction.update(
        'sync_outbox',
        {'status': 'conflict', 'last_error': 'Sync conflict'},
        where: 'operation_id = ?',
        whereArgs: [operation.operationId],
      );
      await transaction.insert(
        'sync_conflicts',
        {
          'conflict_id': operation.operationId,
          'owner_id': operation.ownerId,
          'entity_type': operation.entityType,
          'entity_id': operation.entityId,
          'operation_id': operation.operationId,
          'local_payload': jsonEncode(operation.payload),
          'remote_payload': payload,
          'detected_at': _clock().toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> _persistRetry(SyncOperation operation, Object error) async {
    final attempts = operation.attemptCount + 1;
    final multiplier = 1 << (attempts > 20 ? 20 : attempts - 1);
    final delayMilliseconds = (retryBase.inMilliseconds * multiplier).clamp(
      0,
      retryMaximum.inMilliseconds,
    );
    final nextAttempt =
        _clock().toUtc().add(Duration(milliseconds: delayMilliseconds));
    await _database.transaction((transaction) async {
      await transaction.update(
        'sync_outbox',
        {
          'status': 'pending',
          'attempt_count': attempts,
          'next_attempt_at': nextAttempt.toIso8601String(),
          'last_error': error.runtimeType.toString(),
        },
        where: 'operation_id = ?',
        whereArgs: [operation.operationId],
      );
    });
  }

  Future<void> _applyRemoteConflict(
    Transaction transaction,
    SyncOperation operation,
    Map<String, Object?> remote,
  ) async {
    final payloadValue = remote['payload'];
    final payload = payloadValue is Map
        ? Map<String, Object?>.from(payloadValue)
        : <String, Object?>{};
    final deleted = remote['deleted'] == true;
    switch (operation.entityType) {
      case 'bookmark':
      case 'highlight':
      case 'note':
        final table = switch (operation.entityType) {
          'bookmark' => 'bookmarks',
          'highlight' => 'highlights',
          _ => 'notes',
        };
        final rowId = operation.ownerId == 'local'
            ? operation.entityId
            : '${operation.ownerId}::${operation.entityId}';
        await transaction.delete(
          table,
          where: 'owner_id = ? AND id = ?',
          whereArgs: [operation.ownerId, rowId],
        );
        if (!deleted) {
          final verseId = payload['verseId'] as String? ?? operation.entityId;
          final verseRows = await transaction.query(
            'bible_verses',
            columns: ['text'],
            where: 'id = ?',
            whereArgs: [verseId],
            limit: 1,
          );
          final row = <String, Object?>{
            'id': rowId,
            'owner_id': operation.ownerId,
            'verse_id': verseId,
            'translation_id': payload['translationId'] ?? '',
            'book_id': payload['bookId'] ?? '',
            'book_name': payload['bookName'] ?? '',
            'chapter': payload['chapter'] ?? 1,
            'verse_number': payload['number'] ?? 1,
            'text': verseRows.isEmpty ? '' : verseRows.single['text'],
            'reference': payload['reference'] ?? '',
          };
          if (operation.entityType == 'bookmark') {
            row['created_at'] = payload['createdAt'] ?? remote['updatedAt'];
          } else if (operation.entityType == 'highlight') {
            row['color'] = payload['color'] ?? '#E7C768';
            row['created_at'] = payload['createdAt'] ?? remote['updatedAt'];
          } else {
            row['note'] = payload['note'] ?? '';
            row['updated_at'] = payload['updatedAt'] ?? remote['updatedAt'];
          }
          await transaction.insert(table, row);
        }
        break;
      case 'plan_completion':
        if (deleted) {
          await transaction.delete(
            'account_plan_progress',
            where: 'owner_id = ? AND plan_id = ? AND day = ?',
            whereArgs: [
              operation.ownerId,
              payload['planId'],
              payload['day'],
            ],
          );
        } else {
          await transaction.insert(
            'account_plan_progress',
            {
              'owner_id': operation.ownerId,
              'plan_id': payload['planId'],
              'day': payload['day'],
              'completed_at': payload['completedAt'] ?? remote['updatedAt'],
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        break;
      case 'plan_session':
        if (deleted) {
          await transaction.delete(
            'account_plan_sessions',
            where: 'owner_id = ?',
            whereArgs: [operation.ownerId],
          );
        } else {
          await transaction.insert(
            'account_plan_sessions',
            {
              'owner_id': operation.ownerId,
              'plan_id': payload['planId'],
              'started_at': payload['startedAt'] ?? remote['updatedAt'],
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        break;
      case 'reading_position':
        if (deleted) {
          await transaction.delete(
            'account_reading_position',
            where: 'owner_id = ?',
            whereArgs: [operation.ownerId],
          );
        } else {
          await transaction.insert(
            'account_reading_position',
            {
              'owner_id': operation.ownerId,
              'translation_id': payload['translationId'],
              'book_id': payload['bookId'],
              'chapter': payload['chapter'],
              'updated_at': payload['updatedAt'] ?? remote['updatedAt'],
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        break;
      case 'reading_history':
        if (deleted) {
          await transaction.delete(
            'account_reading_history',
            where: 'owner_id = ? AND read_date = ? AND translation_id = ? '
                'AND book_id = ? AND chapter = ?',
            whereArgs: [
              operation.ownerId,
              payload['readDate'],
              payload['translationId'],
              payload['bookId'],
              payload['chapter'],
            ],
          );
        } else {
          await transaction.insert(
            'account_reading_history',
            {
              'owner_id': operation.ownerId,
              'read_date': payload['readDate'],
              'translation_id': payload['translationId'],
              'book_id': payload['bookId'],
              'chapter': payload['chapter'],
              'read_at': payload['readAt'] ?? remote['updatedAt'],
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        break;
      case 'prayer':
        final rowId = operation.ownerId == 'local'
            ? operation.entityId
            : '${operation.ownerId}::${operation.entityId}';
        await transaction.delete(
          'prayers',
          where: 'owner_id = ? AND id = ?',
          whereArgs: [operation.ownerId, rowId],
        );
        if (!deleted) {
          await transaction.insert('prayers', {
            'id': rowId,
            'owner_id': operation.ownerId,
            'title': payload['title'] ?? '',
            'content': payload['content'] ?? '',
            'status': payload['status'] ?? 'active',
            'created_at': payload['createdAt'] ?? remote['updatedAt'],
            'updated_at': payload['updatedAt'] ?? remote['updatedAt'],
          });
        }
        break;
      case 'prayer_answer':
        final answerRowId = operation.ownerId == 'local'
            ? operation.entityId
            : '${operation.ownerId}::${operation.entityId}';
        await transaction.delete(
          'prayer_answers',
          where: 'owner_id = ? AND id = ?',
          whereArgs: [operation.ownerId, answerRowId],
        );
        if (!deleted) {
          final prayerId = payload['prayerId']! as String;
          final prayerRowId = operation.ownerId == 'local'
              ? prayerId
              : '${operation.ownerId}::$prayerId';
          await transaction.insert('prayer_answers', {
            'id': answerRowId,
            'owner_id': operation.ownerId,
            'prayer_id': prayerRowId,
            'note': payload['note'] ?? '',
            'answered_at': payload['answeredAt'] ?? remote['updatedAt'],
          });
        }
        break;
      case 'preference':
        if (deleted) {
          await transaction.delete(
            'account_preferences',
            where: 'owner_id = ? AND key = ?',
            whereArgs: [operation.ownerId, payload['key']],
          );
        } else {
          await transaction.insert(
            'account_preferences',
            {
              'owner_id': operation.ownerId,
              'key': payload['key'],
              'value': payload['value'],
              'updated_at': payload['updatedAt'] ?? remote['updatedAt'],
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        break;
      default:
        throw StateError(
          'No local conflict resolver exists for ${operation.entityType}.',
        );
    }
    await transaction.delete(
      'sync_outbox',
      where: 'operation_id = ?',
      whereArgs: [operation.operationId],
    );
  }
}
