import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/reading_plan.dart';
import '../domain/reading_passage.dart';
import '../domain/reading_plan_repository.dart';

class FirebaseReadingPlanRepository implements ReadingPlanRepository {
  FirebaseReadingPlanRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Sign in before starting a reading plan.');
    }
    return uid;
  }

  @override
  Stream<List<ReadingPlan>> watchPlans() => _firestore
      .collection('reading_plans')
      .orderBy('durationDays')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => ReadingPlan.fromMap(doc.id, doc.data()))
          .toList(growable: false));

  @override
  Future<void> startPlan(String planId) async {
    await _firestore
        .collection('users')
        .doc(_uid)
        .collection('reading_progress')
        .doc('active')
        .set({
      'planId': planId,
      'completedDays': <int>[],
      'startedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> completeDay(String planId, int day) async {
    await _firestore
        .collection('users')
        .doc(_uid)
        .collection('reading_progress')
        .doc('active')
        .set({
      'planId': planId,
      'completedDays': FieldValue.arrayUnion([day]),
      'lastCompletedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Stream<Map<String, Object?>?> watchActivePlan() => _firestore
      .collection('users')
      .doc(_uid)
      .collection('reading_progress')
      .doc('active')
      .snapshots()
      .map((doc) => doc.exists ? doc.data() : null);

  @override
  Future<List<ReadingPassage>> getDayReadings(String planId, int day) async {
    if (day < 1) throw RangeError.value(day, 'day');
    final snapshot = await _firestore
        .collection('reading_plans')
        .doc(planId)
        .collection('days')
        .doc('$day')
        .get();
    final data = snapshot.data();
    if (data == null) {
      throw StateError('Reading plan "$planId" day $day is not published.');
    }
    final readings = data['readings'];
    if (readings is! List) {
      throw StateError(
        'Reading plan "$planId" day $day has no valid reading schedule.',
      );
    }
    return readings.map((reading) {
      if (reading is! Map<String, dynamic>) {
        throw StateError('A published reading entry is malformed.');
      }
      final bookId = reading['bookId'];
      final bookName = reading['bookName'];
      final startChapter = reading['startChapter'];
      final endChapter = reading['endChapter'];
      if (bookId is! String ||
          bookName is! String ||
          startChapter is! num ||
          endChapter is! num ||
          startChapter < 1 ||
          endChapter < startChapter) {
        throw StateError('A published reading entry is malformed.');
      }
      return ReadingPassage(
        bookId: bookId,
        bookName: bookName,
        startChapter: startChapter.toInt(),
        endChapter: endChapter.toInt(),
        startVerse: (reading['startVerse'] as num?)?.toInt(),
        endVerse: (reading['endVerse'] as num?)?.toInt(),
      );
    }).toList(growable: false);
  }
}
