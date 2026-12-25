import { and, desc, eq, isNull } from 'drizzle-orm';
import type { z } from 'zod';
import { type Context, HttpError } from '../context.ts';
import type { newRead, progress, readPatch, session } from '../inputs.ts';
import { pageLogs, pauses, reads, sessions } from '../schema.ts';
import { findBook, touchBook } from './books.ts';
import { getBook } from './library.ts';

const MS_PER_SECOND = 1000;

function findRead(ctx: Context, id: number) {
  const read = ctx.db.select().from(reads).where(and(eq(reads.id, id), isNull(reads.deletedAt))).get();
  if (!read) throw new HttpError(404, 'Read not found');
  findBook(ctx, read.bookId);
  return read;
}

/** Records a page position and makes the newest log the read's current page. */
function logPage({ db }: Context, readId: number, page: number, createdAt: number) {
  db.insert(pageLogs).values({ readId, page, createdAt }).run();
  const newest = db
    .select()
    .from(pageLogs)
    .where(eq(pageLogs.readId, readId))
    .orderBy(desc(pageLogs.createdAt), desc(pageLogs.id))
    .get()!;
  db.update(reads).set({ page: newest.page }).where(eq(reads.id, readId)).run();
}

export function startRead(ctx: Context, bookId: number, input: z.infer<typeof newRead>) {
  findBook(ctx, bookId);
  const latest = ctx.db
    .select()
    .from(reads)
    .where(and(eq(reads.bookId, bookId), isNull(reads.deletedAt)))
    .orderBy(desc(reads.nth), desc(reads.id))
    .get();
  if (latest?.status === 'READING' || latest?.status === 'PAUSE') {
    throw new HttpError(409, 'This book is already being read');
  }
  ctx.db
    .insert(reads)
    .values({ bookId, nth: (latest?.nth ?? 0) + 1, status: 'READING', start: input.start ?? Date.now() })
    .run();
  touchBook(ctx, bookId);
  return getBook(ctx, bookId);
}

export function updateRead(ctx: Context, id: number, patch: z.infer<typeof readPatch>) {
  const read = findRead(ctx, id);
  const book = findBook(ctx, read.bookId);
  const status = patch.status ?? read.status;
  const now = Date.now();
  const closed = status === 'DONE' || status === 'GIVE_UP';
  const end = closed ? (patch.end ?? read.end ?? now) : null;

  ctx.db.transaction(() => {
    ctx.db
      .update(reads)
      .set({ status, start: patch.start, end, star: patch.star === 0 ? null : patch.star, comment: patch.comment })
      .where(eq(reads.id, id))
      .run();
    if (patch.status && patch.status !== read.status) {
      if (status === 'PAUSE') {
        ctx.db.insert(pauses).values({ readId: id, start: now }).run();
      } else {
        ctx.db.update(pauses).set({ end: now }).where(and(eq(pauses.readId, id), isNull(pauses.end))).run();
      }
      if (status === 'DONE' && book.totalPage > 0 && read.page !== book.totalPage) {
        logPage(ctx, id, book.totalPage, end!);
      }
    }
    touchBook(ctx, book.id);
  });
  return getBook(ctx, book.id);
}

export function deleteRead(ctx: Context, id: number) {
  const { bookId } = findRead(ctx, id);
  ctx.db.update(reads).set({ deletedAt: Date.now() }).where(eq(reads.id, id)).run();
  touchBook(ctx, bookId);
  return getBook(ctx, bookId);
}

export function addProgress(ctx: Context, readId: number, input: z.infer<typeof progress>) {
  const { bookId } = findRead(ctx, readId);
  ctx.db.transaction(() => {
    logPage(ctx, readId, input.page, input.at ?? Date.now());
    touchBook(ctx, bookId);
  });
  return getBook(ctx, bookId);
}

export function addSession(ctx: Context, readId: number, input: z.infer<typeof session>) {
  const { bookId } = findRead(ctx, readId);
  const { startedAt, elapsedSec, page } = input;
  ctx.db.transaction(() => {
    ctx.db.insert(sessions).values({ readId, startedAt, elapsedSec }).run();
    if (page !== undefined) logPage(ctx, readId, page, startedAt + elapsedSec * MS_PER_SECOND);
    touchBook(ctx, bookId);
  });
  return getBook(ctx, bookId);
}
