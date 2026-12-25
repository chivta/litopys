import { index, integer, primaryKey, real, sqliteTable, text } from 'drizzle-orm/sqlite-core';

export const STATUSES = ['NOT_STARTED', 'READING', 'PAUSE', 'DONE', 'GIVE_UP'] as const;
export const READ_STATUSES = ['READING', 'PAUSE', 'DONE', 'GIVE_UP'] as const;
export const PAGE_TYPES = ['PAGE', 'PERCENT', 'CHAPTER'] as const;
export const BOOK_TYPES = ['paperBook', 'hardCover', 'pocketBook', 'eBook', 'audioBook'] as const;
export const NOTE_TYPES = ['QUOTE', 'THOUGHT'] as const;
export const GOAL_CONDITIONS = ['page', 'minute'] as const;

const id = () => integer().primaryKey({ autoIncrement: true });
const deletedAt = () => integer('deleted_at');
const bookRef = () =>
  integer('book_id')
    .notNull()
    .references(() => books.id, { onDelete: 'cascade' });
const readRef = () =>
  integer('read_id')
    .notNull()
    .references(() => reads.id, { onDelete: 'cascade' });

export const series = sqliteTable('series', {
  id: id(),
  name: text().notNull().unique(),
});

export const books = sqliteTable('books', {
  id: id(),
  sourceKey: text('source_key').unique(),
  title: text().notNull(),
  authors: text({ mode: 'json' }).$type<string[]>().notNull().default([]),
  translators: text({ mode: 'json' }).$type<string[]>().notNull().default([]),
  publisher: text().notNull().default(''),
  isbn: text().notNull().default(''),
  publicationDate: text('publication_date').notNull().default(''),
  language: text().notNull().default(''),
  description: text().notNull().default(''),
  link: text().notNull().default(''),
  coverType: text('cover_type'),
  bookType: text('book_type', { enum: BOOK_TYPES }).notNull().default('paperBook'),
  pageType: text('page_type', { enum: PAGE_TYPES }).notNull().default('PAGE'),
  totalPage: real('total_page').notNull().default(0),
  realTotalPage: real('real_total_page').notNull().default(0),
  wishlist: integer({ mode: 'boolean' }).notNull().default(false),
  owned: integer({ mode: 'boolean' }).notNull().default(true),
  seriesId: integer('series_id').references(() => series.id),
  seriesNumber: real('series_number').notNull().default(0),
  createdAt: integer('created_at').notNull(),
  updatedAt: integer('updated_at').notNull(),
  deletedAt: deletedAt(),
});

export const bookTags = sqliteTable(
  'book_tags',
  { bookId: bookRef(), name: text().notNull() },
  (t) => [primaryKey({ columns: [t.bookId, t.name] })],
);

export const reads = sqliteTable(
  'reads',
  {
    id: id(),
    bookId: bookRef(),
    nth: integer().notNull(),
    status: text({ enum: READ_STATUSES }).notNull(),
    start: integer().notNull(),
    end: integer(),
    star: real(),
    comment: text().notNull().default(''),
    page: real().notNull().default(0),
    deletedAt: deletedAt(),
  },
  (t) => [index('reads_book_id').on(t.bookId)],
);

export const pageLogs = sqliteTable(
  'page_logs',
  { id: id(), readId: readRef(), page: real().notNull(), createdAt: integer('created_at').notNull() },
  (t) => [index('page_logs_read_id').on(t.readId)],
);

export const sessions = sqliteTable(
  'sessions',
  {
    id: id(),
    readId: readRef(),
    startedAt: integer('started_at').notNull(),
    elapsedSec: integer('elapsed_sec').notNull(),
  },
  (t) => [index('sessions_read_id').on(t.readId)],
);

export const pauses = sqliteTable(
  'pauses',
  { id: id(), readId: readRef(), start: integer().notNull(), end: integer() },
  (t) => [index('pauses_read_id').on(t.readId)],
);

export const notes = sqliteTable('notes', {
  id: id(),
  sourceKey: text('source_key').unique(),
  bookId: bookRef(),
  type: text({ enum: NOTE_TYPES }).notNull(),
  content: text().notNull(),
  page: real(),
  liked: integer({ mode: 'boolean' }).notNull().default(false),
  createdAt: integer('created_at').notNull(),
  updatedAt: integer('updated_at').notNull(),
  deletedAt: deletedAt(),
});

export const collections = sqliteTable('collections', {
  id: id(),
  sourceKey: text('source_key').unique(),
  name: text().notNull(),
  deletedAt: deletedAt(),
});

export const collectionBooks = sqliteTable(
  'collection_books',
  {
    collectionId: integer('collection_id')
      .notNull()
      .references(() => collections.id, { onDelete: 'cascade' }),
    bookId: bookRef(),
  },
  (t) => [primaryKey({ columns: [t.collectionId, t.bookId] })],
);

export const dailyGoal = sqliteTable('daily_goal', {
  id: integer().primaryKey(),
  condition: text({ enum: GOAL_CONDITIONS }).notNull(),
  target: real().notNull(),
});

export const yearlyGoals = sqliteTable('yearly_goals', {
  year: integer().primaryKey(),
  target: integer().notNull(),
});
