import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/bible_book.dart';
import '../domain/bible_repository.dart';
import '../domain/bible_translation.dart';
import '../domain/bible_verse.dart';

class FirebaseBibleRepository implements BibleRepository {
  FirebaseBibleRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<List<BibleTranslation>> watchTranslations() => _firestore
      .collection('bible_translations')
      .orderBy('position')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => BibleTranslation.fromMap(doc.id, doc.data()))
          .toList(growable: false));

  @override
  Stream<List<BibleBook>> watchBooks(String translationId) => _firestore
      .collection('bible_books')
      .where('translationId', isEqualTo: translationId)
      .orderBy('position')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => BibleBook.fromMap(doc.id, doc.data()))
          .toList(growable: false));

  @override
  Future<List<BibleVerse>> getChapter(
    String translationId,
    String bookId,
    int chapter,
  ) async {
    final snapshot = await _firestore
        .collection('bible_verses')
        .where('translationId', isEqualTo: translationId)
        .where('bookId', isEqualTo: bookId)
        .where('chapter', isEqualTo: chapter)
        .orderBy('number')
        .get();
    return snapshot.docs
        .map((doc) => BibleVerse.fromMap(doc.id, doc.data()))
        .toList(growable: false);
  }

  @override
  Future<BibleVerse?> getVerseOfTheDay() async {
    final snapshot = await _firestore
        .collection('daily_content')
        .doc('verse_of_the_day')
        .get();
    final data = snapshot.data();
    return data == null ? null : BibleVerse.fromMap(snapshot.id, data);
  }

  @override
  Future<List<BibleVerse>> search(String translationId, String query) async {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return const [];
    final snapshot = await _firestore
        .collection('bible_verses')
        .where('translationId', isEqualTo: translationId)
        .orderBy('bookId')
        .limit(5000)
        .get();
    return snapshot.docs
        .map((doc) => BibleVerse.fromMap(doc.id, doc.data()))
        .where((verse) => verse.text.toLowerCase().contains(normalizedQuery))
        .take(100)
        .toList(growable: false);
  }
}
