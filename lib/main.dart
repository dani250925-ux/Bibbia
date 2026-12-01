import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/firebase_setup_error_screen.dart';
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
  Object? _initializationError;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initializeFirebase();
  }

  Future<void> _initializeFirebase() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      if (mounted) {
        setState(() {
          _initialized = true;
          _initializationError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _initializationError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialized) return const ProviderScope(child: BibleAiApp());
    if (_initializationError case final error?) {
      return FirebaseSetupErrorScreen(
        error: error,
        onRetry: _initializeFirebase,
      );
    }
    return const MaterialApp(
      home: Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}
