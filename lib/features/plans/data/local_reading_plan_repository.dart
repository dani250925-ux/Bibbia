import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/local_sync_outbox.dart';
import '../domain/reading_plan.dart';
import '../domain/reading_passage.dart';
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

  @override
  Future<List<ReadingPassage>> getDayReadings(String planId, int day) async {
    final planRows = await _database.raw.query(
      'reading_plans',
      columns: ['day_count'],
      where: 'id = ?',
      whereArgs: [planId],
      limit: 1,
    );
    if (planRows.isEmpty) {
      throw StateError('Reading plan "$planId" is not installed locally.');
    }
    final dayCount = (planRows.single['day_count']! as num).toInt();
    if (day < 1 || day > dayCount) {
      throw RangeError.range(day, 1, dayCount, 'day');
    }
    final books = await _database.raw.query(
      'bible_books',
      columns: ['id', 'name', 'chapter_count', 'position'],
      where: 'translation_id = ?',
      whereArgs: ['engwebp'],
      orderBy: 'position',
    );
    if (books.isEmpty) {
      throw StateError(
        'Reading schedules require the approved WEB Bible to be installed.',
      );
    }

    if (planId == 'plan_7_gospels') {
      return _sevenDayReadings(day, books);
    }
    final chapters = <_BookChapter>[];
    final includeGospels = planId == 'plan_30_gospels';
    if (!includeGospels && planId != 'plan_90_bible') {
      throw StateError('No offline schedule exists for "$planId".');
    }
    const gospelIds = {'matthew', 'mark', 'luke', 'john'};
    for (final book in books) {
      final bookId = book['id']! as String;
      if (includeGospels && !gospelIds.contains(bookId)) continue;
      final chapterCount = (book['chapter_count']! as num).toInt();
      for (var chapter = 1; chapter <= chapterCount; chapter++) {
        chapters.add(
          _BookChapter(
            id: bookId,
            name: book['name']! as String,
            chapter: chapter,
          ),
        );
      }
    }
    final start = (day - 1) * chapters.length ~/ dayCount;
    final end = day * chapters.length ~/ dayCount;
    final passages = <ReadingPassage>[];
    for (final entry in chapters.sublist(start, end)) {
      if (passages.isNotEmpty &&
          passages.last.bookId == entry.id &&
          passages.last.endChapter + 1 == entry.chapter) {
        final previous = passages.removeLast();
        passages.add(
          ReadingPassage(
            bookId: previous.bookId,
            bookName: previous.bookName,
            startChapter: previous.startChapter,
            endChapter: entry.chapter,
          ),
        );
      } else {
        passages.add(
          ReadingPassage(
            bookId: entry.id,
            bookName: entry.name,
            startChapter: entry.chapter,
            endChapter: entry.chapter,
          ),
        );
      }
    }
    return passages;
  }

  List<ReadingPassage> _sevenDayReadings(
    int day,
    List<Map<String, Object?>> books,
  ) {
    const schedule = [
      ('john', 1, 1, 18),
      ('mark', 1, 14, 20),
      ('mark', 4, 35, 41),
      ('mark', 8, 27, 38),
      ('mark', 10, 46, 52),
      ('mark', 15, 21, 39),
      ('mark', 16, 1, 8),
    ];
    final (bookId, chapter, startVerse, endVerse) = schedule[day - 1];
    final matches = books.where((book) => book['id'] == bookId);
    if (matches.isEmpty) {
      throw StateError('The installed Bible is missing book "$bookId".');
    }
    final book = matches.single;
    final chapterCount = (book['chapter_count']! as num).toInt();
    if (chapter > chapterCount) {
      throw StateError('The installed Bible is missing $bookId $chapter.');
    }
    return [
      ReadingPassage(
        bookId: bookId,
        bookName: book['name']! as String,
        startChapter: chapter,
        endChapter: chapter,
        startVerse: startVerse,
        endVerse: endVerse,
      ),
    ];
  }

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

class _BookChapter {
  const _BookChapter({
    required this.id,
    required this.name,
    required this.chapter,
  });

  final String id;
  final String name;
  final int chapter;
}
