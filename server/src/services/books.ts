import { rm } from 'node:fs/promises';
import { eq } from 'drizzle-orm';
import type { z } from 'zod';
import { type Context, HttpError } from '../context.ts';
import type { bookPatch, newBook } from '../inputs.ts';
import { bookTags, books, series } from '../schema.ts';
import { coverPath, downloadCover } from './covers.ts';
import { getBook } from './library.ts';

export function findBook({ db }: Context, id: number) {
  const book = db.select().from(books).where(eq(books.id, id)).get();
  if (!book) throw new HttpError(404, 'Book not found');
  return book;
}

export function touchBook({ db }: Context, id: number) {
  db.update(books).set({ updatedAt: Date.now() }).where(eq(books.id, id)).run();
}

function setTags({ db }: Context, bookId: number, tags: string[]) {
  db.delete(bookTags).where(eq(bookTags.bookId, bookId)).run();
  for (const name of new Set(tags)) db.insert(bookTags).values({ bookId, name }).run();
}

function seriesIdFor({ db }: Context, name: string) {
  db.insert(series).values({ name }).onConflictDoNothing().run();
  return db.select().from(series).where(eq(series.name, name)).get()!.id;
}

export async function createBook(ctx: Context, input: z.infer<typeof newBook>) {
  const { tags = [], seriesName, coverUrl, ...fields } = input;
  const now = Date.now();
  const id = ctx.db.transaction(() => {
    const { id } = ctx.db
      .insert(books)
      .values({ ...fields, seriesId: seriesName ? seriesIdFor(ctx, seriesName) : null, createdAt: now, updatedAt: now })
      .returning({ id: books.id })
      .get();
    setTags(ctx, id, tags);
    return id;
  });
  if (coverUrl) await downloadCover(ctx, id, coverUrl);
  return getBook(ctx, id);
}

export function updateBook(ctx: Context, id: number, patch: z.infer<typeof bookPatch>) {
  const { tags, seriesName, ...fields } = patch;
  findBook(ctx, id);
  ctx.db.transaction(() => {
    const seriesId = seriesName === undefined ? undefined : seriesName === null ? null : seriesIdFor(ctx, seriesName);
    ctx.db
      .update(books)
      .set({ ...fields, seriesId, updatedAt: Date.now() })
      .where(eq(books.id, id))
      .run();
    if (tags) setTags(ctx, id, tags);
  });
  return getBook(ctx, id);
}

export async function deleteBook(ctx: Context, id: number) {
  findBook(ctx, id);
  ctx.db.delete(books).where(eq(books.id, id)).run();
  await rm(coverPath(ctx, id), { force: true });
}
