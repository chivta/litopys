import type { Context } from '../context.ts';
import { addDays, currentStreak, daySpan, longestStreak, pagesByDay } from './days.ts';
import { getDailyGoal, getGoals } from './goals.ts';
import { type Book, type LibraryEntry, loadLibrary, readingPace } from './library.ts';

const UP_NEXT_LIMIT = 10;
const TOP_LIMIT = 10;
const DAYS_PER_WEEK = 7;
const MONTHS_PER_YEAR = 12;

/** What happened on each day: pages, timed seconds, books touched and books finished. */
function activity(ctx: Context, library: LibraryEntry[]) {
  const days = new Map<string, { pages: number; seconds: number; bookIds: Set<number>; finishedBookIds: Set<number> }>();
  const dayEntry = (date: string) => {
    let day = days.get(date);
    if (!day) {
      day = { pages: 0, seconds: 0, bookIds: new Set(), finishedBookIds: new Set() };
      days.set(date, day);
    }
    return day;
  };
  for (const { book, reads } of library) {
    for (const [date, pages] of pagesByDay(ctx, book, reads)) {
      const day = dayEntry(date);
      day.pages += pages;
      day.bookIds.add(book.id);
    }
    for (const read of reads) {
      for (const session of read.sessions) {
        const day = dayEntry(ctx.dayOf(session.startedAt));
        day.seconds += session.elapsedSec;
        day.bookIds.add(book.id);
      }
      if (read.status === 'DONE' && read.end !== null) {
        const day = dayEntry(ctx.dayOf(read.end));
        day.bookIds.add(book.id);
        day.finishedBookIds.add(book.id);
      }
    }
  }
  return days;
}

/** Days with a page log or a session; finishing a book alone does not extend a streak. */
function streakDaySet(ctx: Context, library: LibraryEntry[]) {
  return new Set(
    library
      .flatMap((e) => e.reads)
      .flatMap((r) => [...r.pageLogs.map((l) => l.createdAt), ...r.sessions.map((s) => s.startedAt)])
      .map(ctx.dayOf),
  );
}

function finishedReads(ctx: Context, library: LibraryEntry[], year: number) {
  return library.flatMap(({ book, reads }) =>
    reads.flatMap((read) =>
      read.status === 'DONE' && read.end !== null && ctx.dayOf(read.end).startsWith(`${year}-`)
        ? [{ book, read, date: ctx.dayOf(read.end) }]
        : [],
    ),
  );
}

export function home(ctx: Context) {
  const library = loadLibrary(ctx);
  const books = library.map((e) => e.book).sort((a, b) => b.updatedAt - a.updatedAt);
  const today = ctx.dayOf(Date.now());
  const todayActivity = activity(ctx, library).get(today);
  const activeDays = streakDaySet(ctx, library);
  const weekday = (new Date(`${today}T00:00:00Z`).getUTCDay() + DAYS_PER_WEEK - 1) % DAYS_PER_WEEK;
  const monday = addDays(today, -weekday);
  const year = Number(today.slice(0, 4));
  return {
    reading: library
      .filter((e) => e.book.status === 'READING')
      .sort((a, b) => b.book.updatedAt - a.book.updatedAt)
      .map(({ book, reads }) => ({
        ...book,
        readingDay: daySpan(ctx.dayOf(reads[0]!.start), today),
        remainingSec: readingPace(ctx, book, reads).remainingSec,
      })),
    paused: books.filter((b) => b.status === 'PAUSE'),
    givenUp: books.filter((b) => b.status === 'GIVE_UP'),
    upNext: books
      .filter((b) => b.status === 'NOT_STARTED')
      .sort((a, b) => b.createdAt - a.createdAt)
      .slice(0, UP_NEXT_LIMIT),
    today: { pages: Math.round(todayActivity?.pages ?? 0), seconds: todayActivity?.seconds ?? 0 },
    dailyGoal: getDailyGoal(ctx),
    streakDays: currentStreak(activeDays, today),
    week: Array.from({ length: DAYS_PER_WEEK }, (_, i) => {
      const date = addDays(monday, i);
      return { date, read: activeDays.has(date) };
    }),
    yearGoal: {
      year,
      target: getGoals(ctx).yearly.find((g) => g.year === year)?.target ?? null,
      done: finishedReads(ctx, library, year).length,
    },
  };
}

export function calendar(ctx: Context, month: string) {
  const library = loadLibrary(ctx);
  const days = [...activity(ctx, library)]
    .filter(([date]) => date.startsWith(`${month}-`))
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([date, day]) => ({
      date,
      pages: Math.round(day.pages),
      seconds: day.seconds,
      bookIds: [...day.bookIds],
      finishedBookIds: [...day.finishedBookIds],
    }));
  const ids = new Set(days.flatMap((d) => d.bookIds));
  return { days, books: library.map((e) => e.book).filter((b) => ids.has(b.id)) };
}

function tally<T>(values: T[]) {
  const counts = new Map<T, number>();
  for (const value of values) counts.set(value, (counts.get(value) ?? 0) + 1);
  return [...counts].sort(([, a], [, b]) => b - a);
}

export function stats(ctx: Context, requestedYear?: number) {
  const library = loadLibrary(ctx);
  const currentYear = Number(ctx.dayOf(Date.now()).slice(0, 4));
  const year = requestedYear ?? currentYear;
  const days = activity(ctx, library);
  const yearDays = [...days].filter(([date]) => date.startsWith(`${year}-`));
  const finished = finishedReads(ctx, library, year);
  const stars = finished.flatMap(({ read }) => (read.star === null ? [] : [read.star]));
  const finishedBooks: Book[] = finished.map((f) => f.book);
  const sum = (values: number[]) => values.reduce((a, b) => a + b, 0);

  return {
    year,
    years: [...new Set([currentYear, ...[...days.keys()].map((date) => Number(date.slice(0, 4)))])].sort((a, b) => a - b),
    finished: finished.length,
    pages: Math.round(sum(yearDays.map(([, d]) => d.pages))),
    seconds: sum(yearDays.map(([, d]) => d.seconds)),
    averageStar: stars.length ? sum(stars) / stars.length : null,
    longestStreak: longestStreak([...streakDaySet(ctx, library)].filter((date) => date.startsWith(`${year}-`))),
    months: Array.from({ length: MONTHS_PER_YEAR }, (_, i) => {
      const prefix = `${year}-${String(i + 1).padStart(2, '0')}-`;
      const monthDays = yearDays.filter(([date]) => date.startsWith(prefix));
      return {
        month: i + 1,
        finished: finished.filter((f) => f.date.startsWith(prefix)).length,
        pages: Math.round(sum(monthDays.map(([, d]) => d.pages))),
        seconds: sum(monthDays.map(([, d]) => d.seconds)),
      };
    }),
    topTags: tally(finishedBooks.flatMap((b) => b.tags))
      .slice(0, TOP_LIMIT)
      .map(([name, count]) => ({ name, count })),
    topAuthors: tally(finishedBooks.flatMap((b) => b.authors))
      .slice(0, TOP_LIMIT)
      .map(([name, count]) => ({ name, count })),
    stars: tally(stars)
      .map(([star, count]) => ({ star, count }))
      .sort((a, b) => a.star - b.star),
    bookTypes: tally(finishedBooks.map((b) => b.bookType)).map(([type, count]) => ({ type, count })),
  };
}
