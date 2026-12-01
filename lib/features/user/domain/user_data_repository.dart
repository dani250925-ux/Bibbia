import '../../bible/domain/bible_verse.dart';

abstract interface class UserDataRepository {
  Future<void> toggleSavedVerse(BibleVerse verse);
  Stream<List<Map<String, Object?>>> watchSavedVerses();
  Stream<List<Map<String, Object?>>> watchHighlights();
  Stream<List<Map<String, Object?>>> watchNotes();
  Future<void> saveNote(BibleVerse verse, String note);
  Future<void> toggleHighlight(BibleVerse verse);
  Future<void> saveHighlight(BibleVerse verse, String color);
  Future<void> deleteSavedVerse(BibleVerse verse);
  Future<void> deleteHighlight(BibleVerse verse);
  Future<void> deleteNote(BibleVerse verse);
  Future<void> saveReadingPosition(
    String bookId,
    int chapter, {
    String? translationId,
  });
  Future<Map<String, Object?>?> getReadingPosition();
  Stream<Map<String, Object?>?> watchReadingStats();
}
