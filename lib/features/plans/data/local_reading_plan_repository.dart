import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/reading_plan.dart';
import '../domain/reading_plan_repository.dart';

class LocalReadingPlanRepository implements ReadingPlanRepository {
  LocalReadingPlanRepository(this._database);

  final AppDatabase _database;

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
      await transaction.insert(
        'reading_plan_sessions',
        {
          'id': 1,
          'plan_id': planId,
          'started_at': DateTime.now().toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<void> completeDay(String planId, int day) async {
    await _database.transaction((transaction) async {
      final session = await transaction.query(
        'reading_plan_sessions',
        where: 'id = 1 AND plan_id = ?',
        whereArgs: [planId],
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
        'reading_plan_progress',
        columns: ['day'],
        where: 'plan_id = ?',
        whereArgs: [planId],
        orderBy: 'day',
      );
      final completedDays =
          completed.map((row) => (row['day']! as num).toInt()).toSet();
      if (completedDays.contains(day)) return;
      final nextDay = completedDays.length + 1;
      if (day != nextDay) {
        throw StateError('Complete reading plan day $nextDay before day $day.');
      }
      await transaction.insert('reading_plan_progress', {
        'plan_id': planId,
        'day': day,
        'completed_at': DateTime.now().toUtc().toIso8601String(),
      });
    });
  }

  @override
  Stream<Map<String, Object?>?> watchActivePlan() =>
      _database.watch(_loadActivePlan);

  Future<Map<String, Object?>?> _loadActivePlan() async {
    final rows = await _database.raw.query(
      'reading_plan_sessions',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final session = rows.single;
    final planId = session['plan_id']! as String;
    final progress = await _database.raw.query(
      'reading_plan_progress',
      columns: ['day'],
      where: 'plan_id = ?',
      whereArgs: [planId],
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
}
