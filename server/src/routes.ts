import { createReadStream } from 'node:fs';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { type Context, HttpError } from './context.ts';
import * as input from './inputs.ts';
import { createBook, deleteBook, findBook, touchBook, updateBook } from './services/books.ts';
import { searchCatalog } from './services/catalog.ts';
import {
  addToCollection,
  createCollection,
  deleteCollection,
  listCollections,
  removeFromCollection,
  renameCollection,
} from './services/collections.ts';
import { MAX_COVER_BYTES, coverPath, saveCover } from './services/covers.ts';
import { listSeries, listTags } from './services/facets.ts';
import { getGoals, setDailyGoal, setYearlyGoal } from './services/goals.ts';
import { importBackup } from './services/import.ts';
import { getBook, listBooks } from './services/library.ts';
import { createNote, deleteNote, listNotes, updateNote } from './services/notes.ts';
import { addProgress, addSession, deleteRead, startRead, updateRead } from './services/reads.ts';
import { calendar, home, stats } from './services/stats.ts';

const MAX_BACKUP_BYTES = 500 * 1024 * 1024;
const NO_CONTENT = 204;

export function registerRoutes(app: FastifyInstance, ctx: Context) {
  const param = (request: FastifyRequest, name = 'id') =>
    input.idParam.parse((request.params as Record<string, string>)[name]);

  app.get('/books', (req) => listBooks(ctx, input.bookFilter.parse(req.query)));
  app.post('/books', (req) => createBook(ctx, input.newBook.parse(req.body)));
  app.get('/books/:id', (req) => getBook(ctx, param(req)));
  app.patch('/books/:id', (req) => updateBook(ctx, param(req), input.bookPatch.parse(req.body)));
  app.delete('/books/:id', async (req, reply) => {
    await deleteBook(ctx, param(req));
    return reply.code(NO_CONTENT).send();
  });

  app.get('/books/:id/cover', (req, reply) => {
    const book = findBook(ctx, param(req));
    if (!book.coverType) throw new HttpError(404, 'This book has no cover');
    return reply.type(book.coverType).send(createReadStream(coverPath(ctx, book.id)));
  });
  app.put('/books/:id/cover', async (req, reply) => {
    const { id } = findBook(ctx, param(req));
    const file = await req.file({ limits: { fileSize: MAX_COVER_BYTES } });
    if (!file?.mimetype.startsWith('image/')) throw new HttpError(400, 'Send an image file');
    await saveCover(ctx, id, await file.toBuffer(), file.mimetype);
    touchBook(ctx, id);
    return reply.code(NO_CONTENT).send();
  });

  app.post('/books/:id/reads', (req) => startRead(ctx, param(req), input.newRead.parse(req.body ?? {})));
  app.patch('/reads/:id', (req) => updateRead(ctx, param(req), input.readPatch.parse(req.body)));
  app.delete('/reads/:id', (req) => deleteRead(ctx, param(req)));
  app.post('/reads/:id/progress', (req) => addProgress(ctx, param(req), input.progress.parse(req.body)));
  app.post('/reads/:id/sessions', (req) => addSession(ctx, param(req), input.session.parse(req.body)));

  app.get('/search', (req) => searchCatalog(input.catalogQuery.parse(req.query).q));

  app.get('/notes', (req) => listNotes(ctx, input.noteFilter.parse(req.query)));
  app.post('/notes', (req) => createNote(ctx, input.newNote.parse(req.body)));
  app.patch('/notes/:id', (req) => updateNote(ctx, param(req), input.notePatch.parse(req.body)));
  app.delete('/notes/:id', (req, reply) => {
    deleteNote(ctx, param(req));
    return reply.code(NO_CONTENT).send();
  });

  app.get('/collections', () => listCollections(ctx));
  app.post('/collections', (req) => createCollection(ctx, input.collectionName.parse(req.body).name));
  app.patch('/collections/:id', (req) => renameCollection(ctx, param(req), input.collectionName.parse(req.body).name));
  app.delete('/collections/:id', (req, reply) => {
    deleteCollection(ctx, param(req));
    return reply.code(NO_CONTENT).send();
  });
  app.put('/collections/:id/books/:bookId', (req, reply) => {
    addToCollection(ctx, param(req), param(req, 'bookId'));
    return reply.code(NO_CONTENT).send();
  });
  app.delete('/collections/:id/books/:bookId', (req, reply) => {
    removeFromCollection(ctx, param(req), param(req, 'bookId'));
    return reply.code(NO_CONTENT).send();
  });

  app.get('/tags', () => listTags(ctx));
  app.get('/series', () => listSeries(ctx));

  app.get('/goals', () => getGoals(ctx));
  app.put('/goals/daily', (req) => setDailyGoal(ctx, input.dailyGoalInput.parse(req.body)));
  app.put('/goals/yearly/:year', (req) =>
    setYearlyGoal(
      ctx,
      input.year.parse((req.params as { year: string }).year),
      input.yearlyGoalInput.parse(req.body).target,
    ),
  );

  app.get('/home', () => home(ctx));
  app.get('/calendar', (req) => calendar(ctx, input.calendarQuery.parse(req.query).month));
  app.get('/stats', (req) => stats(ctx, input.statsQuery.parse(req.query).year));

  app.post('/import', async (req) => {
    const file = await req.file({ limits: { fileSize: MAX_BACKUP_BYTES } });
    if (!file) throw new HttpError(400, 'Send the backup file');
    return importBackup(ctx, await file.toBuffer());
  });
}
