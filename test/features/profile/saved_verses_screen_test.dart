import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/core/providers.dart';
import 'package:bible_ai/features/profile/presentation/saved_verses_screen.dart';
import 'package:bible_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  testWidgets('saved-content tabs subscribe to independent database streams',
      (tester) async {
    late Directory directory;
    late AppDatabase database;
    await tester.runAsync(() async {
      directory =
          await Directory.systemTemp.createTemp('bible-ai-saved-screen-');
      database = await AppDatabase.open(
        databasePath: path.join(directory.path, 'saved-screen.sqlite3'),
        factory: databaseFactoryFfi,
      );
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await database.close();
        await directory.delete(recursive: true);
      });
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          firebaseAvailableProvider.overrideWithValue(false),
        ],
        child: const MaterialApp(
          locale: Locale('it'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: SavedVersesScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Versetti salvati'), findsNWidgets(2));
    expect(find.text('Evidenziazioni'), findsOneWidget);
    expect(find.text('Note'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  });
}
