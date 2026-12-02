import 'bible_repository.dart';
import 'bible_verse.dart';

class BibleReference {
  const BibleReference({
    required this.bookId,
    required this.chapter,
    required this.startOffset,
    required this.endOffset,
    this.startVerse,
    this.endVerse,
  });

  final String bookId;
  final int chapter;
  final int? startVerse;
  final int? endVerse;
  final int startOffset;
  final int endOffset;

  String textIn(String source) => source.substring(startOffset, endOffset);
}

class BibleReferenceParser {
  const BibleReferenceParser._();

  static const Map<String, List<String>> _aliases = {
    'genesis': ['Genesis', 'Gen', 'Genesi', 'Gn'],
    'exodus': ['Exodus', 'Exod', 'Ex', 'Esodo'],
    'leviticus': ['Leviticus', 'Lev', 'Lv', 'Levitico'],
    'numbers': ['Numbers', 'Num', 'Nm', 'Numeri'],
    'deuteronomy': ['Deuteronomy', 'Deut', 'Dt', 'Deuteronomio'],
    'joshua': ['Joshua', 'Josh', 'Gs', 'Giosue', 'Giosuè'],
    'judges': ['Judges', 'Judg', 'Jdg', 'Giudici'],
    'ruth': ['Ruth', 'Rut'],
    '1_samuel': ['1 Samuel', '1 Sam', 'I Samuel', '1 Samuele'],
    '2_samuel': ['2 Samuel', '2 Sam', 'II Samuel', '2 Samuele'],
    '1_kings': ['1 Kings', '1 Kgs', 'I Kings', '1 Re'],
    '2_kings': ['2 Kings', '2 Kgs', 'II Kings', '2 Re'],
    '1_chronicles': ['1 Chronicles', '1 Chron', 'I Chronicles', '1 Cronache'],
    '2_chronicles': ['2 Chronicles', '2 Chron', 'II Chronicles', '2 Cronache'],
    'ezra': ['Ezra', 'Esdra'],
    'nehemiah': ['Nehemiah', 'Neh', 'Neemia'],
    'esther': ['Esther', 'Est', 'Ester'],
    'job': ['Job', 'Giobbe'],
    'psalms': ['Psalms', 'Psalm', 'Ps', 'Salmi', 'Salmo'],
    'proverbs': ['Proverbs', 'Prov', 'Pr', 'Proverbi'],
    'ecclesiastes': [
      'Ecclesiastes',
      'Eccl',
      'Qoheleth',
      'Ecclesiaste',
      'Qoèlet'
    ],
    'song_of_solomon': [
      'Song of Solomon',
      'Song of Songs',
      'Cantico dei Cantici',
      'Cantico'
    ],
    'isaiah': ['Isaiah', 'Isa', 'Is', 'Isaia'],
    'jeremiah': ['Jeremiah', 'Jer', 'Ger', 'Geremia'],
    'lamentations': ['Lamentations', 'Lam', 'Lamentazioni'],
    'ezekiel': ['Ezekiel', 'Ezek', 'Ezechiele'],
    'daniel': ['Daniel', 'Dan', 'Dn', 'Daniele'],
    'hosea': ['Hosea', 'Hos', 'Osea'],
    'joel': ['Joel', 'Gioele'],
    'amos': ['Amos'],
    'obadiah': ['Obadiah', 'Obad', 'Abdia'],
    'jonah': ['Jonah', 'Jon', 'Giona'],
    'micah': ['Micah', 'Mic', 'Michea'],
    'nahum': ['Nahum', 'Nah', 'Naum'],
    'habakkuk': ['Habakkuk', 'Hab', 'Abacuc'],
    'zephaniah': ['Zephaniah', 'Zeph', 'Sofonia'],
    'haggai': ['Haggai', 'Hag', 'Aggeo'],
    'zechariah': ['Zechariah', 'Zech', 'Zaccaria'],
    'malachi': ['Malachi', 'Mal', 'Malachia'],
    'matthew': ['Matthew', 'Matt', 'Mt', 'Matteo'],
    'mark': ['Mark', 'Mk', 'Marco'],
    'luke': ['Luke', 'Lk', 'Luca'],
    'john': ['John', 'Jn', 'Gv', 'Giovanni'],
    'acts': ['Acts', 'Act', 'At', 'Atti'],
    'romans': ['Romans', 'Rom', 'Rm', 'Romani'],
    '1_corinthians': ['1 Corinthians', '1 Cor', 'I Corinthians', '1 Corinzi'],
    '2_corinthians': ['2 Corinthians', '2 Cor', 'II Corinthians', '2 Corinzi'],
    'galatians': ['Galatians', 'Gal', 'Galati'],
    'ephesians': ['Ephesians', 'Eph', 'Ef', 'Efesini'],
    'philippians': ['Philippians', 'Phil', 'Fil', 'Filippesi'],
    'colossians': ['Colossians', 'Col', 'Colossesi'],
    '1_thessalonians': [
      '1 Thessalonians',
      '1 Thess',
      'I Thessalonians',
      '1 Tessalonicesi'
    ],
    '2_thessalonians': [
      '2 Thessalonians',
      '2 Thess',
      'II Thessalonians',
      '2 Tessalonicesi'
    ],
    '1_timothy': ['1 Timothy', '1 Tim', 'I Timothy', '1 Timoteo'],
    '2_timothy': ['2 Timothy', '2 Tim', 'II Timothy', '2 Timoteo'],
    'titus': ['Titus', 'Tit', 'Tito'],
    'philemon': ['Philemon', 'Phlm', 'Filemone'],
    'hebrews': ['Hebrews', 'Heb', 'Ebrei'],
    'james': ['James', 'Jas', 'Giacomo'],
    '1_peter': ['1 Peter', '1 Pet', 'I Peter', '1 Pietro'],
    '2_peter': ['2 Peter', '2 Pet', 'II Peter', '2 Pietro'],
    '1_john': ['1 John', '1 Jn', 'I John', '1 Giovanni'],
    '2_john': ['2 John', '2 Jn', 'II John', '2 Giovanni'],
    '3_john': ['3 John', '3 Jn', 'III John', '3 Giovanni'],
    'jude': ['Jude', 'Jd', 'Giuda'],
    'revelation': ['Revelation', 'Rev', 'Apocalypse', 'Apocalisse'],
  };

