class ReadingPassage {
  const ReadingPassage({
    required this.bookId,
    required this.bookName,
    required this.startChapter,
    required this.endChapter,
    this.startVerse,
    this.endVerse,
  });

  final String bookId;
  final String bookName;
  final int startChapter;
  final int endChapter;
  final int? startVerse;
  final int? endVerse;

  String get reference {
    if (startChapter == endChapter) {
      final verses = startVerse == null
          ? ''
          : ':$startVerse${endVerse == null || endVerse == startVerse ? '' : '–$endVerse'}';
      return '$bookName $startChapter$verses';
    }
    return '$bookName $startChapter–$endChapter';
  }
}
