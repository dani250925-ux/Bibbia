import 'dart:io';

import 'package:bible_ai/core/database/app_database.dart';
import 'package:bible_ai/core/database/bundled_bible_importer.dart';
import 'package:bible_ai/core/providers.dart';
import 'package:bible_ai/features/bible/data/local_bible_repository.dart';
import 'package:bible_ai/features/plans/data/local_reading_plan_repository.dart';
import 'package:bible_ai/features/plans/domain/reading_passage.dart';
import 'package:bible_ai/features/user/data/local_user_data_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('imports all approved WEB books once and preserves local data on reopen',
      () async {
    final directory = await Directory.systemTemp.createTemp('bible-ai-data-');
    final databasePath = path.join(directory.path, 'offline.sqlite3');
    addTearDown(() => directory.delete(recursive: true));

    var database = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    final importer = BundledBibleImporter(database);
    expect(await importer.importApprovedTranslation(), isTrue);
    expect(await importer.importApprovedTranslation(), isFalse);
    expect(
      (await database.raw.rawQuery('SELECT COUNT(*) AS count FROM bible_books'))
          .single['count'],
      66,
    );
    expect(
      (await database.raw.rawQuery(
        'SELECT SUM(chapter_count) AS count FROM bible_books',
      ))
          .single['count'],
      1189,
    );
    expect(
      (await database.raw
              .rawQuery('SELECT COUNT(*) AS count FROM bible_verses'))
          .single['count'],
      31098,
    );
    expect(
      (await database.raw.rawQuery(
        'SELECT COUNT(*) AS count FROM bible_omitted_verses',
      ))
          .single['count'],
      5,
    );
    expect(
      (await database.raw
              .rawQuery('SELECT COUNT(*) AS count FROM bible_verses_fts'))
          .single['count'],
      31098,
    );
    expect(
      (await database.raw.rawQuery(
        'SELECT COUNT(*) AS count FROM bible_verse_search',
      ))
          .single['count'],
      31098,
    );

    final bible = LocalBibleRepository(database);
    final genesis = await bible.getChapter('engwebp', 'genesis', 1);
    expect(genesis, hasLength(31));
    final planRepository = LocalReadingPlanRepository(database);
    final installedPlans = await planRepository.watchPlans().first;
    expect(installedPlans.map((plan) => plan.id).toSet(), {
      'plan_7_gospels',
      'plan_30_gospels',
      'plan_90_bible',
    });

    final sevenDayReadings = await planRepository.getDayReadings(
      'plan_7_gospels',
      1,
    );
    expect(sevenDayReadings.single.reference, 'John 1:1–18');
    for (var day = 1; day <= 7; day++) {
      final readings =
          await planRepository.getDayReadings('plan_7_gospels', day);
      for (final reading in readings) {
        final chapter = await bible.getChapter(
          'engwebp',
          reading.bookId,
          reading.startChapter,
        );
        expect(reading.endVerse, lessThanOrEqualTo(chapter.last.number));
      }
    }

    var gospelChapterTotal = 0;
    for (var day = 1; day <= 30; day++) {
      final readings =
          await planRepository.getDayReadings('plan_30_gospels', day);
      gospelChapterTotal += readings.fold<int>(
        0,
        (total, reading) =>
            total + reading.endChapter - reading.startChapter + 1,
      );
    }
    expect(gospelChapterTotal, 89);

    var bibleChapterTotal = 0;
    ReadingPassage? firstBiblePassage;
    ReadingPassage? lastBiblePassage;
    for (var day = 1; day <= 90; day++) {
      final readings =
          await planRepository.getDayReadings('plan_90_bible', day);
      firstBiblePassage ??= readings.first;
      lastBiblePassage = readings.last;
      bibleChapterTotal += readings.fold<int>(
        0,
        (total, reading) =>
            total + reading.endChapter - reading.startChapter + 1,
      );
    }
    expect(bibleChapterTotal, 1189);
    expect(firstBiblePassage!.reference, 'Genesis 1–13');
    expect(lastBiblePassage!.reference, 'Revelation 9–22');

    final verse = genesis.first;
    final userData = LocalUserDataRepository(database);
    await userData.toggleSavedVerse(verse);
    await userData.toggleHighlight(verse);
    await userData.saveNote(verse, 'A private offline note.');
    await userData.saveNote(verse, 'An edited private offline note.');
    await userData.saveHighlight(verse, '#AABBCC');
    await expectLater(
      userData.saveNote(verse, 'x' * 10001),
      throwsArgumentError,
    );
    await userData.saveReadingPosition(
      verse.bookId,
      verse.chapter,
      translationId: verse.translationId,
    );
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        firebaseAvailableProvider.overrideWithValue(false),
      ],
    );
    expect(
      await container.read(bibleRepositoryProvider).getChapter(
            'engwebp',
            'genesis',
            1,
          ),
      hasLength(31),
    );
    expect(await container.read(authStateChangesProvider.future), isNull);
    container.dispose();
    await database.close();

    database = await AppDatabase.open(
      databasePath: databasePath,
      factory: databaseFactoryFfi,
    );
    expect(
      await BundledBibleImporter(database).importApprovedTranslation(),
      isFalse,
    );
    final reopenedUserData = LocalUserDataRepository(database);
    final savedVerses = await reopenedUserData.watchSavedVerses().first;
    expect(savedVerses, hasLength(1));
    expect(savedVerses.single['verseId'], verse.id);
    final highlights = await reopenedUserData.watchHighlights().first;
    expect(highlights, hasLength(1));
    expect(highlights.single['color'], '#AABBCC');
    final notes = await reopenedUserData.watchNotes().first;
    expect(notes, hasLength(1));
    expect(notes.single['note'], 'An edited private offline note.');
    expect(
      (await reopenedUserData.getReadingPosition())?['bookId'],
      'genesis',
    );
    expect(
      (await reopenedUserData.watchReadingStats().first)?['readingDays'],
      1,
    );
    expect(
      await LocalBibleRepository(database).search('engwebp', 'beginning'),
      isNotEmpty,
    );
    await expectLater(
      reopenedUserData.saveHighlight(verse, 'gold'),
      throwsArgumentError,
    );
    await reopenedUserData.saveHighlight(verse, '#AABBCC');
    expect(
      (await reopenedUserData.watchHighlights().first).single['color'],
      '#AABBCC',
    );
    await reopenedUserData.deleteHighlight(verse);
    await reopenedUserData.deleteNote(verse);
    await reopenedUserData.deleteSavedVerse(verse);
    expect(await reopenedUserData.watchHighlights().first, isEmpty);
    expect(await reopenedUserData.watchNotes().first, isEmpty);
    expect(await reopenedUserData.watchSavedVerses().first, isEmpty);
    await database.close();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('reading plans persist progress and reject gaps or unknown plans',
      () async {
    final directory = await Directory.systemTemp.createTemp('bible-ai-plan-');
    final database = await AppDatabase.open(
      databasePath: path.join(directory.path, 'plans.sqlite3'),
      factory: databaseFactoryFfi,
    );
    addTearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });
    await database.raw.insert('reading_plans', {
      'id': 'test-plan',
      'title': 'Test plan',
      'description': 'A test plan',
      'duration_days': 7,
      'day_count': 7,
    });
    final repository = LocalReadingPlanRepository(database);

    await expectLater(
      repository.startPlan('missing'),
      throwsA(isA<StateError>()),
    );
    await repository.startPlan('test-plan');
    await expectLater(
      repository.completeDay('test-plan', 2),
      throwsA(isA<StateError>()),
    );
    await repository.completeDay('test-plan', 1);
    await repository.completeDay('test-plan', 1);

    expect(
      (await repository.watchActivePlan().first)?['completedDays'],
      [1],
    );
  });
}
