import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/database/bundled_bible_importer.dart';
import 'core/local_database_error_screen.dart';
import 'core/providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BibleAiBootstrap());
}

class BibleAiBootstrap extends StatefulWidget {
  const BibleAiBootstrap({super.key});

  @override
  State<BibleAiBootstrap> createState() => _BibleAiBootstrapState();
}

class _BibleAiBootstrapState extends State<BibleAiBootstrap> {
  AppDatabase? _database;
  Object? _databaseError;
  Object? _firebaseError;
  bool _isInitializing = true;
  bool _firebaseAvailable = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() {
      _isInitializing = true;
      _databaseError = null;
    });
    AppDatabase? database;
    try {
      database = await AppDatabase.open();
      await BundledBibleImporter(database).importApprovedTranslation();
    } catch (error, stackTrace) {
      if (database != null) {
        try {
          await database.close();
        } catch (closeError, closeStackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: closeError,
              stack: closeStackTrace,
              library: 'Bible AI local database cleanup',
            ),
          );
        }
      }
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Bible AI local database startup',
        ),
      );
      if (mounted) {
        setState(() {
          _databaseError = error;
          _isInitializing = false;
        });
      }
      return;
    }

    Object? firebaseError;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    } catch (error, stackTrace) {
      firebaseError = error;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Bible AI optional Firebase setup',
        ),
      );
    }
    if (!mounted) {
      await database.close();
      return;
    }
    setState(() {
      _database = database;
      _firebaseError = firebaseError;
      _firebaseAvailable = Firebase.apps.isNotEmpty;
      _isInitializing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final databaseError = _databaseError;
    if (databaseError != null) {
      return LocalDatabaseErrorScreen(
        error: databaseError,
        onRetry: _initialize,
      );
    }
    final database = _database;
    if (!_isInitializing && database != null) {
      return ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          firebaseAvailableProvider.overrideWithValue(_firebaseAvailable),
          firebaseInitializationErrorProvider.overrideWithValue(_firebaseError),
        ],
        child: const BibleAiApp(),
      );
    }
    return const MaterialApp(
      home: Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}
