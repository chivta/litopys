import { posix } from 'node:path';
import Database from 'better-sqlite3';
import { eq } from 'drizzle-orm';
import { unzipSync } from 'fflate';
import { z } from 'zod';
import { type Context, HttpError } from '../context.ts';
import {
  BOOK_TYPES,
  PAGE_TYPES,
  READ_STATUSES,
  bookTags,
  books,
  collectionBooks,
  collections,
  dailyGoal,
  notes,
  pageLogs,
  pauses,
  reads,
  sessions,
  yearlyGoals,
} from '../schema.ts';
import { downloadCover, saveCover } from './covers.ts';
import { DAILY_GOAL_ID } from './goals.ts';

const DB_ENTRY = 'new_bookmory.db';
const IMAGES_DIR = 'images/books/';
const QUOTE_NOTE_TYPE = 'BOOK_CONTENT';
const PAGE_GOAL_CONDITION = 'page';

const text = z.string().nullish().transform((v) => v ?? '');
/** Bookmory writes 0 or null for "not set". */
const optionalNumber = z.number().nullish().transform((v) => v || null);

const backupRead = z.object({
  nth: z.number(),
  status: z.enum(READ_STATUSES),
  start: z.number(),
  end: optionalNumber,
  star: optionalNumber,
  comment: text,
  page: z.number(),
  total_page: z.number(),
  page_log_list: z.array(z.object({ page: z.number(), created_at: z.number() })),
  read_timer_list: z.array(z.object({ read_started_at: z.number(), elapsed_sec: z.number() })),
  read_pause_list: z.array(z.object({ start: z.number(), end: optionalNumber })),
});

const backupBook = z.object({
  image: text,
  title: z.string(),
  authors: z.array(z.string()),
  translators: z.array(z.string()),
  publisher: text,
  isbn: text,
  publication_date: text,
  language: text,
  description: text,
  link: text,
  tags: text,
  book_type: z.enum(BOOK_TYPES),
  page_type: z.enum(PAGE_TYPES),
  total_page: z.number(),
  real_total_page: z.number(),
  wishlist: z.boolean(),
  not_owned: z.boolean(),
  collection_keys: z.array(z.string()),
  reads: z.array(backupRead),
  created_at: z.number(),
  updated_at: z.number(),
});

const backupNote = z.object({
  bid: z.string(),
  type: z.string(),
  content_quill: z.string(),
  page: optionalNumber,
  like: z.boolean().nullish().transform((v) => v ?? false),
  created_at: z.number(),
  updated_at: z.number(),
});

const backupCollection = z.object({ name: z.string() });
const backupGoal = z.object({ condition: z.string(), goal: z.number() });
const backupYearlyGoal = z.object({ year: z.number(), goal: z.number() });
const quillDelta = z.array(z.object({ insert: z.unknown() }));

function readBackup(bytes: Uint8Array) {
  let files: ReturnType<typeof unzipSync>;
  try {
    files = unzipSync(bytes);
  } catch {
    throw new HttpError(400, 'Not a Bookmory backup');
  }
  const dbFile = files[DB_ENTRY];
  if (!dbFile) throw new HttpError(400, 'Not a Bookmory backup');

  const source = new Database(Buffer.from(dbFile));
  const rows = source.prepare('SELECT store, key, value FROM entry WHERE COALESCE(deleted, 0) = 0').all() as {
    store: string;
    key: string | number;
    value: string;
  }[];
  source.close();

  const store = <T extends z.ZodType>(name: string, schema: T) =>
    rows
      .filter((row) => row.store === name)
      .map((row) => {
        const parsed = schema.safeParse(JSON.parse(row.value));
        if (!parsed.success) throw new HttpError(400, `Unreadable ${name} entry in the backup`);
        return { sourceKey: String(row.key), ...(parsed.data as z.output<T> & object) };
      });

  return {
    files,
    books: store('books', backupBook),
    notes: store('notes', backupNote),
    collections: store('collections', backupCollection),
    goals: store('goal', backupGoal),
    yearlyGoals: store('yearly_goal', backupYearlyGoal),
  };
}

