import { and, eq, isNull } from 'drizzle-orm';
import { type Context, HttpError } from '../context.ts';
import { collectionBooks, collections } from '../schema.ts';
import { findBook } from './books.ts';
import { loadLibrary } from './library.ts';

const COVERS_PER_COLLECTION = 4;

export function listCollections(ctx: Context) {
  const library = loadLibrary(ctx);
  return ctx.db
    .select()
    .from(collections)
    .where(isNull(collections.deletedAt))
    .all()
    .map(({ id, name }) => {
      const members = library.map((e) => e.book).filter((b) => b.collectionIds.includes(id));
      return {
        id,
        name,
        bookCount: members.length,
        coverBookIds: members
          .filter((b) => b.hasCover)
          .slice(0, COVERS_PER_COLLECTION)
          .map((b) => b.id),
      };
    })
    .sort((a, b) => a.name.localeCompare(b.name, 'uk'));
}

function getCollection(ctx: Context, id: number) {
  const collection = listCollections(ctx).find((c) => c.id === id);
  if (!collection) throw new HttpError(404, 'Collection not found');
  return collection;
}

export function createCollection(ctx: Context, name: string) {
  const { id } = ctx.db.insert(collections).values({ name }).returning({ id: collections.id }).get();
  return getCollection(ctx, id);
}

export function renameCollection(ctx: Context, id: number, name: string) {
  getCollection(ctx, id);
  ctx.db.update(collections).set({ name }).where(eq(collections.id, id)).run();
  return getCollection(ctx, id);
}

export function deleteCollection(ctx: Context, id: number) {
  getCollection(ctx, id);
  ctx.db.update(collections).set({ deletedAt: Date.now() }).where(eq(collections.id, id)).run();
}

export function addToCollection(ctx: Context, collectionId: number, bookId: number) {
  getCollection(ctx, collectionId);
  findBook(ctx, bookId);
  ctx.db.insert(collectionBooks).values({ collectionId, bookId }).onConflictDoNothing().run();
  return getCollection(ctx, collectionId);
}

export function removeFromCollection(ctx: Context, collectionId: number, bookId: number) {
  getCollection(ctx, collectionId);
  ctx.db
    .delete(collectionBooks)
    .where(and(eq(collectionBooks.collectionId, collectionId), eq(collectionBooks.bookId, bookId)))
    .run();
}
