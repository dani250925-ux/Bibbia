import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import '../features/bible/data/local_bible_repository.dart';
import '../features/bible/data/local_reader_preferences_repository.dart';
import '../features/assistant/data/firestore_assistant_repository.dart';
import '../features/assistant/domain/assistant_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/auth/data/local_identity_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/bible/domain/bible_repository.dart';
import '../features/bible/domain/reader_preferences_repository.dart';
import '../features/plans/data/local_reading_plan_repository.dart';
import '../features/plans/domain/reading_plan_repository.dart';
import '../features/profile/data/local_account_data_repository.dart';
import '../features/prayers/data/local_prayer_repository.dart';
import '../features/user/data/local_user_data_repository.dart';
import '../features/user/domain/user_data_repository.dart';
import 'database/app_database.dart';
import 'locale_controller.dart';
import 'theme/theme_mode_controller.dart';
import 'services/notification_service.dart';
import 'sync/connectivity_sync_scheduler.dart';
import 'sync/firebase_firestore_sync_transport.dart';
import 'sync/local_sync_coordinator.dart';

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
final firebaseStorageProvider = Provider<FirebaseStorage>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) {
    throw StateError(
      'Firebase is not configured. Local Bible features remain available.',
    );
  }
  return FirebaseStorage.instance;
});
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(
    FirebaseMessaging.instance,
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(
    ref.watch(firebaseAuthProvider),
    ref.watch(localIdentityRepositoryProvider),
  ),
);
final localIdentityRepositoryProvider = Provider<LocalIdentityRepository>(
  (ref) => LocalIdentityRepository(ref.watch(appDatabaseProvider)),
);
final syncCoordinatorProvider = Provider<LocalSyncCoordinator>((ref) {
  final firebaseAvailable = ref.watch(firebaseAvailableProvider);
  final transport = firebaseAvailable
      ? FirebaseFirestoreSyncTransport(
          ref.watch(firestoreProvider),
          ref.watch(firebaseAuthProvider),
          ref.watch(firebaseStorageProvider),
        )
      : const _OfflineSyncTransport();
  return LocalSyncCoordinator(
    database: ref.watch(appDatabaseProvider),
    identity: ref.watch(localIdentityRepositoryProvider),
    transport: transport,
  );
});
final syncStatusProvider = StreamProvider<SyncStatus>(
  (ref) => ref.watch(syncCoordinatorProvider).watchStatus(),
);
final connectivitySyncSchedulerProvider =
    Provider<ConnectivitySyncScheduler?>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) return null;
  final sync = ref.watch(syncCoordinatorProvider);
  final scheduler = ConnectivitySyncScheduler(
    events: Connectivity().onConnectivityChanged,
    syncOnce: () async {
      await sync.runOnce();
    },
    nextRetryDelay: sync.nextRetryDelay,
    onError: _reportSyncError,
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
});
final bibleRepositoryProvider = Provider<BibleRepository>(
  (ref) => LocalBibleRepository(ref.watch(appDatabaseProvider)),
);
final readerPreferencesRepositoryProvider =
    Provider<ReaderPreferencesRepository>(
  (ref) => LocalReaderPreferencesRepository(ref.watch(appDatabaseProvider)),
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
final localAccountDataRepositoryProvider = Provider<LocalAccountDataRepository>(
  (ref) => LocalAccountDataRepository(ref.watch(appDatabaseProvider)),
);
final pendingCloudDeletionCountProvider = FutureProvider<int>(
  (ref) =>
      ref.watch(localAccountDataRepositoryProvider).pendingCloudDeletionCount(),
);
final localPrayerRepositoryProvider = Provider<LocalPrayerRepository>(
  (ref) => LocalPrayerRepository(ref.watch(appDatabaseProvider)),
);
final authStateChangesProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) return Stream.value(null);
  final syncScheduler = ref.watch(connectivitySyncSchedulerProvider);
  return ref.watch(authRepositoryProvider).authStateChanges().map((user) {
    if (user != null && syncScheduler != null) {
      unawaited(syncScheduler.runNow());
    }
    return user;
  });
});
final localeProvider = StateNotifierProvider<LocaleController, Locale?>(
  (ref) => LocaleController(ref.watch(appDatabaseProvider)),
);
final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>(
  (ref) => ThemeModeController(ref.watch(appDatabaseProvider)),
);

void _reportSyncError(Object error, StackTrace stackTrace) {
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stackTrace,
      library: 'Bible AI cloud sync',
    ),
  );
}

class _OfflineSyncTransport implements SyncTransport {
  const _OfflineSyncTransport();

  @override
  Future<void> apply(SyncOperation operation, {required String remoteUid}) =>
      Future.error(
        StateError('Cloud sync is disabled; local data remains available.'),
      );

  @override
  Future<List<Map<String, Object?>>> fetchRecords({
    required String remoteUid,
  }) async =>
      const [];
}
