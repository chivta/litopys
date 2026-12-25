import { writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { eq } from 'drizzle-orm';
import type { Context } from '../context.ts';
import { books } from '../schema.ts';

export const USER_AGENT = 'Litopys/1.0';
export const MAX_COVER_BYTES = 10 * 1024 * 1024;
const DOWNLOAD_TIMEOUT_MS = 15_000;

export const coverPath = (ctx: Context, bookId: number) => join(ctx.coversDir, String(bookId));

export async function saveCover(ctx: Context, bookId: number, bytes: Uint8Array, type: string) {
  await writeFile(coverPath(ctx, bookId), bytes);
  ctx.db.update(books).set({ coverType: type }).where(eq(books.id, bookId)).run();
}

/** A cover is optional: any failure leaves the book without one. */
export async function downloadCover(ctx: Context, bookId: number, url: string) {
  try {
    const response = await fetch(url, {
      headers: { 'User-Agent': USER_AGENT },
      signal: AbortSignal.timeout(DOWNLOAD_TIMEOUT_MS),
    });
    const type = response.headers.get('content-type') ?? '';
    if (!response.ok || !type.startsWith('image/')) return;
    const bytes = new Uint8Array(await response.arrayBuffer());
    if (bytes.length > MAX_COVER_BYTES) return;
    await saveCover(ctx, bookId, bytes, type);
  } catch (error) {
    console.warn(`Cover download failed for book ${bookId}:`, (error as Error).message);
  }
}
