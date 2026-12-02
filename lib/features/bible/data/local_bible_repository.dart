import '../../../core/database/app_database.dart';
import '../../../core/database/platform_fts4_support.dart';
import '../domain/bible_book.dart';
import '../domain/bible_repository.dart';
import '../domain/bible_search_normalizer.dart';
import '../domain/bible_translation.dart';
import '../domain/bible_verse.dart';

class LocalBibleRepository implements BibleRepository {
  LocalBibleRepository(this._database, {bool? useFts4})
      : _useFts4 = useFts4 ?? platformSupportsFts4;

  final AppDatabase _database;
  final bool _useFts4;

  @override
  Stream<List<BibleTranslation>> watchTranslations() =>
      _database.watch(() async {
        final rows = await _database.raw.query(
          'bible_translations',
          orderBy: 'position',
        );
        return rows
            .map((row) => BibleTranslation.fromMap(
                  row['id']! as String,
                  row,
                ))
            .toList(growable: false);
      });

  @override
  Stream<List<BibleBook>> watchBooks(String translationId) =>
      _database.watch(() async {
        final rows = await _database.raw.query(
          'bible_books',
          where: 'translation_id = ?',
          whereArgs: [translationId],
          orderBy: 'position',
        );
        return rows
            .map((row) => BibleBook(
                  id: row['id']! as String,
                  name: row['name']! as String,
                  testament: row['testament']! as String,
                  chapterCount: (row['chapter_count']! as num).toInt(),
                  position: (row['position']! as num).toInt(),
                ))
            .toList(growable: false);
      });

  @override
  Future<List<BibleVerse>> getChapter(
    String translationId,
    String bookId,
    int chapter,
  ) async {
    final rows = await _database.raw.query(
      'bible_verses',
      where: 'translation_id = ? AND book_id = ? AND chapter = ?',
      whereArgs: [translationId, bookId, chapter],
      orderBy: 'number',
    );
    return rows.map(_verseFromRow).toList(growable: false);
  }

  @override
  Future<BibleVerse?> getVerseOfTheDay() async {
    final translations = await _database.raw.query(
      'bible_translations',
      columns: ['id'],
      orderBy: 'position',
      limit: 1,
    );
    if (translations.isEmpty) return null;
    final translationId = translations.single['id']! as String;
    final countRows = await _database.raw.rawQuery(
      'SELECT COUNT(*) AS count FROM bible_verses WHERE translation_id = ?',
      [translationId],
    );
    final count = (countRows.single['count']! as num).toInt();
    if (count == 0) return null;
    final day = DateTime.now().toUtc().difference(DateTime.utc(1970)).inDays;
    final rows = await _database.raw.query(
      'bible_verses',
      where: 'translation_id = ?',
      whereArgs: [translationId],
      orderBy: 'book_position, chapter, number',
      limit: 1,
      offset: day % count,
    );
    return rows.isEmpty ? null : _verseFromRow(rows.single);
  }

  @override
  Future<List<BibleVerse>> search(
    String translationId,
    String query, {
    String? bookId,
    bool exactPhrase = false,
  }) async {
    final normalizedQuery = BibleSearchNormalizer.normalize(query);
    if (normalizedQuery.isEmpty) return const [];
    final tokens = normalizedQuery.split(' ');

    final conditions = <String>['s.translation_id = ?'];
    final args = <Object?>[translationId];
    if (bookId != null) {
      conditions.add('s.book_id = ?');
      args.add(bookId);
    }
    if (exactPhrase) {
      conditions.add('instr(s.normalized_text, ?) > 0');
      args.add(normalizedQuery);
    } else {
      for (final token in tokens) {
        conditions.add("instr(' ' || s.normalized_text || ' ', ?) > 0");
        args.add(' $token ');
      }
    }
    if (_useFts4) {
      final match = exactPhrase ? '"$normalizedQuery"' : tokens.join(' OR ');
      conditions.add(
        'v.rowid IN (SELECT docid FROM bible_verses_fts WHERE bible_verses_fts MATCH ?)',
      );
      args.add(match);
    }
    final rows = await _database.raw.rawQuery(
      '''
      SELECT v.*
      FROM bible_verse_search AS s
      JOIN bible_verses AS v ON v.id = s.verse_id
      WHERE ${conditions.join(' AND ')}
      ORDER BY
        CASE
          WHEN s.normalized_text = ? THEN 0
          WHEN instr(s.normalized_text, ?) = 1 THEN 1
          WHEN instr(s.normalized_text, ?) > 0 THEN 2
          ELSE 3
        END,
        v.book_position, v.chapter, v.number
      LIMIT 100
      ''',
      [
        ...args,
        normalizedQuery,
        normalizedQuery,
        normalizedQuery,
      ],
    );
    return rows.map(_verseFromRow).toList(growable: false);
  }

  BibleVerse _verseFromRow(Map<String, Object?> row) => BibleVerse(
        id: row['id']! as String,
        bookId: row['book_id']! as String,
        bookName: row['book_name']! as String,
        chapter: (row['chapter']! as num).toInt(),
        number: (row['number']! as num).toInt(),
        text: row['text']! as String,
        translationId: row['translation_id']! as String,
        audioUrl: row['audio_url'] as String?,
      );
}
