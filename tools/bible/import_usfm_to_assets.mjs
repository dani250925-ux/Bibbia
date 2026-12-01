import { mkdir, readFile, rename, rm, writeFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { gzipSync } from 'node:zlib';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { unzipSync } from 'fflate';

const root = resolve(fileURLToPath(new URL('../..', import.meta.url)));
const assetDirectory = join(root, 'assets', 'bible');
const canon = JSON.parse(
  await readFile(join(root, 'tools', 'bible', 'canon.protestant.json'), 'utf8'),
);
const books = canon.books;
const nonScriptureUsfmCodes = new Set(['FRT', 'GLO']);

const bookByCode = new Map(books.map((book) => [book.usfm, book]));

function markerValue(source, marker) {
  const match = source.match(new RegExp(`^\\\\${marker}\\s+(.+)$`, 'm'));
  return match?.[1]?.trim() ?? '';
}

function cleanVerseText(source) {
  return source
    .replace(/\\f\b[\s\S]*?\\f\*/g, ' ')
    .replace(/\\x\b[\s\S]*?\\x\*/g, ' ')
    .replace(/\\w\s+([^|\\]+)\|[^\\]*\\w\*/g, '$1')
    .replace(/\\\+?[A-Za-z][A-Za-z0-9-]*\*?/g, ' ')
    .replace(/\|(?:strong|lemma|x-strong|x-lemma)=[^\\\s]+/gi, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

function extractFootnoteText(source) {
  const notes = [...source.matchAll(/\\f\b[\s\S]*?\\f\*/g)]
    .map(([footnote]) => footnote
      .replace(/^\\f\s*[+-]?\s*/, '')
      .replace(/\\fr\s+[^\\]*/g, ' ')
      .replace(/\\[A-Za-z][A-Za-z0-9-]*\*?/g, ' ')
      .replace(/\s+/g, ' ')
      .trim())
    .filter(Boolean);
  return notes.join(' ');
}

function parseUsfmBook(source, filename) {
  const code = source.match(/^\\id\s+(\S+)/m)?.[1];
  const bookMetadata = bookByCode.get(code);
  if (!bookMetadata && nonScriptureUsfmCodes.has(code)) return null;
  if (!bookMetadata) {
    throw new Error(`${filename}: unknown or missing USFM book code "${code ?? ''}"`);
  }

  const bookName =
    markerValue(source, 'toc2') || markerValue(source, 'h') || bookMetadata.name;
  const chapters = [];
  let chapterNumber = 0;
  let verseNumber = null;
  let verseSuffix = '';
  let verseParts = [];
  const omittedVerses = [];

  const finishVerse = () => {
    if (verseNumber === null) return;
    const text = cleanVerseText(verseParts.join(' '));
    if (!text) {
      const note = extractFootnoteText(verseParts.join(' '));
      if (!note) {
        throw new Error(`${filename}: ${chapterNumber}:${verseNumber} has no text or source note`);
      }
      omittedVerses.push({ chapter: chapterNumber, number: verseNumber, note });
      verseNumber = null;
      verseSuffix = '';
      verseParts = [];
      return;
    }
    chapters[chapterNumber - 1].push({ n: verseNumber, t: text });
    verseNumber = null;
    verseSuffix = '';
    verseParts = [];
  };

  for (const line of source.split(/\r?\n/)) {
    const chapter = line.match(/^\\c\s+(\d+)\b/);
    if (chapter) {
      finishVerse();
      const nextChapter = Number(chapter[1]);
      if (nextChapter !== chapters.length + 1) {
        throw new Error(`${filename}: expected chapter ${chapters.length + 1}, got ${nextChapter}`);
      }
      chapterNumber = nextChapter;
      chapters.push([]);
      continue;
    }
    if (/^\\c(?:\s|$)/.test(line)) {
      throw new Error(`${filename}: malformed chapter marker`);
    }

    const verse = line.match(/^\\v\s+(\d+)([a-z])?(?:\s+(.*))?$/i);
    if (verse) {
      const nextVerse = Number(verse[1]);
      const nextSuffix = (verse[2] ?? '').toLowerCase();
      if (verseNumber === nextVerse && nextSuffix && verseSuffix) {
        if (nextSuffix <= verseSuffix) {
          throw new Error(`${filename}: duplicate or reordered subverse ${chapterNumber}:${nextVerse}${nextSuffix}`);
        }
        verseParts.push(verse[3] ?? '');
        verseSuffix = nextSuffix;
        continue;
      }
      finishVerse();
      if (chapterNumber === 0) {
        throw new Error(`${filename}: verse appears before a chapter`);
      }
      verseNumber = nextVerse;
      verseSuffix = nextSuffix;
      verseParts = [verse[3] ?? ''];
      continue;
    }
    if (/^\\v(?:\s|$)/.test(line)) {
      throw new Error(`${filename}: unsupported or malformed verse marker "${line}"`);
    }

    if (verseNumber !== null) verseParts.push(line);
  }
  finishVerse();

  if (chapters.length === 0 || chapters.some((chapter) => chapter.length === 0)) {
    throw new Error(`${filename}: missing chapter or verse data`);
  }

  return {
    id: bookMetadata.id,
    usfm: bookMetadata.usfm,
    name: bookName,
    testament: bookMetadata.testament,
    position: bookMetadata.position,
    chapterCount: chapters.length,
    chapters,
    omittedVerses,
  };
}

function validateTranslationBooks(parsedBooks, translationId) {
  if (parsedBooks.length !== books.length) {
    throw new Error(
      `${translationId}: expected ${books.length} Protestant books, got ${parsedBooks.length}`,
    );
  }

  const ids = parsedBooks.map((book) => book.id);
  if (new Set(ids).size !== ids.length) {
    throw new Error(`${translationId}: duplicate book identifiers`);
  }

  const seenIds = new Set();
  for (const [index, expected] of books.entries()) {
    const actual = parsedBooks[index];
    if (actual.usfm !== expected.usfm || actual.id !== expected.id) {
      throw new Error(
        `${translationId}: book ${index + 1} must be ${expected.usfm} (${expected.id}), got ${actual.usfm} (${actual.id})`,
      );
    }
    if (seenIds.has(actual.id)) {
      throw new Error(`${translationId}: duplicate book ${actual.id}`);
    }
    seenIds.add(actual.id);
    if (actual.chapterCount !== expected.chapterCount) {
      throw new Error(
        `${translationId}/${actual.id}: expected ${expected.chapterCount} chapters, got ${actual.chapterCount}`,
      );
    }
    if (actual.chapters.length !== expected.chapterCount) {
      throw new Error(
        `${translationId}/${actual.id}: expected ${expected.chapterCount} chapter arrays, got ${actual.chapters.length}`,
      );
    }

    const omittedByChapter = new Map();
    for (const omission of actual.omittedVerses ?? []) {
      if (!Number.isInteger(omission.chapter) || omission.chapter < 1 ||
          omission.chapter > expected.chapterCount || !Number.isInteger(omission.number) ||
          omission.number < 1 || typeof omission.note !== 'string' || !omission.note.trim()) {
        throw new Error(`${translationId}/${actual.id}: invalid omitted-verse record`);
      }
      const omittedNumbers = omittedByChapter.get(omission.chapter) ?? new Set();
      if (omittedNumbers.has(omission.number)) {
        throw new Error(
          `${translationId}/${actual.id}: duplicate omitted verse ${omission.chapter}:${omission.number}`,
        );
      }
      omittedNumbers.add(omission.number);
      omittedByChapter.set(omission.chapter, omittedNumbers);
    }

    for (const [chapterIndex, chapter] of actual.chapters.entries()) {
      if (!Array.isArray(chapter) || chapter.length === 0) {
        throw new Error(`${translationId}/${actual.id}: chapter ${chapterIndex + 1} has no verses`);
      }
      const omittedNumbers = omittedByChapter.get(chapterIndex + 1) ?? new Set();
      const matchedOmissions = new Set();
      let nextNumber = 1;
      for (const verse of chapter) {
        if (!Number.isInteger(verse.n) || verse.n < nextNumber ||
            typeof verse.t !== 'string' || !verse.t.trim()) {
          throw new Error(
            `${translationId}/${actual.id}: invalid verse at ${chapterIndex + 1}:${verse.n}`,
          );
        }
        while (nextNumber < verse.n) {
          if (!omittedNumbers.has(nextNumber)) {
            throw new Error(
              `${translationId}/${actual.id}: unaccounted missing verse ${chapterIndex + 1}:${nextNumber}`,
            );
          }
          matchedOmissions.add(nextNumber);
          nextNumber += 1;
        }
        if (omittedNumbers.has(verse.n)) {
          throw new Error(
            `${translationId}/${actual.id}: verse ${chapterIndex + 1}:${verse.n} is both present and omitted`,
          );
        }
        nextNumber = verse.n + 1;
      }
      const lastVerse = chapter.at(-1).n;
      const trailingOmissions = [...omittedNumbers]
        .filter((number) => number > lastVerse)
        .sort((left, right) => left - right);
      let nextTrailingOmission = lastVerse + 1;
      for (const number of trailingOmissions) {
        if (number !== nextTrailingOmission) {
          throw new Error(
            `${translationId}/${actual.id}: omitted-verse record does not match a verse-number gap in chapter ${chapterIndex + 1}`,
          );
        }
        nextTrailingOmission += 1;
      }
      if (matchedOmissions.size + trailingOmissions.length !== omittedNumbers.size) {
        throw new Error(
          `${translationId}/${actual.id}: omitted-verse record does not match a verse-number gap in chapter ${chapterIndex + 1}`,
        );
      }
    }
  }
}

function validateSourceMetadata(source) {
  if (source.status !== 'approved') {
    throw new Error(`${source.id}: source is not approved for redistribution`);
  }
  const requiredFields = [
    'id',
    'name',
    'sourceUrl',
    'sourcePageUrl',
    'approvalBasis',
    'version',
    'archiveBytes',
    'archiveSha256',
    'expectedBookCount',
    'expectedChapterCount',
    'expectedVerseCount',
    'expectedOmittedVerseCount',
    'licenseName',
    'licenseText',
    'licenseUrl',
    'rightsHolder',
    'attribution',
    'territories',
    'modificationPermission',
    'bundlingPermission',
  ];
  const missing = requiredFields.filter((field) => {
    const value = source[field];
    return value === undefined || value === null ||
      (typeof value === 'string' && value.trim() === '') ||
      (Array.isArray(value) && value.length === 0);
  });
  if (missing.length > 0) {
    throw new Error(`${source.id}: missing source rights metadata: ${missing.join(', ')}`);
  }
  if (!Number.isSafeInteger(source.archiveBytes) || source.archiveBytes <= 0) {
    throw new Error(`${source.id}: invalid archive byte length`);
  }
  for (const field of [
    'expectedBookCount',
    'expectedChapterCount',
    'expectedVerseCount',
    'expectedOmittedVerseCount',
  ]) {
    if (!Number.isSafeInteger(source[field]) || source[field] < 0) {
      throw new Error(`${source.id}: invalid expected import count "${field}"`);
    }
  }
  if (!Array.isArray(source.territories) ||
      source.territories.some((territory) => typeof territory !== 'string' || !territory.trim())) {
    throw new Error(`${source.id}: territories must be a non-empty list of strings`);
  }
  if (!/^[a-f0-9]{64}$/i.test(source.archiveSha256)) {
    throw new Error(`${source.id}: invalid SHA-256 checksum`);
  }
}

function verifyArchiveChecksum(source, archiveBytes) {
  if (archiveBytes.length !== source.archiveBytes) {
    throw new Error(
      `${source.id}: archive size mismatch (expected ${source.archiveBytes}, got ${archiveBytes.length})`,
    );
  }
  const actual = createHash('sha256').update(archiveBytes).digest('hex');
  if (actual !== source.archiveSha256.toLowerCase()) {
    throw new Error(`${source.id}: archive SHA-256 mismatch (got ${actual})`);
  }
}

function verifyImportCounts(source, counts) {
  for (const field of [
    'bookCount',
    'chapterCount',
    'verseCount',
    'omittedVerseCount',
  ]) {
    const expected = source[`expected${field[0].toUpperCase()}${field.slice(1)}`];
    if (counts[field] !== expected) {
      throw new Error(
        `${source.id}: expected ${expected} ${field}, got ${counts[field]}`,
      );
    }
  }
}

export {
  books,
  cleanVerseText,
  parseUsfmBook,
  validateSourceMetadata,
  validateTranslationBooks,
  verifyArchiveChecksum,
  verifyImportCounts,
};

async function main() {
  const sourceLock = JSON.parse(
    await readFile(join(root, 'tools', 'bible', 'sources.lock.json'), 'utf8'),
  );
  if (sourceLock.schemaVersion !== 1 || !Array.isArray(sourceLock.translations)) {
    throw new Error('tools/bible/sources.lock.json has an unsupported schema');
  }
  if (sourceLock.translations.length === 0) {
    throw new Error('No approved Bible translation sources are configured');
  }

  const importResults = [];
  for (const translation of sourceLock.translations) {
    validateSourceMetadata(translation);
    const response = await fetch(translation.sourceUrl, {
      signal: AbortSignal.timeout(60_000),
    });
    if (!response.ok) {
      throw new Error(
        `${translation.id}: could not download ${translation.sourceUrl}: HTTP ${response.status}`,
      );
    }

    const archiveBytes = Buffer.from(await response.arrayBuffer());
    verifyArchiveChecksum(translation, archiveBytes);
    const archive = unzipSync(archiveBytes);
    const parsedBooks = [];
    for (const [filename, content] of Object.entries(archive)) {
      if (!filename.toLowerCase().endsWith('.usfm')) continue;
      const source = new TextDecoder('utf-8', { fatal: true }).decode(content);
      const book = parseUsfmBook(source, filename);
      if (book) parsedBooks.push(book);
    }
    parsedBooks.sort((left, right) => left.position - right.position);
    validateTranslationBooks(parsedBooks, translation.id);

    const verseCount = parsedBooks.reduce(
      (total, book) =>
        total + book.chapters.reduce((count, chapter) => count + chapter.length, 0),
      0,
    );
    const chapterCount = parsedBooks.reduce((total, book) => total + book.chapterCount, 0);
    const omittedVerseCount = parsedBooks.reduce(
      (total, book) => total + book.omittedVerses.length,
      0,
    );
    const importCounts = {
      bookCount: parsedBooks.length,
      chapterCount,
      verseCount,
      omittedVerseCount,
    };
    verifyImportCounts(translation, importCounts);
    const data = {
      id: translation.id,
      canonId: canon.id,
      books: parsedBooks,
    };
    const compressed = gzipSync(Buffer.from(JSON.stringify(data)), {
      level: 9,
      mtime: 0,
    });
    importResults.push({
      translation: {
        ...translation,
        asset: `assets/bible/${translation.id}.json.gz`,
        ...importCounts,
      },
      compressed,
    });
  }

  const buildDirectory = join(root, 'assets', '.bible-build-temp');
  const backupDirectory = join(root, 'assets', '.bible-build-backup');
  await rm(buildDirectory, { recursive: true, force: true });
  await mkdir(buildDirectory, { recursive: true });
  try {
    for (const result of importResults) {
      await writeFile(
        join(buildDirectory, `${result.translation.id}.json.gz`),
        result.compressed,
      );
    }
    const catalog = {
      canonId: canon.id,
      bookCount: books.length,
      oldTestamentCount: canon.oldTestamentCount,
      newTestamentCount: canon.newTestamentCount,
      translations: importResults.map((result) => result.translation),
    };
    await writeFile(
      join(buildDirectory, 'catalog.json'),
      `${JSON.stringify(catalog, null, 2)}\n`,
    );

    let hasPreviousAssets = false;
    try {
      await rename(assetDirectory, backupDirectory);
      hasPreviousAssets = true;
    } catch (error) {
      if (error.code !== 'ENOENT') throw error;
    }
    try {
      await rename(buildDirectory, assetDirectory);
    } catch (error) {
      if (hasPreviousAssets) await rename(backupDirectory, assetDirectory);
      throw error;
    }
    if (hasPreviousAssets) await rm(backupDirectory, { recursive: true });
  } catch (error) {
    await rm(buildDirectory, { recursive: true, force: true });
    throw error;
  }

  for (const result of importResults) {
    const size = (result.compressed.length / (1024 * 1024)).toFixed(2);
    console.log(
      `${result.translation.id}: ${result.translation.bookCount} books, ${result.translation.chapterCount} chapters, ${result.translation.verseCount} verses, ${result.translation.omittedVerseCount} documented omissions, ${size} MiB`,
    );
  }
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  await main();
}
