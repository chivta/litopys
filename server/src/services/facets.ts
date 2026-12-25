import { and, asc, count, eq, isNull } from 'drizzle-orm';
import type { Context } from '../context.ts';
import { bookTags, books, series } from '../schema.ts';

export function listTags({ db }: Context) {
  return db
    .select({ name: bookTags.name, bookCount: count() })
    .from(bookTags)
    .innerJoin(books, and(eq(books.id, bookTags.bookId), isNull(books.deletedAt)))
    .groupBy(bookTags.name)
    .orderBy(asc(bookTags.name))
    .all();
}

export function listSeries({ db }: Context) {
  return db
    .select({ id: series.id, name: series.name, bookCount: count() })
    .from(series)
    .innerJoin(books, and(eq(books.seriesId, series.id), isNull(books.deletedAt)))
    .groupBy(series.id)
    .orderBy(asc(series.name))
    .all();
}
