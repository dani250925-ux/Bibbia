import 'package:bible_ai/features/bible/domain/bible_verse.dart';
import 'package:bible_ai/features/bible/domain/verse_selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const verses = [
    BibleVerse(
      id: 'john-3-16',
      bookId: 'john',
      bookName: 'John',
      chapter: 3,
      number: 16,
      text: 'For God so loved the world.',
      translationId: 'engwebp',
    ),
    BibleVerse(
      id: 'john-3-17',
      bookId: 'john',
      bookName: 'John',
      chapter: 3,
      number: 17,
      text: 'For God did not send his Son.',
      translationId: 'engwebp',
    ),
    BibleVerse(
      id: 'john-3-18',
      bookId: 'john',
      bookName: 'John',
      chapter: 3,
      number: 18,
      text: 'He who believes is not judged.',
      translationId: 'engwebp',
    ),
  ];

  test('selection always contains the contiguous anchor-to-target range', () {
    expect(
      contiguousVerseRange(verses, 'john-3-18', 'john-3-16'),
      verses,
    );
    expect(
      contiguousVerseRange(verses, 'john-3-16', 'john-3-17'),
      verses.sublist(0, 2),
    );
    expect(
      contiguousVerseRange(verses, 'missing', 'john-3-17'),
      isEmpty,
    );
  });

  test('formats selected verses with a copyable reference', () {
    expect(
      formatVerseSelection(verses.sublist(0, 2)),
      'John 3:16-17\n'
      '16. For God so loved the world. 17. For God did not send his Son.',
    );
  });

  test('aligns compared translations by verse number without shifting gaps',
      () {
    final otherTranslation = [
      verses[0].copyWithForTest(
        id: 'other-16',
        translationId: 'other',
        text: 'Alternate text for sixteen.',
      ),
      verses[2].copyWithForTest(
        id: 'other-18',
        translationId: 'other',
        text: 'Alternate text for eighteen.',
      ),
    ];

    final aligned = alignVersesByNumber(otherTranslation);
    expect(aligned[16]?.text, 'Alternate text for sixteen.');
    expect(aligned[17], isNull);
    expect(aligned[18]?.text, 'Alternate text for eighteen.');
    expect(
      contiguousVerseRange(verses, 'john-3-16', 'john-3-18'),
      hasLength(3),
    );
    expect(
      contiguousVerseRange(verses, 'john-3-16', 'other-16'),
      isEmpty,
    );
  });
}

extension on BibleVerse {
  BibleVerse copyWithForTest({
    required String id,
    required String translationId,
    required String text,
  }) =>
      BibleVerse(
        id: id,
        bookId: bookId,
        bookName: bookName,
        chapter: chapter,
        number: number,
        text: text,
        translationId: translationId,
      );
}
