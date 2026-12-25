import { and, desc, eq, getTableColumns, isNull } from 'drizzle-orm';
import type { z } from 'zod';
import { type Context, HttpError } from '../context.ts';
import type { newNote, noteFilter, notePatch } from '../inputs.ts';
import { books, notes } from '../schema.ts';
import { findBook } from './books.ts';

function selectNotes({ db }: Context) {
  const { sourceKey, deletedAt, ...columns } = getTableColumns(notes);
  return db
    .select({ ...columns, bookTitle: books.title })
    .from(notes)
    .innerJoin(books, and(eq(books.id, notes.bookId), isNull(books.deletedAt), isNull(notes.deletedAt)));
}

function getNote(ctx: Context, id: number) {
  const note = selectNotes(ctx).where(eq(notes.id, id)).get();
  if (!note) throw new HttpError(404, 'Note not found');
  return note;
}

export function listNotes(ctx: Context, filter: z.infer<typeof noteFilter>) {
  const q = filter.q?.toLocaleLowerCase();
  return selectNotes(ctx)
    .orderBy(desc(notes.createdAt))
    .all()
    .filter(
      (note) =>
        (!q || [note.content, note.bookTitle].some((value) => value.toLocaleLowerCase().includes(q))) &&
        (!filter.bookId || note.bookId === filter.bookId) &&
        (filter.liked === undefined || note.liked === filter.liked),
    );
}

export function createNote(ctx: Context, input: z.infer<typeof newNote>) {
  findBook(ctx, input.bookId);
  const now = Date.now();
  const { id } = ctx.db
    .insert(notes)
    .values({ ...input, createdAt: now, updatedAt: now })
    .returning({ id: notes.id })
    .get();
  return getNote(ctx, id);
}

export function updateNote(ctx: Context, id: number, patch: z.infer<typeof notePatch>) {
  getNote(ctx, id);
  ctx.db
    .update(notes)
    .set({ ...patch, updatedAt: Date.now() })
    .where(eq(notes.id, id))
    .run();
  return getNote(ctx, id);
}

export function deleteNote(ctx: Context, id: number) {
  getNote(ctx, id);
  ctx.db.update(notes).set({ deletedAt: Date.now() }).where(eq(notes.id, id)).run();
}
