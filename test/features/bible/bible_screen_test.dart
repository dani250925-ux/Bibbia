import 'package:bible_ai/core/providers.dart';
import 'package:bible_ai/features/bible/domain/bible_book.dart';
import 'package:bible_ai/features/bible/domain/bible_repository.dart';
import 'package:bible_ai/features/bible/domain/bible_translation.dart';
import 'package:bible_ai/features/bible/domain/bible_verse.dart';
import 'package:bible_ai/features/bible/domain/reader_preferences.dart';
import 'package:bible_ai/features/bible/domain/reader_preferences_repository.dart';
import 'package:bible_ai/features/bible/presentation/bible_screen.dart';
import 'package:bible_ai/features/user/domain/user_data_repository.dart';
import 'package:bible_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets(
    'restores a direct passage, compares versions and saves a selected range',
    (tester) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final bibleRepository = _FakeBibleRepository();
      final userDataRepository = _FakeUserDataRepository();
      final preferencesRepository = _FakeReaderPreferencesRepository();
      const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
      String? sharedText;
      String? sharedSubject;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        shareChannel,
        (call) async {
          expect(call.method, 'share');
          final arguments = call.arguments as Map<Object?, Object?>;
          sharedText = arguments['text'] as String?;
          sharedSubject = arguments['subject'] as String?;
          return 'shared';
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(shareChannel, null),
      );
      final router = GoRouter(
        initialLocation:
            '/bible?translation=web&book=genesis&chapter=1&verse=2',
        routes: [
          GoRoute(
            path: '/bible',
            builder: (context, state) => const BibleScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bibleRepositoryProvider.overrideWithValue(bibleRepository),
            userDataRepositoryProvider.overrideWithValue(userDataRepository),
            readerPreferencesRepositoryProvider
                .overrideWithValue(preferencesRepository),
            firebaseAvailableProvider.overrideWithValue(false),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(
          find.text('In the beginning God created the heaven and the earth.'),
          findsOneWidget);

      await tester.tap(find.byTooltip('Compare translations'));
      await tester.pumpAndSettle();
      expect(find.text('Alternate beginning text.'), findsOneWidget);

      final firstVerse = find.text(
        'In the beginning God created the heaven and the earth.',
      );
      final secondVerse =
          find.text('And the earth was without form, and void;');
      await tester.ensureVisible(firstVerse);
      await tester.longPress(firstVerse);
      await tester.ensureVisible(secondVerse);
      await tester.tap(secondVerse);
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.byTooltip('Highlight color'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('#E7C768'));
      await tester.pumpAndSettle();

      expect(userDataRepository.highlights, hasLength(2));
      expect(userDataRepository.highlights.map((entry) => entry.$1.number),
          [1, 2]);
      expect(
        userDataRepository.highlights.map((entry) => entry.$2).toSet(),
        {'#E7C768'},
      );

      await tester.tap(find.byTooltip('Share'));
      await tester.pumpAndSettle();
      expect(sharedSubject, 'Genesis 1:1');
      expect(
        sharedText,
        'Genesis 1:1-2\n'
        '1. In the beginning God created the heaven and the earth. '
        '2. And the earth was without form, and void;',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}

class _FakeBibleRepository implements BibleRepository {
  static const _book = BibleBook(
    id: 'genesis',
    name: 'Genesis',
    testament: 'old',
    chapterCount: 2,
    position: 0,
  );
  static const _translations = [
    BibleTranslation(id: 'web', name: 'World English Bible', position: 0),
    BibleTranslation(id: 'alt', name: 'Alternate', position: 1),
  ];
  static const _webVerses = [
    BibleVerse(
      id: 'web-genesis-1-1',
      bookId: 'genesis',
      bookName: 'Genesis',
      chapter: 1,
      number: 1,
      text: 'In the beginning God created the heaven and the earth.',
      translationId: 'web',
    ),
    BibleVerse(
      id: 'web-genesis-1-2',
      bookId: 'genesis',
      bookName: 'Genesis',
      chapter: 1,
      number: 2,
      text: 'And the earth was without form, and void;',
      translationId: 'web',
    ),
  ];
  static const _alternateVerses = [
    BibleVerse(
      id: 'alt-genesis-1-1',
      bookId: 'genesis',
      bookName: 'Genesis',
      chapter: 1,
      number: 1,
      text: 'Alternate beginning text.',
      translationId: 'alt',
    ),
    BibleVerse(
      id: 'alt-genesis-1-2',
      bookId: 'genesis',
      bookName: 'Genesis',
      chapter: 1,
      number: 2,
      text: 'Alternate earth text.',
      translationId: 'alt',
    ),
  ];

  @override
  Stream<List<BibleTranslation>> watchTranslations() =>
      Stream.value(_translations);

  @override
  Stream<List<BibleBook>> watchBooks(String translationId) =>
      Stream.value(const [_book]);

  @override
  Future<List<BibleVerse>> getChapter(
    String translationId,
    String bookId,
    int chapter,
  ) async =>
      translationId == 'alt' ? _alternateVerses : _webVerses;

  @override
  Future<BibleVerse?> getVerseOfTheDay() async => _webVerses.first;

  @override
  Future<List<BibleVerse>> search(
    String translationId,
    String query, {
    String? bookId,
    bool exactPhrase = false,
  }) async =>
      _webVerses;
}

class _FakeUserDataRepository implements UserDataRepository {
  final highlights = <(BibleVerse, String)>[];

  @override
  Future<void> toggleSavedVerse(BibleVerse verse) async {}

  @override
  Stream<List<Map<String, Object?>>> watchSavedVerses() =>
      Stream.value(const []);

  @override
  Stream<List<Map<String, Object?>>> watchHighlights() =>
      Stream.value(const []);

  @override
  Stream<List<Map<String, Object?>>> watchNotes() => Stream.value(const []);

  @override
  Future<void> saveNote(BibleVerse verse, String note) async {}

  @override
  Future<void> toggleHighlight(BibleVerse verse) async {}

  @override
  Future<void> saveHighlight(BibleVerse verse, String color) async {
    highlights.add((verse, color));
  }

  @override
  Future<void> deleteSavedVerse(BibleVerse verse) async {}

  @override
  Future<void> deleteHighlight(BibleVerse verse) async {}

  @override
  Future<void> deleteNote(BibleVerse verse) async {}

  @override
  Future<void> saveReadingPosition(
    String bookId,
    int chapter, {
    String? translationId,
  }) async {}

  @override
  Future<Map<String, Object?>?> getReadingPosition() async => null;

  @override
  Stream<Map<String, Object?>?> watchReadingStats() => Stream.value(null);
}

class _FakeReaderPreferencesRepository implements ReaderPreferencesRepository {
  ReaderPreferences preferences = ReaderPreferences.defaults;

  @override
  Future<ReaderPreferences> load() async => preferences;

  @override
  Future<void> save(ReaderPreferences value) async {
    preferences = value;
  }
}
