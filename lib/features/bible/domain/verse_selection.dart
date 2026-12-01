import 'bible_verse.dart';

List<BibleVerse> contiguousVerseRange(
  List<BibleVerse> verses,
  String anchorId,
  String targetId,
) {
  final anchorIndex = verses.indexWhere((verse) => verse.id == anchorId);
  final targetIndex = verses.indexWhere((verse) => verse.id == targetId);
  if (anchorIndex < 0 || targetIndex < 0) return const [];
  final anchor = verses[anchorIndex];
  final target = verses[targetIndex];
  if (anchor.translationId != target.translationId ||
      anchor.bookId != target.bookId ||
      anchor.chapter != target.chapter) {
    return const [];
  }
  final start = anchorIndex < targetIndex ? anchorIndex : targetIndex;
  final end = anchorIndex > targetIndex ? anchorIndex : targetIndex;
  return List.unmodifiable(verses.sublist(start, end + 1));
}

String formatVerseSelection(List<BibleVerse> verses) {
  if (verses.isEmpty) return '';
  final first = verses.first;
  final last = verses.last;
  final range = first.number == last.number
      ? '${first.number}'
      : '${first.number}-${last.number}';
  final reference = '${first.bookName} ${first.chapter}:$range';
  final text =
      verses.map((verse) => '${verse.number}. ${verse.text}').join(' ');
  return '$reference\n$text';
}

Map<int, BibleVerse> alignVersesByNumber(List<BibleVerse> verses) =>
    Map.unmodifiable({for (final verse in verses) verse.number: verse});
