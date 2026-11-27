import { mkdir, writeFile } from 'node:fs/promises';
import { gzipSync } from 'node:zlib';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { unzipSync } from 'fflate';

const root = resolve(fileURLToPath(new URL('../..', import.meta.url)));
const assetDirectory = join(root, 'assets', 'bible');

const books = [
  ['GEN', 'genesis', 'old'], ['EXO', 'exodus', 'old'],
  ['LEV', 'leviticus', 'old'], ['NUM', 'numbers', 'old'],
  ['DEU', 'deuteronomy', 'old'], ['JOS', 'joshua', 'old'],
  ['JDG', 'judges', 'old'], ['RUT', 'ruth', 'old'],
  ['1SA', '1_samuel', 'old'], ['2SA', '2_samuel', 'old'],
  ['1KI', '1_kings', 'old'], ['2KI', '2_kings', 'old'],
  ['1CH', '1_chronicles', 'old'], ['2CH', '2_chronicles', 'old'],
  ['EZR', 'ezra', 'old'], ['NEH', 'nehemiah', 'old'],
  ['EST', 'esther', 'old'], ['JOB', 'job', 'old'],
  ['PSA', 'psalms', 'old'], ['PRO', 'proverbs', 'old'],
  ['ECC', 'ecclesiastes', 'old'], ['SNG', 'song_of_solomon', 'old'],
  ['ISA', 'isaiah', 'old'], ['JER', 'jeremiah', 'old'],
  ['LAM', 'lamentations', 'old'], ['EZK', 'ezekiel', 'old'],
  ['DAN', 'daniel', 'old'], ['HOS', 'hosea', 'old'],
  ['JOL', 'joel', 'old'], ['AMO', 'amos', 'old'],
  ['OBA', 'obadiah', 'old'], ['JON', 'jonah', 'old'],
  ['MIC', 'micah', 'old'], ['NAM', 'nahum', 'old'],
  ['HAB', 'habakkuk', 'old'], ['ZEP', 'zephaniah', 'old'],
  ['HAG', 'haggai', 'old'], ['ZEC', 'zechariah', 'old'],
  ['MAL', 'malachi', 'old'], ['MAT', 'matthew', 'new'],
  ['MRK', 'mark', 'new'], ['LUK', 'luke', 'new'],
  ['JHN', 'john', 'new'], ['ACT', 'acts', 'new'],
  ['ROM', 'romans', 'new'], ['1CO', '1_corinthians', 'new'],
  ['2CO', '2_corinthians', 'new'], ['GAL', 'galatians', 'new'],
  ['EPH', 'ephesians', 'new'], ['PHP', 'philippians', 'new'],
  ['COL', 'colossians', 'new'], ['1TH', '1_thessalonians', 'new'],
  ['2TH', '2_thessalonians', 'new'], ['1TI', '1_timothy', 'new'],
  ['2TI', '2_timothy', 'new'], ['TIT', 'titus', 'new'],
  ['PHM', 'philemon', 'new'], ['HEB', 'hebrews', 'new'],
  ['JAS', 'james', 'new'], ['1PE', '1_peter', 'new'],
  ['2PE', '2_peter', 'new'], ['1JN', '1_john', 'new'],
  ['2JN', '2_john', 'new'], ['3JN', '3_john', 'new'],
  ['JUD', 'jude', 'new'], ['REV', 'revelation', 'new'],
];

const translations = [
  {
    id: 'ita1885',
    name: 'Diodati 1885',
    languageCode: 'it',
    position: 1,
    license: 'Public domain',
    attribution: 'Diodati Bibbia 1885; eBible.org',
    sourceUrl: 'https://ebible.org/find/details.php?id=ita1885',
  },
  {
    id: 'engwebp',
    name: 'World English Bible',
    languageCode: 'en',
    position: 2,
    license: 'Public domain',
    attribution: 'World English Bible; eBible.org',
    sourceUrl: 'https://ebible.org/find/details.php?id=engwebp',
  },
  {
    id: 'deu1912',
    name: 'Lutherbibel 1912',
    languageCode: 'de',
    position: 3,
    license: 'Public domain',
    attribution: 'Lutherbibel 1912; eBible.org',
    sourceUrl: 'https://ebible.org/find/details.php?id=deu1912',
  },
  {
    id: 'spaRV1909',
    name: 'Reina-Valera 1909',
    languageCode: 'es',
    position: 4,
    license: 'Public domain',
    attribution: 'Santa Biblia — Reina Valera 1909; eBible.org',
    sourceUrl: 'https://ebible.org/find/details.php?id=spaRV1909',
  },
  {
    id: 'fraLSG',
    name: 'Louis Segond 1910',
    languageCode: 'fr',
    position: 5,
    license: 'Public domain',
    attribution: 'Louis Segond 1910; eBible.org',
    sourceUrl: 'https://ebible.org/find/details.php?id=fraLSG',
  },
  {
    id: 'porbrbsl',
    name: 'Bíblia Portuguesa Mundial',
    languageCode: 'pt',
    position: 6,
    license: 'Public domain',
    attribution: 'Bíblia Portuguesa Mundial; eBible.org',
    sourceUrl: 'https://ebible.org/find/details.php?id=porbrbsl',
    notes: 'Brazilian Portuguese; draft translation under revision.',
  },
];

