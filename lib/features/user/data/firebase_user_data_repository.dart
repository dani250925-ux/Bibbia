import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../bible/domain/bible_verse.dart';
import '../domain/user_data_repository.dart';

class FirebaseUserDataRepository implements UserDataRepository {
  FirebaseUserDataRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _savedVerses => _firestore
      .collection('users')
      .doc(_requireUid())
      .collection('saved_verses');

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Sign in before saving personal reading data.');
    }
    return uid;
  }

  @override
  Future<void> toggleSavedVerse(BibleVerse verse) async {
    final ref = _savedVerses.doc(verse.id);
    final existing = await ref.get();
    if (existing.exists) {
      await ref.delete();
    } else {
      await ref.set({
        'verseId': verse.id,
        'translationId': verse.translationId,
        'bookId': verse.bookId,
        'bookName': verse.bookName,
        'chapter': verse.chapter,
        'number': verse.number,
        'reference': verse.reference,
        'savedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Stream<List<Map<String, Object?>>> watchSavedVerses() =>
      _watchCollection('saved_verses', 'savedAt');

  @override
  Stream<List<Map<String, Object?>>> watchHighlights() =>
      _watchCollection('highlights', 'createdAt');

  @override
  Stream<List<Map<String, Object?>>> watchNotes() =>
      _watchCollection('notes', 'updatedAt');

  Stream<List<Map<String, Object?>>> _watchCollection(
    String collection,
    String timestampField,
  ) {
    return _firestore
        .collection('users')
        .doc(_requireUid())
        .collection(collection)
        .orderBy(timestampField, descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => <String, Object?>{'id': doc.id, ...doc.data()})
            .toList(growable: false));
  }

  @override
  Future<void> saveNote(BibleVerse verse, String note) async {
    await _firestore
        .collection('users')
        .doc(_requireUid())
        .collection('notes')
        .doc(verse.id)
        .set({
      'verseId': verse.id,
      'translationId': verse.translationId,
      'reference': verse.reference,
      'note': note.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> toggleHighlight(BibleVerse verse) async {
    final ref = _firestore
        .collection('users')
        .doc(_requireUid())
        .collection('highlights')
        .doc(verse.id);
    final existing = await ref.get();
    if (existing.exists) {
      await ref.delete();
    } else {
      await ref.set({
        'verseId': verse.id,
        'translationId': verse.translationId,
        'reference': verse.reference,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Future<void> saveHighlight(BibleVerse verse, String color) async {
    if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(color)) {
      throw ArgumentError.value(color, 'color', 'Expected a six-digit hex.');
    }
    await _firestore
        .collection('users')
        .doc(_requireUid())
        .collection('highlights')
        .doc(verse.id)
        .set({
      'verseId': verse.id,
      'translationId': verse.translationId,
      'reference': verse.reference,
      'color': color.toUpperCase(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteSavedVerse(BibleVerse verse) async {
    await _savedVerses.doc(verse.id).delete();
  }

  @override
  Future<void> deleteHighlight(BibleVerse verse) async {
    await _firestore
        .collection('users')
        .doc(_requireUid())
        .collection('highlights')
        .doc(verse.id)
        .delete();
  }

  @override
  Future<void> deleteNote(BibleVerse verse) async {
    await _firestore
        .collection('users')
        .doc(_requireUid())
        .collection('notes')
        .doc(verse.id)
        .delete();
  }

  @override
  Future<void> saveReadingPosition(
    String bookId,
    int chapter, {
    String? translationId,
  }) async {
    final ref = _firestore.collection('users').doc(_requireUid());
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = _dateKey(today);
    final yesterdayKey = _dateKey(today.subtract(const Duration(days: 1)));
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final data = snapshot.data() ?? <String, dynamic>{};
      final previousDate = data['lastReadDate'] as String?;
      final previousStats = data['readingStats'];
      final stats = previousStats is Map
          ? Map<String, Object?>.from(previousStats)
          : <String, Object?>{};
      final previousStreak = (stats['streakDays'] as num?)?.toInt() ?? 0;
      final readingDays = (stats['readingDays'] as num?)?.toInt() ?? 0;
      final streakDays = previousDate == todayKey
          ? previousStreak
          : previousDate == yesterdayKey
              ? previousStreak + 1
              : 1;
      transaction.set(
        ref,
        {
          'lastRead': {
            'bookId': bookId,
            'chapter': chapter,
            if (translationId != null) 'translationId': translationId,
          },
          'lastReadAt': FieldValue.serverTimestamp(),
          'lastReadDate': todayKey,
          'readingStats': {
            'streakDays': streakDays,
            'readingDays':
                previousDate == todayKey ? readingDays : readingDays + 1,
          },
        },
        SetOptions(merge: true),
      );
    });
  }

  String _dateKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  Future<Map<String, Object?>?> getReadingPosition() async {
    final doc = await _firestore.collection('users').doc(_requireUid()).get();
    final lastRead = doc.data()?['lastRead'];
    if (lastRead is! Map) return null;
    return Map<String, Object?>.from(lastRead);
  }

  @override
  Stream<Map<String, Object?>?> watchReadingStats() => _firestore
          .collection('users')
          .doc(_requireUid())
          .snapshots()
          .map((snapshot) {
        final stats = snapshot.data()?['readingStats'];
        return stats is Map ? Map<String, Object?>.from(stats) : null;
      });
}
