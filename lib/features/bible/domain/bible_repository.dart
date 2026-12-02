import 'bible_book.dart';
import 'bible_translation.dart';
import 'bible_verse.dart';

abstract interface class BibleRepository {
  Stream<List<BibleTranslation>> watchTranslations();
  Stream<List<BibleBook>> watchBooks(String translationId);
  Future<List<BibleVerse>> getChapter(
    String translationId,
    String bookId,
    int chapter,
  );
  Future<BibleVerse?> getVerseOfTheDay();
  Future<List<BibleVerse>> search(
    String translationId,
    String query, {
    String? bookId,
    bool exactPhrase = false,
  });
}
