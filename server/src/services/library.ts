import { and, asc, desc, eq, isNull } from 'drizzle-orm';
import type { z } from 'zod';
import { type Context, HttpError } from '../context.ts';
import type { bookFilter } from '../inputs.ts';
import { bookTags, books, collectionBooks, collections, notes, pageLogs, pauses, reads, series, sessions } from '../schema.ts';
import { pagesByDay } from './days.ts';

const SECONDS_PER_MINUTE = 60;

/** Every book with its derived fields and its reads, newest first. One user, so the library fits in memory. */
export function loadLibrary({ db }: Context) {
  const logsByRead = Map.groupBy(db.select().from(pageLogs).orderBy(asc(pageLogs.createdAt), asc(pageLogs.id)).all(), (l) => l.readId);
  const sessionsByRead = Map.groupBy(db.select().from(sessions).orderBy(asc(sessions.startedAt)).all(), (s) => s.readId);
  const pausesByRead = Map.groupBy(db.select().from(pauses).orderBy(asc(pauses.start)).all(), (p) => p.readId);
  const readsByBook = Map.groupBy(db.select().from(reads).where(isNull(reads.deletedAt)).orderBy(desc(reads.nth), desc(reads.id)).all(), (r) => r.bookId);
  const tagsByBook = Map.groupBy(db.select().from(bookTags).orderBy(asc(bookTags.name)).all(), (t) => t.bookId);
  const memberships = db
    .select({ bookId: collectionBooks.bookId, collectionId: collectionBooks.collectionId })
    .from(collectionBooks)
    .innerJoin(collections, eq(collections.id, collectionBooks.collectionId))
    .where(isNull(collections.deletedAt))
    .all();
  const membershipsByBook = Map.groupBy(memberships, (m) => m.bookId);
  const seriesNames = new Map(db.select().from(series).all().map((s) => [s.id, s.name]));

  return db
    .select()
    .from(books)
    .where(isNull(books.deletedAt))
    .all()
    .map((row) => {
      const { sourceKey, coverType, seriesId, seriesNumber, deletedAt, ...fields } = row;
      const bookReads = (readsByBook.get(row.id) ?? []).map(({ bookId, deletedAt, ...read }) => {
        const readSessions = sessionsByRead.get(read.id) ?? [];
        return {
          ...read,
          totalSec: readSessions.reduce((sum, s) => sum + s.elapsedSec, 0),
          pageLogs: (logsByRead.get(read.id) ?? []).map(({ readId, ...log }) => log),
          sessions: readSessions.map(({ readId, ...session }) => session),
          pauses: (pausesByRead.get(read.id) ?? []).map(({ readId, ...pause }) => pause),
        };
      });
      const latest = bookReads.at(0);
      const currentPage = latest?.page ?? 0;
      const book = {
        ...fields,
        hasCover: coverType !== null,
        series: seriesId === null ? null : { id: seriesId, name: seriesNames.get(seriesId)!, number: seriesNumber },
        tags: (tagsByBook.get(row.id) ?? []).map((t) => t.name),
        collectionIds: (membershipsByBook.get(row.id) ?? []).map((m) => m.collectionId),
        status: latest?.status ?? ('NOT_STARTED' as const),
        currentPage,
        progress: row.totalPage > 0 ? Math.min(currentPage / row.totalPage, 1) : latest?.status === 'DONE' ? 1 : 0,
        star: bookReads.find((r) => r.end !== null)?.star ?? null,
      };
      return { book, reads: bookReads };
    });
}

export type LibraryEntry = ReturnType<typeof loadLibrary>[number];
export type Book = LibraryEntry['book'];

const SORTS: Record<z.infer<typeof bookFilter>['sort'], (a: Book, b: Book) => number> = {
  updated: (a, b) => b.updatedAt - a.updatedAt,
  added: (a, b) => b.createdAt - a.createdAt,
  title: (a, b) => a.title.localeCompare(b.title, 'uk'),
  author: (a, b) => (a.authors[0] ?? '').localeCompare(b.authors[0] ?? '', 'uk') || a.title.localeCompare(b.title, 'uk'),
  star: (a, b) => (b.star ?? -1) - (a.star ?? -1),
};

export function listBooks(ctx: Context, filter: z.infer<typeof bookFilter>): Book[] {
  const q = filter.q?.toLocaleLowerCase();
  return loadLibrary(ctx)
    .map((entry) => entry.book)
    .filter(
      (book) =>
        (!filter.status || book.status === filter.status) &&
        (!q || [book.title, ...book.authors, book.isbn].some((value) => value.toLocaleLowerCase().includes(q))) &&
        (!filter.tag || book.tags.includes(filter.tag)) &&
        (!filter.collectionId || book.collectionIds.includes(filter.collectionId)) &&
        (!filter.seriesId || book.series?.id === filter.seriesId) &&
        (filter.wishlist === undefined || book.wishlist === filter.wishlist),
    )
    .sort(SORTS[filter.sort]);
}

export function getBook(ctx: Context, id: number) {
  const entry = loadLibrary(ctx).find((e) => e.book.id === id);
  if (!entry) throw new HttpError(404, 'Book not found');
  const { book, reads: bookReads } = entry;

  const bookNotes = ctx.db
    .select()
    .from(notes)
    .where(and(eq(notes.bookId, id), isNull(notes.deletedAt)))
    .orderBy(desc(notes.createdAt))
    .all()
    .map(({ sourceKey, deletedAt, ...note }) => ({ ...note, bookTitle: book.title }));

  return {
    ...book,
    reads: bookReads,
    notes: bookNotes,
    ...readingPace(ctx, book, bookReads),
  };
}

export function readingPace(ctx: Context, book: Book, bookReads: LibraryEntry['reads']) {
  // Speed is measured over the days that have both timed seconds and pages.
  const pages = pagesByDay(ctx, book, bookReads);
  const seconds = new Map<string, number>();
  for (const s of bookReads.flatMap((r) => r.sessions)) {
    const day = ctx.dayOf(s.startedAt);
    seconds.set(day, (seconds.get(day) ?? 0) + s.elapsedSec);
  }
  let timedPages = 0;
  let timedSeconds = 0;
  for (const [day, daySeconds] of seconds) {
    const dayPages = pages.get(day);
    if (!dayPages || !daySeconds) continue;
    timedPages += dayPages;
    timedSeconds += daySeconds;
  }
  const pagesPerMinute = timedSeconds ? (timedPages / timedSeconds) * SECONDS_PER_MINUTE : null;
  const pagesLeft = Math.max(book.totalPage - book.currentPage, 0) * pageScale(book);

  return {
    pagesPerMinute,
    remainingSec:
      pagesPerMinute && book.status !== 'DONE' ? Math.round((pagesLeft / pagesPerMinute) * SECONDS_PER_MINUTE) : null,
  };
}

/** Converts a book's progress units (percent, chapters) into paper pages. */
export function pageScale(book: Pick<Book, 'pageType' | 'totalPage' | 'realTotalPage'>) {
  return book.pageType !== 'PAGE' && book.totalPage > 0 && book.realTotalPage > 0 ? book.realTotalPage / book.totalPage : 1;
}
