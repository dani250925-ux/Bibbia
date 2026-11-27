import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/reading_plan.dart';
import '../domain/reading_plan_repository.dart';

class FirebaseReadingPlanRepository implements ReadingPlanRepository {
  FirebaseReadingPlanRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in before starting a reading plan.');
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
}