  static List<BibleReference> parse(String text) {
    final matches = <BibleReference>[];
    for (final entry in _aliases.entries) {
      for (final alias in entry.value) {
        final aliasPattern =
            alias.split(RegExp(r'\s+')).map(RegExp.escape).join(r'\s+');
        final pattern = RegExp(
          '(^|[^\\p{L}\\p{N}])($aliasPattern)\\s+(\\d{1,3})'
          r'(?:\s*[:.,]\s*(\d{1,3})(?:\s*[-–—]\s*(\d{1,3}))?)?'
          r'(?![\p{L}\p{N}\d])',
          caseSensitive: false,
          unicode: true,
        );
        for (final match in pattern.allMatches(text)) {
          final chapter = int.tryParse(match.group(3)!);
          final startVerse = int.tryParse(match.group(4) ?? '');
          final endVerse = int.tryParse(match.group(5) ?? '');
          if (chapter == null || chapter < 1) continue;
          matches.add(
            BibleReference(
              bookId: entry.key,
              chapter: chapter,
              startVerse: startVerse,
              endVerse: endVerse ?? startVerse,
              startOffset: match.start + match.group(1)!.length,
              endOffset: match.end,
            ),
          );
        }
      }
    }

    matches.sort((left, right) {
      final byStart = left.startOffset.compareTo(right.startOffset);
      if (byStart != 0) return byStart;
      return right.endOffset.compareTo(left.endOffset);
    });
    final references = <BibleReference>[];
    for (final match in matches) {
      if (references.any(
        (existing) =>
            match.startOffset < existing.endOffset &&
            existing.startOffset < match.endOffset,
      )) {
        continue;
      }
      references.add(match);
    }
    return references;
  }

  static bool containsOnlyReferences(
    String text,
    List<BibleReference> references,
  ) {
    if (references.isEmpty) return false;
    var cursor = 0;
    for (final reference in references) {
      final separator = text.substring(cursor, reference.startOffset);
      if (separator.replaceAll(RegExp(r'[\s,;|/&]+'), '').isNotEmpty) {
        return false;
      }
      cursor = reference.endOffset;
    }
    return text.substring(cursor).replaceAll(RegExp(r'[\s,;|/&]+'), '').isEmpty;
  }
}

class BibleReferenceResolver {
  const BibleReferenceResolver._();

  static Future<List<BibleVerse>?> resolve({
    required BibleRepository repository,
    required String translationId,
    required BibleReference reference,
  }) async {
    if (reference.chapter < 1 ||
        (reference.startVerse != null && reference.startVerse! < 1) ||
        (reference.endVerse != null && reference.endVerse! < 1) ||
        (reference.startVerse != null &&
            reference.endVerse != null &&
            reference.endVerse! < reference.startVerse!)) {
      return null;
    }
    final chapter = await repository.getChapter(
      translationId,
      reference.bookId,
      reference.chapter,
    );
    if (chapter.isEmpty) return null;
    if (reference.startVerse == null) return chapter;

    final startVerse = reference.startVerse!;
    final endVerse = reference.endVerse ?? startVerse;
    if (endVerse > chapter.last.number) return null;
    final selected = chapter
        .where(
          (verse) => verse.number >= startVerse && verse.number <= endVerse,
        )
        .toList(growable: false);
    if (selected.length != endVerse - startVerse + 1) return null;
    return selected;
  }
}
