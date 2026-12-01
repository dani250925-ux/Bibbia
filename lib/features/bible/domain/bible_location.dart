import 'bible_book.dart';

class BibleLocation {
  const BibleLocation({required this.bookId, required this.chapter});

  final String bookId;
  final int chapter;

  @override
  bool operator ==(Object other) =>
      other is BibleLocation &&
      other.bookId == bookId &&
      other.chapter == chapter;

  @override
  int get hashCode => Object.hash(bookId, chapter);
}

BibleLocation adjacentChapter(
  List<BibleBook> books,
  String currentBookId,
  int currentChapter,
  int direction,
) {
  if (direction != -1 && direction != 1) {
    throw ArgumentError.value(direction, 'direction', 'Must be -1 or 1.');
  }
  final index = books.indexWhere((book) => book.id == currentBookId);
  if (index < 0) {
    throw ArgumentError.value(currentBookId, 'currentBookId');
  }
  final current = books[index];
  if (currentChapter < 1 || currentChapter > current.chapterCount) {
    throw RangeError.range(
      currentChapter,
      1,
      current.chapterCount,
      'currentChapter',
    );
  }

  if (direction < 0) {
    if (currentChapter > 1) {
      return BibleLocation(
        bookId: current.id,
        chapter: currentChapter - 1,
      );
    }
    if (index > 0) {
      final previous = books[index - 1];
      return BibleLocation(
        bookId: previous.id,
        chapter: previous.chapterCount,
      );
    }
  } else {
    if (currentChapter < current.chapterCount) {
      return BibleLocation(
        bookId: current.id,
        chapter: currentChapter + 1,
      );
    }
    if (index < books.length - 1) {
      return BibleLocation(bookId: books[index + 1].id, chapter: 1);
    }
  }
  return BibleLocation(bookId: current.id, chapter: currentChapter);
}
