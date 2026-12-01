import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/local_sync_outbox.dart';
import '../domain/reading_plan.dart';
import '../domain/reading_plan_repository.dart';

class LocalReadingPlanRepository implements ReadingPlanRepository {
  LocalReadingPlanRepository(this._database)
      : _outbox = const LocalSyncOutbox();

  final AppDatabase _database;
  final LocalSyncOutbox _outbox;

  @override
  Stream<List<ReadingPlan>> watchPlans() => _database.watch(() async {
        final rows = await _database.raw.query(
          'reading_plans',
          orderBy: 'duration_days, title',
        );
        return rows
            .map((row) => ReadingPlan.fromMap(
                  row['id']! as String,
                  {
                    'title': row['title'],
                    'description': row['description'],
                    'durationDays': row['duration_days'],
                    'dayCount': row['day_count'],
                  },
                ))
            .toList(growable: false);
      });

  @override
  Future<void> startPlan(String planId) async {
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final plans = await transaction.query(
        'reading_plans',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [planId],
        limit: 1,
      );
      if (plans.isEmpty) {
        throw StateError('Reading plan "$planId" is not installed locally.');
      }
      final startedAt = DateTime.now().toUtc().toIso8601String();
      await transaction.insert(
        'account_plan_sessions',
        {
          'owner_id': ownerId,
          'plan_id': planId,
          'started_at': startedAt,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'plan_session',
        entityId: 'active',
        operationType: 'upsert',
        payload: {'planId': planId, 'startedAt': startedAt},
        revision: startedAt,
      );
    });
  }

  @override
  Future<void> completeDay(String planId, int day) async {
    await _database.transaction((transaction) async {
      final ownerId = await _activeOwner(transaction);
      final session = await transaction.query(
        'account_plan_sessions',
        where: 'owner_id = ? AND plan_id = ?',
        whereArgs: [ownerId, planId],
        limit: 1,
      );
      if (session.isEmpty) {
        throw StateError('Reading plan "$planId" is not active.');
      }
      final plan = await transaction.query(
        'reading_plans',
        columns: ['day_count'],
        where: 'id = ?',
        whereArgs: [planId],
        limit: 1,
      );
      final dayCount = (plan.single['day_count']! as num).toInt();
      if (day < 1 || day > dayCount) {
        throw RangeError.range(day, 1, dayCount, 'day');
      }
      final completed = await transaction.query(
        'account_plan_progress',
        columns: ['day'],
        where: 'owner_id = ? AND plan_id = ?',
        whereArgs: [ownerId, planId],
        orderBy: 'day',
      );
      final completedDays =
          completed.map((row) => (row['day']! as num).toInt()).toSet();
      if (completedDays.contains(day)) return;
      final nextDay = completedDays.length + 1;
      if (day != nextDay) {
        throw StateError('Complete reading plan day $nextDay before day $day.');
      }
      final completedAt = DateTime.now().toUtc().toIso8601String();
      await transaction.insert('account_plan_progress', {
        'owner_id': ownerId,
        'plan_id': planId,
        'day': day,
        'completed_at': completedAt,
      });
      await _outbox.enqueue(
        transaction,
        ownerId: ownerId,
        entityType: 'plan_completion',
        entityId: '$planId:$day',
        operationType: 'upsert',
        payload: {
          'planId': planId,
          'day': day,
          'completedAt': completedAt,
        },
        revision: completedAt,
      );
    });
  }

  @override
  Stream<Map<String, Object?>?> watchActivePlan() =>
      _database.watch(_loadActivePlan);

  Future<Map<String, Object?>?> _loadActivePlan() async {
    final rows = await _database.raw.query(
      'account_plan_sessions',
      where: 'owner_id = ?',
      whereArgs: [await _activeOwnerFromDatabase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final session = rows.single;
    final planId = session['plan_id']! as String;
    final progress = await _database.raw.query(
      'account_plan_progress',
      columns: ['day'],
      where: 'owner_id = ? AND plan_id = ?',
      whereArgs: [session['owner_id'], planId],
      orderBy: 'day',
    );
    return {
      'planId': planId,
      'startedAt': session['started_at'],
      'completedDays': progress
          .map((row) => (row['day']! as num).toInt())
          .toList(growable: false),
    };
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
    final ownerId = rows.single['value']! as String;
    final accounts = await transaction.query(
      'local_accounts',
      columns: ['deletion_state'],
      where: 'id = ?',
      whereArgs: [ownerId],
      limit: 1,
    );
    if (accounts.isEmpty || accounts.single['deletion_state'] != 'active') {
      throw StateError('The selected local identity is not active.');
    }
    return ownerId;
  }

  Future<String> _activeOwnerFromDatabase() async {
    final rows = await _database.raw.query(
      'app_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['active_owner_id'],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('No active local identity is set.');
    final ownerId = rows.single['value']! as String;
    final accounts = await _database.raw.query(
      'local_accounts',
      columns: ['deletion_state'],
      where: 'id = ?',
      whereArgs: [ownerId],
      limit: 1,
    );
    if (accounts.isEmpty || accounts.single['deletion_state'] != 'active') {
      throw StateError('The selected local identity is not active.');
    }
    return ownerId;
  }
}
