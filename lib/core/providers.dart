import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import '../features/bible/data/local_bible_repository.dart';
import '../features/assistant/data/firestore_assistant_repository.dart';
import '../features/assistant/domain/assistant_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/bible/domain/bible_repository.dart';
import '../features/plans/data/local_reading_plan_repository.dart';
import '../features/plans/domain/reading_plan_repository.dart';
import '../features/user/data/local_user_data_repository.dart';
import '../features/user/domain/user_data_repository.dart';
import 'database/app_database.dart';
import 'locale_controller.dart';
import 'services/notification_service.dart';

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('The local database was not provided at startup.'),
);
final firebaseAvailableProvider =
    Provider<bool>((ref) => Firebase.apps.isNotEmpty);
final firebaseInitializationErrorProvider = Provider<Object?>((ref) => null);

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) {
    throw StateError(
      'Firebase is not configured. Local Bible features remain available.',
    );
  }
  return FirebaseAuth.instance;
});
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) {
    throw StateError(
      'Firebase is not configured. Local Bible features remain available.',
    );
  }
  return FirebaseFirestore.instance;
});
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
  (ref) => LocalBibleRepository(ref.watch(appDatabaseProvider)),
);
final userDataRepositoryProvider = Provider<UserDataRepository>(
  (ref) => LocalUserDataRepository(ref.watch(appDatabaseProvider)),
);
final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => FirestoreAssistantRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);
final readingPlanRepositoryProvider = Provider<ReadingPlanRepository>(
  (ref) => LocalReadingPlanRepository(ref.watch(appDatabaseProvider)),
);
final authStateChangesProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) return Stream.value(null);
  return ref.watch(authRepositoryProvider).authStateChanges();
});
final localeProvider = StateNotifierProvider<LocaleController, Locale?>(
  (ref) => LocaleController(ref.watch(appDatabaseProvider)),
);
