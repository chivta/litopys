import { HttpError } from '../context.ts';
import { USER_AGENT } from './covers.ts';

const SEARCH_URL = 'https://openlibrary.org/search.json';
const COVER_URL = 'https://covers.openlibrary.org/b/id';
const SITE_URL = 'https://openlibrary.org';
const RESULT_LIMIT = 20;
const TIMEOUT_MS = 15_000;
const ISBN_QUERY = /^\d+$/;
const EDITION_FIELDS = ['key', 'title', 'publisher', 'isbn', 'publish_date', 'language', 'cover_i'];
const FIELDS = [
  'key',
  'title',
  'author_name',
  'number_of_pages_median',
  'cover_i',
  'editions',
  ...EDITION_FIELDS.map((field) => `editions.${field}`),
].join(',');

interface Edition {
  key: string;
  title?: string;
  publisher?: string[];
  isbn?: string[];
  publish_date?: string[];
  language?: string[];
  cover_i?: number;
}

interface Work extends Edition {
  author_name?: string[];
  number_of_pages_median?: number;
  editions?: { docs: Edition[] };
}

const languageNames = new Intl.DisplayNames(['en'], { type: 'language' });

export async function searchCatalog(q: string) {
  const isbn = ISBN_QUERY.test(q);
  const url = new URL(SEARCH_URL);
  url.search = new URLSearchParams({ [isbn ? 'isbn' : 'q']: q, fields: FIELDS, limit: String(RESULT_LIMIT) }).toString();
  const response = await fetch(url, {
    headers: { 'User-Agent': USER_AGENT },
    signal: AbortSignal.timeout(TIMEOUT_MS),
  }).catch(() => undefined);
  if (!response?.ok) throw new HttpError(502, 'Open Library is unavailable');
  const { docs } = (await response.json()) as { docs: Work[] };

  return docs.map((work) => {
    const edition = work.editions?.docs[0];
    const cover = edition?.cover_i ?? work.cover_i;
    const language = edition?.language?.[0];
    return {
      title: edition?.title ?? work.title ?? '',
      authors: work.author_name ?? [],
      publisher: edition?.publisher?.[0] ?? '',
      isbn: isbn ? q : (edition?.isbn?.[0] ?? ''),
      publicationDate: edition?.publish_date?.[0] ?? '',
      language: language ? (languageNames.of(language) ?? language) : '',
      totalPage: work.number_of_pages_median ?? null,
      description: '',
      coverUrl: cover ? `${COVER_URL}/${cover}-L.jpg` : null,
      link: `${SITE_URL}${edition?.key ?? work.key}`,
    };
  });
}