const bookByCode = new Map(books.map(([code, id, testament], position) => [
  code,
  { id, testament, position: position + 1 },
]));

function markerValue(source, marker) {
  const match = source.match(new RegExp(`^\\\\${marker}\\\\s+(.+)$`, 'm'));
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

function parseUsfmBook(source, filename) {
  const code = source.match(/^\\id\s+(\S+)/m)?.[1];
  const bookMetadata = bookByCode.get(code);
  if (!bookMetadata) return null;

  const bookName =
    markerValue(source, 'toc2') || markerValue(source, 'h') || bookMetadata.id;
  const chapters = [];
  let chapterNumber = 0;
  let verseNumber = null;
  let verseParts = [];

  const finishVerse = () => {
    if (verseNumber === null) return;
    const text = cleanVerseText(verseParts.join(' '));
    if (text) chapters[chapterNumber - 1].push({ n: verseNumber, t: text });
    verseNumber = null;
    verseParts = [];
  };

  for (const line of source.split(/\r?\n/)) {
    const chapter = line.match(/^\\c\s+(\d+)\b/);
    if (chapter) {
      finishVerse();
      chapterNumber = Number(chapter[1]);
      while (chapters.length < chapterNumber) chapters.push([]);
      continue;
    }

    const verse = line.match(/^\\v\s+(\d+)(?:[a-z])?\s*(.*)$/i);
    if (verse) {
      finishVerse();
      if (chapterNumber === 0) {
        throw new Error(`${filename}: verse appears before a chapter`);
      }
      verseNumber = Number(verse[1]);
      verseParts = [verse[2]];
      continue;
    }

    if (verseNumber !== null) verseParts.push(line);
  }
  finishVerse();

  if (chapters.length === 0 || chapters.some((chapter) => chapter.length === 0)) {
    throw new Error(`${filename}: missing chapter or verse data`);
  }

  return {
    id: bookMetadata.id,
    name: bookName,
    testament: bookMetadata.testament,
    position: bookMetadata.position,
    chapterCount: chapters.length,
    chapters,
  };
}

export { cleanVerseText, parseUsfmBook };

async function main() {
  await mkdir(assetDirectory, { recursive: true });

  for (const translation of translations) {
    const url = `https://ebible.org/Scriptures/${translation.id}_usfm.zip`;
    const response = await fetch(url);
    if (!response.ok) {
      throw new Error(`Could not download ${url}: HTTP ${response.status}`);
    }

    const archive = unzipSync(new Uint8Array(await response.arrayBuffer()));
    const parsedBooks = [];
    for (const [filename, content] of Object.entries(archive)) {
      if (!filename.toLowerCase().endsWith('.usfm')) continue;
      const source = new TextDecoder('utf-8').decode(content);
      const book = parseUsfmBook(source, filename);
      if (book) parsedBooks.push(book);
    }
    parsedBooks.sort((left, right) => left.position - right.position);

    if (parsedBooks.length !== books.length) {
      throw new Error(
        `${translation.id}: expected ${books.length} Protestant books, got ${parsedBooks.length}`,
      );
    }

    const verseCount = parsedBooks.reduce(
      (total, book) =>
        total + book.chapters.reduce((count, chapter) => count + chapter.length, 0),
      0,
    );
    const data = {
      id: translation.id,
      books: parsedBooks,
    };
    const compressed = gzipSync(Buffer.from(JSON.stringify(data)), { level: 9 });
    await writeFile(join(assetDirectory, `${translation.id}.json.gz`), compressed);

    translation.asset = `assets/bible/${translation.id}.json.gz`;
    translation.bookCount = parsedBooks.length;
    translation.verseCount = verseCount;
    const size = (compressed.length / (1024 * 1024)).toFixed(2);
    console.log(`${translation.id}: ${parsedBooks.length} books, ${verseCount} verses, ${size} MiB`);
  }

  await writeFile(
    join(assetDirectory, 'catalog.json'),
    `${JSON.stringify({ canon: 'Protestant 66-book canon', translations }, null, 2)}\n`,
  );
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  await main();
}
