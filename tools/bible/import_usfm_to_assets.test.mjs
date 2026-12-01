import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import test from 'node:test';
import {
  books,
  parseUsfmBook,
  validateSourceMetadata,
  validateTranslationBooks,
  verifyArchiveChecksum,
  verifyImportCounts,
} from './import_usfm_to_assets.mjs';

const canon = JSON.parse(
  await readFile(new URL('./canon.protestant.json', import.meta.url), 'utf8'),
);

function validTranslation() {
  return books.map((book) => ({
    id: book.id,
    usfm: book.usfm,
    chapterCount: book.chapterCount,
    chapters: Array.from({ length: book.chapterCount }, () => [{ n: 1, t: 'Fixture text' }]),
  }));
}

test('canonical manifest defines the complete ordered Protestant canon', () => {
  assert.equal(books.length, 66);
  assert.equal(books.filter((book) => book.testament === 'old').length, 39);
  assert.equal(books.filter((book) => book.testament === 'new').length, 27);
  assert.equal(canon.oldTestamentCount, 39);
  assert.equal(canon.newTestamentCount, 27);
  assert.equal(books.reduce((count, book) => count + book.chapterCount, 0), 1189);
  assert.deepEqual(books.map((book) => book.position), Array.from({ length: 66 }, (_, i) => i + 1));
  assert.equal(canon.id, 'protestant-66');
});

test('validator accepts all canonical books and chapter totals', () => {
  assert.doesNotThrow(() => validateTranslationBooks(validTranslation(), 'fixture'));
});

test('validator rejects missing, duplicate, reordered, and wrong-chapter books', () => {
  const missing = validTranslation();
  missing.pop();
  assert.throws(() => validateTranslationBooks(missing, 'fixture'), /expected 66/);

  const duplicate = validTranslation();
  duplicate[1] = { ...duplicate[0] };
  assert.throws(() => validateTranslationBooks(duplicate, 'fixture'), /duplicate book identifiers/);

  const reordered = validTranslation();
  [reordered[1], reordered[2]] = [reordered[2], reordered[1]];
  assert.throws(() => validateTranslationBooks(reordered, 'fixture'), /must be EXO/);

  const wrongChapterCount = validTranslation();
  wrongChapterCount[0] = { ...wrongChapterCount[0], chapterCount: 49 };
  assert.throws(() => validateTranslationBooks(wrongChapterCount, 'fixture'), /expected 50 chapters/);

  const missingChapterArray = validTranslation();
  missingChapterArray[0].chapters.pop();
  assert.throws(() => validateTranslationBooks(missingChapterArray, 'fixture'), /expected 50 chapter arrays/);
});

test('validator rejects verse gaps and empty verse text', () => {
  const skippedVerse = validTranslation();
  skippedVerse[0].chapters[0] = [
    { n: 1, t: 'Fixture text' },
    { n: 3, t: 'Fixture text' },
  ];
  assert.throws(() => validateTranslationBooks(skippedVerse, 'fixture'), /unaccounted missing verse/);

  const documentedOmission = validTranslation();
  documentedOmission[0].chapters[0] = [
    { n: 1, t: 'Fixture text' },
    { n: 3, t: 'Fixture text' },
  ];
  documentedOmission[0].omittedVerses = [
    { chapter: 1, number: 2, note: 'The source marks this verse as omitted.' },
  ];
  assert.doesNotThrow(() => validateTranslationBooks(documentedOmission, 'fixture'));

  const emptyVerse = validTranslation();
  emptyVerse[0].chapters[0] = [{ n: 1, t: '  ' }];
  assert.throws(() => validateTranslationBooks(emptyVerse, 'fixture'), /invalid verse/);
});

