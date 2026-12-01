import 'package:bible_ai/features/bible/domain/bible_book.dart';
import 'package:bible_ai/features/bible/domain/bible_location.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const books = [
    BibleBook(
      id: 'genesis',
      name: 'Genesis',
      testament: 'OT',
      chapterCount: 50,
      position: 0,
    ),
    BibleBook(
      id: 'exodus',
      name: 'Exodus',
      testament: 'OT',
      chapterCount: 40,
      position: 1,
    ),
  ];

  test('chapter navigation crosses books and stops at canon boundaries', () {
    expect(
      adjacentChapter(books, 'genesis', 1, -1),
      const BibleLocation(bookId: 'genesis', chapter: 1),
    );
    expect(
      adjacentChapter(books, 'genesis', 50, 1),
      const BibleLocation(bookId: 'exodus', chapter: 1),
    );
    expect(
      adjacentChapter(books, 'exodus', 1, -1),
      const BibleLocation(bookId: 'genesis', chapter: 50),
    );
    expect(
      adjacentChapter(books, 'exodus', 40, 1),
      const BibleLocation(bookId: 'exodus', chapter: 40),
    );
  });

  test('rejects invalid current chapters and directions', () {
    expect(
      () => adjacentChapter(books, 'genesis', 51, 1),
      throwsRangeError,
    );
    expect(
      () => adjacentChapter(books, 'genesis', 1, 0),
      throwsArgumentError,
    );
  });
}
