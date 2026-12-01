import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'local_sync_coordinator.dart';

class FirebaseFirestoreSyncTransport implements SyncTransport {
  FirebaseFirestoreSyncTransport(
    this._firestore,
    this._auth,
    this._storage,
  );

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  @override
  Future<void> apply(
    SyncOperation operation, {
    required String remoteUid,
  }) async {
    if (_auth.currentUser?.uid != remoteUid) {
      throw StateError(
          'The active Firebase user does not own this sync queue.');
    }
    if (operation.entityType == 'account_deletion') {
      await _deleteRemoteAccount(remoteUid);
      return;
    }
    final recordId = base64Url.encode(
      utf8.encode('${operation.entityType}|${operation.entityId}'),
    );
    final reference = _firestore
        .collection('users')
        .doc(remoteUid)
        .collection('private_records')
        .doc(recordId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      final current = snapshot.data();
      if (current?['lastOperationId'] == operation.operationId) return;
      final currentUpdatedAt = current?['updatedAt'];
      if (currentUpdatedAt is String &&
          currentUpdatedAt.compareTo(operation.createdAt) >= 0) {
        throw SyncConflictException(
          Map<String, Object?>.from(current!),
        );
      }
      transaction.set(reference, {
        'ownerId': remoteUid,
        'entityType': operation.entityType,
        'entityId': operation.entityId,
        'lastOperationId': operation.operationId,
        'updatedAt': operation.createdAt,
        'deleted': operation.operationType == 'delete',
        'payload': operation.payload,
      });
    });
  }

  @override
  Future<List<Map<String, Object?>>> fetchRecords({
    required String remoteUid,
  }) async {
    if (_auth.currentUser?.uid != remoteUid) {
      throw StateError(
          'The active Firebase user does not own this sync queue.');
    }
    final collection = _firestore
        .collection('users')
        .doc(remoteUid)
        .collection('private_records');
    final records = <Map<String, Object?>>[];
    DocumentSnapshot<Map<String, dynamic>>? lastDocument;
    while (true) {
      Query<Map<String, dynamic>> query =
          collection.orderBy(FieldPath.documentId).limit(400);
      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }
      final page = await query.get();
      if (page.docs.isEmpty) return records;
      records.addAll(
        page.docs.map(
          (document) => Map<String, Object?>.from(document.data()),
        ),
      );
      lastDocument = page.docs.last;
    }
  }

  Future<void> _deleteRemoteAccount(String remoteUid) async {
    final userReference = _firestore.collection('users').doc(remoteUid);
    await _deleteCollection(userReference.collection('private_records'));

    // Remove legacy user collections created by earlier app versions. Rules
    // scope every query and delete to the authenticated UID.
    for (final collection in const [
      'saved_verses',
      'highlights',
      'notes',
      'reading_progress',
      'assistant_requests',
      'fcm_tokens',
    ]) {
      await _deleteCollection(userReference.collection(collection));
    }
    await _deleteUserStorage(remoteUid);
    await userReference.delete();
    // Auth deletion is the final server-confirmed step. Firebase may require
    // recent reauthentication; in that case the local tombstone remains queued.
    final currentUser = _auth.currentUser;
    if (currentUser == null || currentUser.uid != remoteUid) {
      throw StateError('Sign in again to confirm cloud account deletion.');
    }
    await currentUser.delete();
  }

  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    DocumentSnapshot<Map<String, dynamic>>? lastDocument;
    while (true) {
      Query<Map<String, dynamic>> query =
          collection.orderBy(FieldPath.documentId).limit(400);
      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }
      final page = await query.get();
      if (page.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final document in page.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
      lastDocument = page.docs.last;
    }
  }

  Future<void> _deleteUserStorage(String uid) async {
    final root = _storage.ref().child('users').child(uid);
    Future<void> deleteContents(Reference directory) async {
      String? pageToken;
      do {
        final page = await directory.list(
          ListOptions(maxResults: 500, pageToken: pageToken),
        );
        for (final item in page.items) {
          await item.delete();
        }
        for (final childDirectory in page.prefixes) {
          await deleteContents(childDirectory);
        }
        pageToken = page.nextPageToken;
      } while (pageToken != null);
    }

    await deleteContents(root);
  }
}