test('USFM parser preserves book names and merges subverse markers without duplicate IDs', () => {
  const book = parseUsfmBook(
    '\\id GEN\n\\h Genesis\n\\toc2 Genesis Name\n\\c 1\n\\v 1a first part\n\\v 1b second part\n\\v 2 next verse',
    'GEN.usfm',
  );
  assert.equal(book.name, 'Genesis Name');
  assert.deepEqual(book.chapters, [[
    { n: 1, t: 'first part second part' },
    { n: 2, t: 'next verse' },
  ]]);
});

test('USFM parser records source-documented omitted verses without inventing text', () => {
  const book = parseUsfmBook(
    '\\id GEN\n\\c 1\n\\v 1 first verse\n\\v 2 \\f + \\fr 1:2 \\ft Some manuscripts omit this verse.\\f*\n\\v 3 third verse',
    'GEN.usfm',
  );
  assert.deepEqual(book.chapters, [[
    { n: 1, t: 'first verse' },
    { n: 3, t: 'third verse' },
  ]]);
  assert.deepEqual(book.omittedVerses, [{
    chapter: 1,
    number: 2,
    note: 'Some manuscripts omit this verse.',
  }]);
});

test('USFM parser rejects unknown books, nonsequential chapters, and empty verses', () => {
  assert.throws(() => parseUsfmBook('\\id XXX\n\\c 1\n\\v 1 text', 'XXX.usfm'), /unknown or missing/);
  assert.equal(parseUsfmBook('\\id FRT Preface\n', 'FRT.usfm'), null);
  assert.throws(() => parseUsfmBook('\\id GEN\n\\c 2\n\\v 1 text', 'GEN.usfm'), /expected chapter 1/);
  assert.throws(() => parseUsfmBook('\\id GEN\n\\c 1\n\\v 1-2 text', 'GEN.usfm'), /unsupported or malformed verse marker/);
  assert.throws(() => parseUsfmBook('\\id GEN\n\\c 1\n\\v 1', 'GEN.usfm'), /has no text or source note/);
});

test('source validation requires explicit redistribution rights and a pinned archive', () => {
  const archive = Buffer.from('pinned archive fixture');
  const source = {
    id: 'fixture',
    name: 'Fixture translation',
    status: 'approved',
    sourceUrl: 'https://example.org/archive.zip',
    sourcePageUrl: 'https://example.org/source',
    approvalBasis: 'Fixture permission to redistribute',
    version: 'fixture-v1',
    archiveBytes: archive.length,
    archiveSha256: createHash('sha256').update(archive).digest('hex'),
    expectedBookCount: 66,
    expectedChapterCount: 1189,
    expectedVerseCount: 31098,
    expectedOmittedVerseCount: 5,
    licenseName: 'Fixture public domain dedication',
    licenseText: 'Copying and redistribution are permitted.',
    licenseUrl: 'https://example.org/license',
    rightsHolder: 'Fixture rights holder',
    attribution: 'Fixture attribution',
    territories: ['Worldwide'],
    modificationPermission: 'Formatting and redistribution permitted.',
    bundlingPermission: 'Bundling permitted.',
  };
  assert.doesNotThrow(() => validateSourceMetadata(source));
  assert.doesNotThrow(() => verifyArchiveChecksum(source, archive));
  assert.doesNotThrow(() => verifyImportCounts(source, {
    bookCount: 66,
    chapterCount: 1189,
    verseCount: 31098,
    omittedVerseCount: 5,
  }));
  assert.throws(
    () => verifyImportCounts(source, {
      bookCount: 65,
      chapterCount: 1189,
      verseCount: 31098,
      omittedVerseCount: 5,
    }),
    /expected 66 bookCount/,
  );

  assert.throws(
    () => validateSourceMetadata({ ...source, status: 'blocked' }),
    /not approved for redistribution/,
  );
  assert.throws(
    () => verifyArchiveChecksum(source, Buffer.alloc(archive.length, 0x78)),
    /SHA-256 mismatch/,
  );
  assert.throws(
    () => validateSourceMetadata({ ...source, licenseText: '' }),
    /missing source rights metadata: licenseText/,
  );
});
