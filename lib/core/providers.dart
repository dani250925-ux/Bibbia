import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import '../features/assistant/data/firestore_assistant_repository.dart';
import '../features/assistant/domain/assistant_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/bible/data/firebase_bible_repository.dart';
import '../features/bible/domain/bible_repository.dart';
import '../features/plans/data/firebase_reading_plan_repository.dart';
import '../features/plans/domain/reading_plan_repository.dart';
import '../features/user/data/firebase_user_data_repository.dart';
import '../features/user/domain/user_data_repository.dart';
import 'locale_controller.dart';
import 'services/notification_service.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider =
    Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(
    FirebaseMessaging.instance,
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(ref.watch(firebaseAuthProvider)),
);
final bibleRepositoryProvider = Provider<BibleRepository>(
  (ref) => FirebaseBibleRepository(ref.watch(firestoreProvider)),
);
final userDataRepositoryProvider = Provider<UserDataRepository>(
  (ref) => FirebaseUserDataRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);
final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => FirestoreAssistantRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);
final readingPlanRepositoryProvider = Provider<ReadingPlanRepository>(
  (ref) => FirebaseReadingPlanRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);
final authStateChangesProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);
final localeProvider =
    StateNotifierProvider<LocaleController, Locale?>((ref) => LocaleController());
