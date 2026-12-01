import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  NotificationService(this._messaging, this._firestore, this._auth);

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<void> requestPermissionAndRegister() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _messaging.requestPermission();
    final token = await _messaging.getToken();
    if (token == null) return;
    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('fcm_tokens')
        .doc(token)
        .set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
