import 'package:bible_ai/features/bible/domain/bible_reference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses localized names, abbreviations, ranges, and multiple refs', () {
    const note = 'Leggi Giovanni 3:16–18, poi Romani 8:28 e 1 Corinzi 13:4-7.';
    final references = BibleReferenceParser.parse(note);

    expect(references, hasLength(3));
    expect(references.map((reference) => reference.bookId), [
      'john',
      'romans',
      '1_corinthians',
    ]);
    expect(references.first.startVerse, 16);
    expect(references.first.endVerse, 18);
    expect(references.last.startVerse, 4);
    expect(references.last.endVerse, 7);
    expect(
      references.map((reference) => reference.textIn(note)),
      ['Giovanni 3:16–18', 'Romani 8:28', '1 Corinzi 13:4-7'],
    );
  });

  test('prefers numbered books and refuses non-reference prose', () {
    final reference = BibleReferenceParser.parse('1 John 3:16').single;
    expect(reference.bookId, '1_john');
    expect(BibleReferenceParser.parse('John says love matters'), isEmpty);
    expect(
      BibleReferenceParser.containsOnlyReferences(
        'John 3:16; Romans 8:28',
        BibleReferenceParser.parse('John 3:16; Romans 8:28'),
      ),
      isTrue,
    );
    expect(
      BibleReferenceParser.containsOnlyReferences(
        'Read John 3:16 carefully',
        BibleReferenceParser.parse('Read John 3:16 carefully'),
      ),
      isFalse,
    );
  });
}
