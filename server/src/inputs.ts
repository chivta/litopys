import { z } from 'zod';
import { BOOK_TYPES, GOAL_CONDITIONS, NOTE_TYPES, PAGE_TYPES, READ_STATUSES, STATUSES } from './schema.ts';

export const BOOK_SORTS = ['updated', 'title', 'author', 'added', 'star'] as const;
const MAX_STAR = 5;

const id = z.number().int().positive();
const timestamp = z.number().int().nonnegative();
const page = z.number().nonnegative();
const name = z.string().trim().min(1);

export const idParam = z.coerce.number().int().positive();

export const bookFilter = z.object({
  status: z.enum(STATUSES).optional(),
  q: z.string().optional(),
  tag: z.string().optional(),
  collectionId: idParam.optional(),
  seriesId: idParam.optional(),
  wishlist: z.union([z.boolean(), z.stringbool()]).optional(),
  sort: z.enum(BOOK_SORTS).default('updated'),
});

const editableBook = {
  title: name,
  authors: z.array(name).optional(),
  translators: z.array(name).optional(),
  publisher: z.string().optional(),
  isbn: z.string().optional(),
  publicationDate: z.string().optional(),
  language: z.string().optional(),
  description: z.string().optional(),
  link: z.string().optional(),
  bookType: z.enum(BOOK_TYPES).optional(),
  pageType: z.enum(PAGE_TYPES).optional(),
  totalPage: page.optional(),
  realTotalPage: page.optional(),
  wishlist: z.boolean().optional(),
  owned: z.boolean().optional(),
  tags: z.array(name).optional(),
  seriesName: name.nullable().optional(),
  seriesNumber: z.number().nonnegative().optional(),
};

export const newBook = z.object({ ...editableBook, coverUrl: z.httpUrl().nullable().optional() });
export const bookPatch = z.object({ ...editableBook, title: name.optional() });

export const newRead = z.object({ start: timestamp.optional() });
export const readPatch = z.object({
  status: z.enum(READ_STATUSES).optional(),
  start: timestamp.optional(),
  end: timestamp.nullable().optional(),
  star: z.number().min(0).max(MAX_STAR).nullable().optional(),
  comment: z.string().optional(),
});
export const progress = z.object({ page, at: timestamp.optional() });
export const session = z.object({
  startedAt: timestamp,
  elapsedSec: z.number().int().nonnegative(),
  page: page.optional(),
});

export const catalogQuery = z.object({ q: name });

export const noteFilter = z.object({
  q: z.string().optional(),
  bookId: idParam.optional(),
  liked: z.union([z.boolean(), z.stringbool()]).optional(),
});
export const newNote = z.object({
  bookId: id,
  type: z.enum(NOTE_TYPES),
  content: name,
  page: page.nullable().optional(),
});
export const notePatch = z.object({
  type: z.enum(NOTE_TYPES).optional(),
  content: name.optional(),
  page: page.nullable().optional(),
  liked: z.boolean().optional(),
});

export const collectionName = z.object({ name });

export const dailyGoalInput = z.object({ condition: z.enum(GOAL_CONDITIONS), target: z.number().positive() }).nullable();
export const yearlyGoalInput = z.object({ target: z.number().int().positive() });
export const year = z.coerce.number().int().min(1).max(9999);

export const calendarQuery = z.object({ month: z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/) });
export const statsQuery = z.object({ year: year.optional() });
