import 'package:bible_ai/features/bible/domain/bible_book.dart';
import 'package:bible_ai/features/bible/domain/bible_translation.dart';
import 'package:bible_ai/features/bible/domain/bible_verse.dart';
import 'package:bible_ai/features/plans/domain/reading_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BibleBook', () {
    test('uses the canonical book id from a versioned Firestore document', () {
      final book = BibleBook.fromMap('it_ceiv2008_genesis', {
        'bookId': 'genesis',
        'name': 'Genesi',
        'chapterCount': 50,
      });

      expect(book.id, 'genesis');
    });

    test('maps firestore fields into a book', () {
      final book = BibleBook.fromMap('genesis', {
        'name': 'Genesis',
        'testament': 'old',
        'chapterCount': 50,
        'position': 1,
      });

      expect(book.id, 'genesis');
      expect(book.name, 'Genesis');
      expect(book.chapterCount, 50);
      expect(book.position, 1);
    });

    test('uses safe defaults when optional fields are absent', () {
      final book = BibleBook.fromMap('unknown', const {});

      expect(book.name, 'unknown');
      expect(book.testament, 'old');
      expect(book.chapterCount, 1);
    });

    test('coerces an invalid chapter count to one', () {
      final book = BibleBook.fromMap('empty', {'chapterCount': 0});

      expect(book.chapterCount, 1);
    });
  });

  test('maps a Bible translation from Firestore', () {
    final translation = BibleTranslation.fromMap('it_ceiv2008', {
      'name': 'CEI 2008',
      'position': 1,
    });

    expect(translation.id, 'it_ceiv2008');
    expect(translation.name, 'CEI 2008');
    expect(translation.position, 1);
  });

  test('formats verse reference and maps Firestore numeric values', () {
    final verse = BibleVerse.fromMap('gen-1-1', {
      'bookId': 'genesis',
      'bookName': 'Genesis',
      'chapter': 1.0,
      'number': 1,
      'text': 'In the beginning',
      'audioUrl': 'gs://bible-ai/audio/genesis_1.mp3',
    });

    expect(verse.reference, 'Genesis 1:1');
    expect(verse.chapter, 1);
    expect(verse.audioUrl, 'gs://bible-ai/audio/genesis_1.mp3');
  });

  test('normalizes invalid reading-plan duration values', () {
    final plan = ReadingPlan.fromMap('starter', {
      'durationDays': 0,
      'dayCount': 0,
    });

    expect(plan.durationDays, 1);
    expect(plan.dayCount, 1);
  });
}
