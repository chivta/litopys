import { McpServer } from '@modelcontextprotocol/server';
import { z } from 'zod';
import type { Context } from './context.ts';
import * as input from './inputs.ts';
import { createBook, deleteBook, updateBook } from './services/books.ts';
import { searchCatalog } from './services/catalog.ts';
import { addToCollection, listCollections } from './services/collections.ts';
import { setDailyGoal, setYearlyGoal } from './services/goals.ts';
import { getBook, listBooks } from './services/library.ts';
import { createNote, listNotes } from './services/notes.ts';
import { addProgress, addSession, startRead, updateRead } from './services/reads.ts';
import { home, stats } from './services/stats.ts';

const id = z.number().int().positive();

export function mcpServer(ctx: Context) {
  const server = new McpServer({ name: 'litopys', version: '1.0.0' });

  function tool<Schema extends z.ZodObject>(
    name: string,
    description: string,
    inputSchema: Schema,
    run: (args: z.output<Schema>) => unknown,
  ) {
    server.registerTool(name, { description, inputSchema: inputSchema as z.ZodObject }, async (args) => ({
      content: [{ type: 'text', text: JSON.stringify(await run(args as z.output<Schema>)) }],
    }));
  }

  tool('search_library', 'List books in the library, with optional filters', input.bookFilter, (args) =>
    listBooks(ctx, args),
  );
  tool('get_book', 'A book with its reads, notes and reading speed', z.object({ id }), (args) => getBook(ctx, args.id));
  tool('search_catalog', 'Search Open Library by title, author or ISBN', input.catalogQuery, ({ q }) => searchCatalog(q));
  tool('add_book', 'Add a book to the library', input.newBook, (args) => createBook(ctx, args));
  tool('update_book', "Change a book's details, tags or series", input.bookPatch.extend({ id }), ({ id, ...patch }) =>
    updateBook(ctx, id, patch),
  );
  tool(
    'delete_book',
    'Permanently delete a book with its cover, reads, sessions and notes. This cannot be undone',
    z.object({ id }),
    async (args) => {
      await deleteBook(ctx, args.id);
      return { deleted: args.id };
    },
  );
  tool(
    'start_reading',
    'Start a read, or a reread of a finished or given up book',
    input.newRead.extend({ bookId: id }),
    ({ bookId, ...args }) => startRead(ctx, bookId, args),
  );
  tool(
    'log_progress',
    'Record the page reached, in the units of the book. readId comes from get_book; timestamps are epoch milliseconds',
    input.progress.extend({ readId: id }),
    ({ readId, ...args }) => addProgress(ctx, readId, args),
  );
  tool(
    'log_session',
    'Record a timed reading session; startedAt is epoch milliseconds',
    input.session.extend({ readId: id }),
    ({ readId, ...args }) => addSession(ctx, readId, args),
  );
  tool(
    'set_read_status',
    'Pause, resume, finish or give up a read, with optional star rating (0-5) and comment',
    input.readPatch.extend({ readId: id }),
    ({ readId, ...patch }) => updateRead(ctx, readId, patch),
  );
  tool('list_notes', 'Quotes and thoughts, with optional filters', input.noteFilter, (args) => listNotes(ctx, args));
  tool('add_note', 'Add a quote or thought to a book', input.newNote, (args) => createNote(ctx, args));
  tool('list_collections', 'All collections', z.object({}), () => listCollections(ctx));
  tool('add_to_collection', 'Put a book into a collection', z.object({ collectionId: id, bookId: id }), (args) =>
    addToCollection(ctx, args.collectionId, args.bookId),
  );
  tool('get_stats', 'Reading statistics for a year, the current one by default', input.statsQuery, ({ year }) =>
    stats(ctx, year),
  );
  tool('get_today', "Today's progress, streak, current books and goals", z.object({}), () => home(ctx));
  tool(
    'set_goal',
    'Set the daily goal (null removes it) and/or the goal of books for a year',
    z.object({
      daily: input.dailyGoalInput.optional(),
      yearly: input.yearlyGoalInput.extend({ year: input.year }).optional(),
    }),
    ({ daily, yearly }) => {
      const afterDaily = daily === undefined ? undefined : setDailyGoal(ctx, daily);
      return yearly ? setYearlyGoal(ctx, yearly.year, yearly.target) : afterDaily;
    },
  );

  return server;
}
