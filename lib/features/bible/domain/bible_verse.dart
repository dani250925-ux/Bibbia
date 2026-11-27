class BibleVerse {
  const BibleVerse({
    required this.id,
    required this.bookId,
    required this.bookName,
    required this.chapter,
    required this.number,
    required this.text,
    this.translationId = '',
    this.audioUrl,
  });

  final String id;
  final String bookId;
  final String bookName;
  final int chapter;
  final int number;
  final String text;
  final String translationId;
  final String? audioUrl;

  String get reference => '$bookName $chapter:$number';

  factory BibleVerse.fromMap(String id, Map<String, Object?> data) {
    return BibleVerse(
      id: id,
      bookId: data['bookId'] as String? ?? '',
      bookName: data['bookName'] as String? ?? data['bookId'] as String? ?? '',
      chapter: (data['chapter'] as num?)?.toInt() ?? 1,
      number: (data['number'] as num?)?.toInt() ?? 1,
      text: data['text'] as String? ?? '',
      translationId: data['translationId'] as String? ?? '',
      audioUrl: data['audioUrl'] as String?,
    );
  }
}
