import { asc, count, eq } from 'drizzle-orm';
import type { Context } from '../context.ts';
import { bookTags, books, series } from '../schema.ts';

export function listTags({ db }: Context) {
  return db
    .select({ name: bookTags.name, bookCount: count() })
    .from(bookTags)
    .groupBy(bookTags.name)
    .orderBy(asc(bookTags.name))
    .all();
}

export function listSeries({ db }: Context) {
  return db
    .select({ id: series.id, name: series.name, bookCount: count() })
    .from(series)
    .innerJoin(books, eq(books.seriesId, series.id))
    .groupBy(series.id)
    .orderBy(asc(series.name))
    .all();
}
