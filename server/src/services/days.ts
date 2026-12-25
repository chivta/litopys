import type { Context } from '../context.ts';
import { type Book, type LibraryEntry, pageScale } from './library.ts';

const MS_PER_DAY = 24 * 60 * 60 * 1000;

export function addDays(date: string, days: number) {
  const next = new Date(`${date}T00:00:00Z`);
  next.setUTCDate(next.getUTCDate() + days);
  return next.toISOString().slice(0, 10);
}

/** Calendar days from one date to another, counting both. */
export function daySpan(from: string, to: string) {
  return (Date.parse(to) - Date.parse(from)) / MS_PER_DAY + 1;
}

export function pagesByDay(ctx: Context, book: Book, reads: LibraryEntry['reads']) {
  const scale = pageScale(book);
  const days = new Map<string, number>();
  for (const read of reads) {
    let previous = 0;
    for (const log of read.pageLogs) {
      const day = ctx.dayOf(log.createdAt);
      days.set(day, (days.get(day) ?? 0) + Math.max(log.page - previous, 0) * scale);
      previous = log.page;
    }
  }
  return days;
}

export function currentStreak(activeDays: Set<string>, today: string) {
  let day = activeDays.has(today) ? today : addDays(today, -1);
  let length = 0;
  while (activeDays.has(day)) {
    length++;
    day = addDays(day, -1);
  }
  return length;
}

export function longestStreak(activeDays: string[]) {
  let longest = 0;
  let length = 0;
  let previous = '';
  for (const day of activeDays.toSorted()) {
    length = previous && addDays(previous, 1) === day ? length + 1 : 1;
    longest = Math.max(longest, length);
    previous = day;
  }
  return longest;
}
