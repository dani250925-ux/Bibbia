class BibleBook {
  const BibleBook({
    required this.id,
    required this.name,
    required this.testament,
    required this.chapterCount,
    required this.position,
  });

  final String id;
  final String name;
  final String testament;
  final int chapterCount;
  final int position;

  factory BibleBook.fromMap(String id, Map<String, Object?> data) {
    final chapterCount = (data['chapterCount'] as num?)?.toInt() ?? 1;
    return BibleBook(
      id: data['bookId'] as String? ?? id,
      name: data['name'] as String? ?? id,
      testament: data['testament'] as String? ?? 'old',
      chapterCount: chapterCount < 1 ? 1 : chapterCount,
      position: (data['position'] as num?)?.toInt() ?? 0,
    );
  }
}
