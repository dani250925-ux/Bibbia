import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/assistant_conversation.dart';
import '../domain/assistant_reply.dart';
import '../domain/assistant_repository.dart';

class FirestoreAssistantRepository implements AssistantRepository {
  FirestoreAssistantRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  @override
  Stream<List<AssistantConversation>> watchHistory() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value(const <AssistantConversation>[]);
    }
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('assistant_requests')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AssistantConversation.fromMap(doc.id, doc.data()))
            .toList(growable: false));
  }

  @override
  Future<AssistantReply> ask(String question, String languageCode) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Sign in before using the Bible assistant.');
    }
    final request = await _firestore
        .collection('users')
        .doc(uid)
        .collection('assistant_requests')
        .add({
      'question': question.trim(),
      'languageCode': languageCode,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    final result = await request
        .snapshots()
        .firstWhere((snapshot) {
          final status = snapshot.data()?['status'];
          return status == 'completed' || status == 'failed';
        })
        .timeout(const Duration(seconds: 90));
    final data = result.data()!;
    if (data['status'] == 'failed') {
      throw StateError(data['error'] as String? ?? 'The assistant request failed.');
    }
    final rawCitations = data['citations'];
    final citations = rawCitations is List
        ? rawCitations.whereType<String>().toList(growable: false)
        : const <String>[];
    final answer = data['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw StateError('The assistant returned an empty answer.');
    }
    return AssistantReply(text: answer, citations: citations);
  }
}