export async function importBackup(ctx: Context, bytes: Uint8Array) {
  const backup = readBackup(bytes);
  const { db } = ctx;
  const counts = { books: 0, notes: 0, collections: 0, skipped: 0 };
  const covers: { bookId: number; image: string }[] = [];

  db.transaction(() => {
    const collectionIds = new Map<string, number>();
    for (const { sourceKey, name } of backup.collections) {
      const existing = db.select().from(collections).where(eq(collections.sourceKey, sourceKey)).get();
      if (existing) counts.skipped++;
      else counts.collections++;
      const { id } = existing ?? db.insert(collections).values({ sourceKey, name }).returning().get();
      collectionIds.set(sourceKey, id);
    }

    for (const book of backup.books) {
      if (db.select().from(books).where(eq(books.sourceKey, book.sourceKey)).get()) {
        counts.skipped++;
        continue;
      }
      const { id: bookId } = db
        .insert(books)
        .values({
          sourceKey: book.sourceKey,
          title: book.title,
          authors: book.authors,
          translators: book.translators,
          publisher: book.publisher,
          isbn: book.isbn,
          publicationDate: book.publication_date,
          language: book.language,
          description: book.description,
          link: book.link,
          bookType: book.book_type,
          pageType: book.page_type,
          totalPage: book.total_page,
          realTotalPage: book.real_total_page,
          wishlist: book.wishlist,
          owned: !book.not_owned,
          createdAt: book.created_at,
          updatedAt: book.updated_at,
        })
        .returning({ id: books.id })
        .get();
      counts.books++;
      covers.push({ bookId, image: book.image });

      const tags = book.tags.split('#').map((t) => t.trim()).filter(Boolean);
      for (const name of new Set(tags)) db.insert(bookTags).values({ bookId, name }).run();
      for (const key of book.collection_keys) {
        const collectionId = collectionIds.get(key);
        if (collectionId) db.insert(collectionBooks).values({ collectionId, bookId }).run();
      }

      for (const read of book.reads) {
        const { id: readId } = db
          .insert(reads)
          .values({
            bookId,
            nth: read.nth,
            status: read.status,
            start: read.start,
            end: read.end,
            star: read.star,
            comment: read.comment,
            page: read.status === 'DONE' ? read.total_page : read.page,
          })
          .returning({ id: reads.id })
          .get();
        for (const log of read.page_log_list) {
          db.insert(pageLogs).values({ readId, page: log.page, createdAt: log.created_at }).run();
        }
        for (const timer of read.read_timer_list) {
          db.insert(sessions).values({ readId, startedAt: timer.read_started_at, elapsedSec: timer.elapsed_sec }).run();
        }
        for (const pause of read.read_pause_list) {
          db.insert(pauses).values({ readId, start: pause.start, end: pause.end }).run();
        }
      }
    }

    for (const note of backup.notes) {
      const exists = db.select().from(notes).where(eq(notes.sourceKey, note.sourceKey)).get();
      const book = db.select().from(books).where(eq(books.sourceKey, note.bid)).get();
      if (exists || !book) {
        counts.skipped++;
        continue;
      }
      const content = quillDelta
        .parse(JSON.parse(note.content_quill))
        .map((op) => (typeof op.insert === 'string' ? op.insert : ''))
        .join('')
        .trim();
      db.insert(notes)
        .values({
          sourceKey: note.sourceKey,
          bookId: book.id,
          type: note.type === QUOTE_NOTE_TYPE ? 'QUOTE' : 'THOUGHT',
          content,
          page: note.page,
          liked: note.like,
          createdAt: note.created_at,
          updatedAt: note.updated_at,
        })
        .run();
      counts.notes++;
    }

    // Goals already set on the server win over the backup's.
    for (const goal of backup.goals) {
      db.insert(dailyGoal)
        .values({ id: DAILY_GOAL_ID, condition: goal.condition === PAGE_GOAL_CONDITION ? 'page' : 'minute', target: goal.goal })
        .onConflictDoNothing()
        .run();
    }
    for (const goal of backup.yearlyGoals) {
      db.insert(yearlyGoals).values({ year: goal.year, target: goal.goal }).onConflictDoNothing().run();
    }
  });

  await Promise.all(
    covers.map(async ({ bookId, image }) => {
      if (URL.canParse(image) && image.startsWith('http')) return downloadCover(ctx, bookId, image);
      // Local images are stored as an app path; the zip keeps only the file under images/books.
      const file = image ? backup.files[IMAGES_DIR + posix.basename(image)] : undefined;
      const type = posix.extname(image).slice(1).toLowerCase();
      if (file) await saveCover(ctx, bookId, file, `image/${type === 'jpg' ? 'jpeg' : type}`);
    }),
  );
  return counts;
}
