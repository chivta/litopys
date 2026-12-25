# Litopys

A reading tracker: a Flutter client over a single-user TypeScript server that also exposes MCP, so an agent can read and edit the same library.

`server/` is the API and MCP. `app/` is the Flutter client. The server owns every derived number; the client renders it.

## Visual identity

Litopys has its own look, drawn for this project.

- Motif: a page with its top-right corner folded down. Used for the launcher icon, cover placeholders and the selected state of cards.
- Palette: aubergine `#4A2545` primary, apricot `#F2A65A` accent, cool paper `#F4F2F6` background, white cards, ink `#1F1722` text, sage `#6F9A83` done, slate `#8A8FA3` paused, brick `#B5523B` given up.
- Type: `Literata` for book titles and large numbers, `Inter` for the rest. Both cover Cyrillic, because the library is largely Ukrainian. Bundle the OFL font files.
- Copy is short, plain English written for this app.

## Server

Node 24 LTS, TypeScript, Fastify, better-sqlite3 + drizzle, zod, `@modelcontextprotocol/server`. SQLite because there is one user and one process: one container, one volume holding the database and `covers/`.

Env: `API_TOKEN`, `TIMEZONE` (day boundaries), `DATA_DIR`, `PORT`, `HOST`.

Every route, `/mcp` included, requires `Authorization: Bearer <API_TOKEN>`. HTTP routes and MCP tools call the same service functions.

### Data

Timestamps are epoch milliseconds. JSON is camelCase. Errors are `{ "error": string }`.

- Status: `NOT_STARTED | READING | PAUSE | DONE | GIVE_UP`
- PageType: `PAGE | PERCENT | CHAPTER`
- BookType: `paperBook | hardCover | pocketBook | eBook | audioBook`

```
Book { id, title, authors: string[], translators: string[], publisher, isbn, publicationDate, language,
       description, link, hasCover, bookType, pageType, totalPage, realTotalPage, wishlist, owned,
       series: { id, name, number } | null, tags: string[], collectionIds: number[],
       status, currentPage, progress (0..1), star (last finished read, null), createdAt, updatedAt }
Read { id, nth, status, start, end|null, star|null, comment, page, totalSec,
       pageLogs: [{ id, page, createdAt }], sessions: [{ id, startedAt, elapsedSec }],
       pauses: [{ id, start, end|null }] }
BookDetail = Book & { reads: Read[] (newest first), notes: Note[] (newest first),
                      pagesPerMinute|null, remainingSec|null }
Note { id, bookId, bookTitle, type: QUOTE|THOUGHT, content, page|null, liked, createdAt, updatedAt }
Collection { id, name, bookCount, coverBookIds: number[] (up to 4) }
```

`readingDay` counts calendar days in `TIMEZONE` since the latest read's `start`, with the start day as 1.

`status` and `currentPage` come from the latest read; a book without reads is `NOT_STARTED`. `realTotalPage` is the paper page count of a book tracked by percent or chapter.

Pages read on a day = sum over that day's page logs of the increase from the previous log in the same read (the first counts from 0), scaled by `realTotalPage / totalPage`. Day boundaries follow `TIMEZONE`.

### HTTP

```
GET    /books?status=&q=&tag=&collectionId=&seriesId=&wishlist=&sort=updated|title|author|added|star   Book[]
POST   /books                      { title, ...editable fields, tags?, seriesName?, seriesNumber?, coverUrl? }  BookDetail
GET    /books/:id                  BookDetail
PATCH  /books/:id                  any editable field, tags, seriesName|null, seriesNumber   BookDetail
DELETE /books/:id
GET    /books/:id/cover            image bytes
PUT    /books/:id/cover            multipart file
POST   /books/:id/reads            { start? }  start a read, or a reread after DONE/GIVE_UP   BookDetail
PATCH  /reads/:id                  { status?, start?, end?, star?, comment? }                  BookDetail
DELETE /reads/:id                  BookDetail
POST   /reads/:id/progress         { page, at? }                                               BookDetail
POST   /reads/:id/sessions         { startedAt, elapsedSec, page? }                            BookDetail
GET    /search?q=                  SearchResult[] from Open Library; an all-digit q is an ISBN
                                   { title, authors, publisher, isbn, publicationDate, language, totalPage|null, description, coverUrl|null, link }
GET    /notes?q=&bookId=&liked=    Note[]
POST   /notes                      { bookId, type, content, page? }   Note
PATCH  /notes/:id                  Note
DELETE /notes/:id
GET    /collections                Collection[]
POST   /collections                { name }
PATCH  /collections/:id            { name }
DELETE /collections/:id
PUT    /collections/:id/books/:bookId
DELETE /collections/:id/books/:bookId
GET    /tags                       [{ name, bookCount }]
GET    /series                     [{ id, name, bookCount }]
GET    /goals                      { daily: { condition: page|minute, target } | null, yearly: [{ year, target }] }
PUT    /goals/daily                { condition, target } | null
PUT    /goals/yearly/:year         { target }
GET    /home                       { reading: (Book & { readingDay, remainingSec|null })[], paused: Book[], givenUp: Book[], upNext: Book[] (NOT_STARTED, newest first, max 10),
                                     today: { pages, seconds }, dailyGoal, streakDays,
                                     week: [{ date, read: bool }] (Mon..Sun), yearGoal: { year, target|null, done } }
GET    /calendar?month=YYYY-MM     { days: [{ date, pages, seconds, bookIds, finishedBookIds }], books: Book[] }
GET    /stats?year=YYYY            { year, years: number[], finished, pages, seconds, averageStar|null, longestStreak,
                                     months: [{ month, finished, pages, seconds }],
                                     topTags: [{ name, count }], topAuthors: [{ name, count }],
                                     stars: [{ star, count }], bookTypes: [{ type, count }] }
POST   /import                     multipart .bookmory backup   { books, notes, collections, skipped }
```

Status rules: `PAUSE` opens a pause and returning to `READING` closes it; `DONE` sets `end` and moves progress to `totalPage`; `GIVE_UP` sets `end`. A day belongs to the streak when it has a page log or a session; the streak survives today being empty until the day ends.

### Import

A backup is a zip with `new_bookmory.db` (SQLite) and `images/books/*`. Table `entry(store, key, value JSON, deleted)`; stores used: `books`, `notes`, `collections`, `tags`, `goal`, `yearly_goal`. A book's `reads[]` nests `page_log_list`, `read_timer_list` (`read_started_at`, `elapsed_sec`), `read_pause_list`. `end` of 0 means open. Tags are the space-separated `#Tag` text in `book.tags`. Notes keep Quill delta JSON in `content_quill`. The entry key is stored as `sourceKey` and makes a repeat import skip what exists.

### MCP

Streamable HTTP at `/mcp`. Tools: `search_library`, `get_book`, `search_catalog`, `add_book`, `update_book`, `delete_book`, `start_reading`, `log_progress`, `log_session`, `set_read_status` (with star and comment), `list_notes`, `add_note`, `list_collections`, `add_to_collection`, `get_stats`, `get_today`, `set_goal`. Books are the only thing agents can delete. Deleting sets `deleted_at` on books, reads, notes and collections; the API hides such rows.

## App

Android, Flutter 3.50. Riverpod, go_router, dio, mobile_scanner, fl_chart. Portrait phone, 1080x2340.

First launch asks for the server URL and token and stores them.

Bottom navigation: Home, Library, Calendar, Notes, Stats.

- Home: today's progress against the daily goal, week streak strip, currently reading with progress, reading day, time left, and start-timer and add-note actions, paused, given up, up next, yearly goal.
- Library: search, status filter, sort, grid or list; collections, tags and series as further views. The add button offers catalog search, barcode, manual entry.
- Book: cover, metadata, status, progress, reading log, rereads, notes, star and comment, edit, delete.
- Timer: full screen, pause and resume, survives the app being killed because the start time is persisted; finishing asks for the current page and posts one session.
- Calendar: month grid with covers on the days, day sheet with that day's books, pages and time.
- Notes: all notes, search, liked filter, editor.
- Stats: year picker, totals, monthly bars, top tags and authors, star spread.
- Settings: server, goals, import a backup.
