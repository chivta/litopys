import { mkdtempSync, rmSync } from 'node:fs';
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Client, StreamableHTTPClientTransport } from '@modelcontextprotocol/client';
import Database from 'better-sqlite3';
import { strToU8, zipSync } from 'fflate';
import { SignJWT, exportJWK, generateKeyPair } from 'jose';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { buildApp } from '../src/app.ts';
import { openContext } from '../src/context.ts';
import { currentStreak, longestStreak } from '../src/services/days.ts';
import { importBackup } from '../src/services/import.ts';

const TOKEN = 'test-token';
const TIMEZONE = 'Europe/Kyiv';
const headers = { authorization: `Bearer ${TOKEN}` };

let dataDir: string;
let ctx: ReturnType<typeof openContext>;
let app: Awaited<ReturnType<typeof buildApp>>;

beforeEach(async () => {
  dataDir = mkdtempSync(join(tmpdir(), 'litopys-'));
  ctx = openContext(dataDir, TIMEZONE);
  app = await buildApp(ctx, TOKEN);
});

afterEach(async () => {
  await app.close();
  rmSync(dataDir, { recursive: true, force: true });
});

async function call(method: 'GET' | 'POST' | 'PATCH' | 'PUT', url: string, payload?: object) {
  const response = await app.inject({ method, url, headers, payload });
  return { status: response.statusCode, body: response.json() };
}

async function startBook(book: object) {
  const { body } = await call('POST', '/books', { title: 'Book', ...book });
  const started = await call('POST', `/books/${body.id}/reads`);
  return { bookId: body.id as number, readId: started.body.reads[0].id as number };
}

describe('auth', () => {
  it.each([undefined, 'Bearer wrong', TOKEN])('rejects %s on routes and MCP', async (authorization) => {
    for (const url of ['/books', '/mcp']) {
      const response = await app.inject({ method: 'POST', url, headers: authorization ? { authorization } : {} });
      expect(response.statusCode).toBe(401);
      expect(response.json()).toEqual({ error: 'Unauthorized' });
    }
  });
});

describe('sign-in', () => {
  const PUBLIC_URL = 'https://litopys.example.com';
  const KEY_ID = 'test-key';
  const UNAUTHORIZED = { error: 'Unauthorized' };
  let keys: Awaited<ReturnType<typeof generateKeyPair>>;
  let unknownKeys: Awaited<ReturnType<typeof generateKeyPair>>;
  let jwksServer: Server;
  let baseUrl: string;

  beforeAll(async () => {
    keys = await generateKeyPair('RS256');
    unknownKeys = await generateKeyPair('RS256');
    const jwks = JSON.stringify({ keys: [{ ...(await exportJWK(keys.publicKey)), kid: KEY_ID }] });
    jwksServer = createServer((request, response) => {
      const found = ['/litopys/jwks/', '/litopys-mcp/jwks/'].includes(request.url ?? '');
      response.writeHead(found ? 200 : 404, { 'content-type': 'application/json' }).end(found ? jwks : '{}');
    });
    await new Promise<void>((resolve) => jwksServer.listen(0, '127.0.0.1', resolve));
    baseUrl = `http://127.0.0.1:${(jwksServer.address() as AddressInfo).port}`;
  });

  afterAll(() => {
    jwksServer.close();
  });

  beforeEach(async () => {
    await app.close();
    app = await buildApp(ctx, TOKEN, false, { baseUrl, publicUrl: PUBLIC_URL });
  });

  async function sign(
    clientId: string,
    { issuer = `${baseUrl}/${clientId}/`, key = keys.privateKey, expiresIn = '5m' } = {},
  ) {
    const token = await new SignJWT()
      .setProtectedHeader({ alg: 'RS256', kid: KEY_ID })
      .setIssuer(issuer)
      .setAudience(clientId)
      .setExpirationTime(expiresIn)
      .sign(key);
    return `Bearer ${token}`;
  }

  const send = (method: 'GET' | 'POST', url: string, authorization?: string) =>
    app.inject({ method, url, headers: authorization ? { authorization } : {} });

  it('tells the app where to sign in', async () => {
    const response = await send('GET', '/auth');
    expect(response.json()).toEqual({ issuer: `${baseUrl}/litopys/`, clientId: 'litopys' });
  });

  it('exchanges a litopys token for the API token', async () => {
    const response = await send('POST', '/auth/token', await sign('litopys'));
    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({ token: TOKEN });
  });

  it.each([
    ['no token', async () => undefined],
    ['the static token', async () => headers.authorization],
    ['a litopys-mcp token', () => sign('litopys-mcp')],
    ['an expired token', () => sign('litopys', { expiresIn: '-1m' })],
    ['a wrong issuer', () => sign('litopys', { issuer: `${baseUrl}/other/` })],
    ['an unknown key', () => sign('litopys', { key: unknownKeys.privateKey })],
  ])('refuses to exchange %s', async (_name, authorization) => {
    const response = await send('POST', '/auth/token', await authorization());
    expect(response.statusCode).toBe(401);
    expect(response.json()).toEqual(UNAUTHORIZED);
  });

  it('lets a litopys-mcp token use MCP only', async () => {
    const authorization = await sign('litopys-mcp');
    expect((await send('GET', '/books', authorization)).statusCode).toBe(401);

    const address = await app.listen({ port: 0, host: '127.0.0.1' });
    const client = new Client({ name: 'test', version: '1.0.0' });
    await client.connect(
      new StreamableHTTPClientTransport(new URL('/mcp', address), { requestInit: { headers: { authorization } } }),
    );
    expect((await client.listTools()).tools).not.toHaveLength(0);
    await client.close();
  });

  it('rejects a litopys token on MCP and routes', async () => {
    const authorization = await sign('litopys');
    for (const url of ['/mcp', '/books']) {
      const response = await send('POST', url, authorization);
      expect(response.statusCode).toBe(401);
      expect(response.json()).toEqual(UNAUTHORIZED);
    }
  });

  it('points MCP clients to the authorization server', async () => {
    const rejected = await send('POST', '/mcp');
    expect(rejected.headers['www-authenticate']).toBe(
      `Bearer resource_metadata="${PUBLIC_URL}/.well-known/oauth-protected-resource/mcp"`,
    );
    const metadata = await send('GET', '/.well-known/oauth-protected-resource/mcp');
    expect(metadata.json()).toEqual({
      resource: `${PUBLIC_URL}/mcp`,
      authorization_servers: [`${baseUrl}/litopys-mcp/`],
      scopes_supported: ['openid', 'offline_access'],
      bearer_methods_supported: ['header'],
    });
  });
});

describe('sign-in off', () => {
  it('serves no sign-in data', async () => {
    const response = await app.inject({ url: '/auth' });
    expect(response.statusCode).toBe(401);
    expect(response.json()).toEqual({ error: 'Unauthorized' });
  });
});

describe('monitoring', () => {
  it('serves health openly and metrics only with the token', async () => {
    expect((await app.inject({ url: '/health' })).statusCode).toBe(200);
    expect((await app.inject({ url: '/metrics' })).statusCode).toBe(401);
    await call('GET', '/books');
    const metrics = (await app.inject({ url: '/metrics', headers })).body;
    expect(metrics).toContain('http_requests_total{method="GET",route="/books",status="200"} 1');
    expect(metrics).not.toContain('route="/health"');
  });
});

describe('pages per day', () => {
  it('counts increases, scales percent to paper pages and splits days in TIMEZONE', async () => {
    const { readId } = await startBook({ pageType: 'PERCENT', totalPage: 100, realTotalPage: 300 });
    // Kyiv is UTC+2 in January, so its midnight is 22:00 UTC.
    await call('POST', `/reads/${readId}/progress`, { page: 10, at: Date.parse('2026-01-10T21:59:00Z') });
    await call('POST', `/reads/${readId}/progress`, { page: 25, at: Date.parse('2026-01-10T22:01:00Z') });
    await call('POST', `/reads/${readId}/progress`, { page: 20, at: Date.parse('2026-01-11T10:00:00Z') });
    await call('POST', `/reads/${readId}/progress`, { page: 30, at: Date.parse('2026-01-11T11:00:00Z') });

    const { body } = await call('GET', '/calendar?month=2026-01');
    expect(body.days.map((d: { date: string; pages: number }) => [d.date, d.pages])).toEqual([
      ['2026-01-10', 30],
      ['2026-01-11', 75],
    ]);
  });
});

describe('streaks', () => {
  const days = ['2026-02-27', '2026-02-28', '2026-03-01', '2026-03-05'];

  it('survives an empty today until the day ends', () => {
    expect(currentStreak(new Set(days), '2026-03-01')).toBe(3);
    expect(currentStreak(new Set(days), '2026-03-02')).toBe(3);
    expect(currentStreak(new Set(days), '2026-03-03')).toBe(0);
  });

  it('finds the longest run across a month boundary', () => {
    expect(longestStreak(days)).toBe(3);
    expect(longestStreak([])).toBe(0);
  });
});

describe('status transitions', () => {
  it('pauses, resumes, finishes and rereads', async () => {
    const { bookId, readId } = await startBook({ totalPage: 200 });
    expect((await call('POST', `/books/${bookId}/reads`)).status).toBe(409);

    const paused = await call('PATCH', `/reads/${readId}`, { status: 'PAUSE' });
    expect(paused.body.status).toBe('PAUSE');
    expect(paused.body.reads[0].pauses).toMatchObject([{ end: null }]);

    const resumed = await call('PATCH', `/reads/${readId}`, { status: 'READING' });
    expect(resumed.body.reads[0].pauses[0].end).not.toBeNull();

    const done = await call('PATCH', `/reads/${readId}`, { status: 'DONE', star: 4.5 });
    expect(done.body).toMatchObject({ status: 'DONE', currentPage: 200, progress: 1, star: 4.5 });
    expect(done.body.reads[0].end).not.toBeNull();

    const reread = await call('POST', `/books/${bookId}/reads`);
    expect(reread.body).toMatchObject({ status: 'READING', currentPage: 0, star: 4.5 });
    expect(reread.body.reads.map((r: { nth: number }) => r.nth)).toEqual([2, 1]);

    const givenUp = await call('PATCH', `/reads/${reread.body.reads[0].id}`, { status: 'GIVE_UP' });
    expect(givenUp.body.status).toBe('GIVE_UP');
    expect(givenUp.body.reads[0].end).not.toBeNull();
  });
});

describe('home', () => {
  afterEach(() => vi.useRealTimers());

  it('adds reading day and time left to current reads and lists given up books', async () => {
    // 23:30 in Kyiv, half an hour before the day changes.
    vi.useFakeTimers({ toFake: ['Date'], now: Date.parse('2026-01-12T21:30:00Z') });
    const { body } = await call('POST', '/books', { title: 'Book', totalPage: 100 });
    const started = await call('POST', `/books/${body.id}/reads`, { start: Date.parse('2026-01-10T21:30:00Z') });
    const readId = started.body.reads[0].id;
    expect((await call('GET', '/home')).body.reading).toMatchObject([{ readingDay: 3, remainingSec: null }]);

    await call('POST', `/reads/${readId}/sessions`, { startedAt: Date.now(), elapsedSec: 600, page: 20 });
    expect((await call('GET', '/home')).body.reading).toMatchObject([{ remainingSec: 2400 }]);

    await call('PATCH', `/reads/${readId}`, { status: 'GIVE_UP' });
    const home = (await call('GET', '/home')).body;
    expect(home.reading).toEqual([]);
    expect(home.givenUp).toMatchObject([{ id: body.id }]);
  });
});

function syntheticBackup() {
  const db = new Database(':memory:');
  db.exec('CREATE TABLE entry (store TEXT, key BLOB, value TEXT, deleted INTEGER)');
  const insert = db.prepare('INSERT INTO entry (store, key, value) VALUES (?, ?, ?)');
  const at = Date.parse('2026-01-05T12:00:00Z');
  insert.run('collections', 'c1', JSON.stringify({ name: 'Shelf' }));
  insert.run(
    'books',
    'b1',
    JSON.stringify({
      image: 'bookmory_data/images/books/one.jpg',
      title: 'Кобзар',
      authors: ['Тарас Шевченко'],
      translators: [],
      tags: '#poetry #classic',
      book_type: 'paperBook',
      page_type: 'PAGE',
      total_page: 100,
      real_total_page: 100,
      wishlist: false,
      not_owned: false,
      collection_keys: ['c1'],
      created_at: at,
      updated_at: at,
      reads: [
        {
          nth: 1,
          status: 'DONE',
          start: at,
          end: at,
          star: 5,
          comment: null,
          page: 0,
          total_page: 100,
          page_log_list: [{ page: 40, created_at: at }],
          read_timer_list: [{ read_started_at: at, elapsed_sec: 600 }],
          read_pause_list: [{ start: at, end: 0 }],
        },
      ],
    }),
  );
  insert.run(
    'notes',
    'n1',
    JSON.stringify({
      bid: 'b1',
      type: 'BOOK_CONTENT',
      content_quill: JSON.stringify([{ insert: 'A quote\n' }]),
      page: 0,
      like: false,
      created_at: at,
      updated_at: at,
    }),
  );
  return zipSync({ 'new_bookmory.db': db.serialize(), 'images/books/one.jpg': strToU8('jpeg') });
}

describe('import', () => {
  it('imports once and skips on repeat', async () => {
    const backup = syntheticBackup();
    expect(await importBackup(ctx, backup)).toEqual({ books: 1, notes: 1, collections: 1, skipped: 0 });
    expect(await importBackup(ctx, backup)).toEqual({ books: 0, notes: 0, collections: 0, skipped: 3 });

    const { body } = await call('GET', '/books');
    expect(body).toHaveLength(1);
    expect(body[0]).toMatchObject({ status: 'DONE', currentPage: 100, hasCover: true, tags: ['classic', 'poetry'] });
    expect((await call('GET', '/notes')).body).toMatchObject([{ type: 'QUOTE', content: 'A quote', page: null }]);
    expect((await call('GET', '/collections')).body).toMatchObject([{ name: 'Shelf', bookCount: 1 }]);
  });
});

describe('deleting', () => {
  it('hides records everywhere but keeps them restorable', async () => {
    const { bookId, readId } = await startBook({ tags: ['tag'], seriesName: 'Series', totalPage: 100 });
    await call('POST', `/reads/${readId}/progress`, { page: 10 });
    const note = (await call('POST', '/notes', { bookId, type: 'THOUGHT', content: 'Note' })).body;
    const collection = (await call('POST', '/collections', { name: 'Shelf' })).body;
    const send = (method: 'PUT' | 'DELETE', url: string) => app.inject({ method, url, headers });
    await send('PUT', `/collections/${collection.id}/books/${bookId}`);
    const restore = (table: string) => ctx.db.$client.prepare(`UPDATE ${table} SET deleted_at = NULL`).run();
    const before = (await call('GET', `/books/${bookId}`)).body;
    expect(before).not.toHaveProperty('deletedAt');

    await send('DELETE', `/notes/${note.id}`);
    await send('DELETE', `/collections/${collection.id}`);
    await send('DELETE', `/reads/${readId}`);
    expect((await call('GET', `/books/${bookId}`)).body).toMatchObject({
      status: 'NOT_STARTED',
      reads: [],
      notes: [],
      collectionIds: [],
    });
    expect((await call('GET', '/collections')).body).toEqual([]);
    expect((await call('POST', `/reads/${readId}/progress`, { page: 20 })).status).toBe(404);
    for (const table of ['notes', 'collections', 'reads']) restore(table);

    await send('DELETE', `/books/${bookId}`);
    for (const url of ['/books', '/notes', '/tags', '/series']) expect((await call('GET', url)).body).toEqual([]);
    expect((await call('GET', '/home')).body).toMatchObject({ reading: [], streakDays: 0 });
    expect((await call('GET', `/books/${bookId}`)).status).toBe(404);
    expect((await call('POST', `/reads/${readId}/progress`, { page: 20 })).status).toBe(404);
    expect((await call('PATCH', `/notes/${note.id}`, { content: 'x' })).status).toBe(404);

    restore('books');
    const { updatedAt, ...restored } = (await call('GET', `/books/${bookId}`)).body;
    expect(before).toMatchObject(restored);
  });
});

describe('MCP', () => {
  it('serves a real client', async () => {
    const address = await app.listen({ port: 0, host: '127.0.0.1' });
    const client = new Client({ name: 'test', version: '1.0.0' });
    await client.connect(
      new StreamableHTTPClientTransport(new URL('/mcp', address), { requestInit: { headers } }),
    );

    const { tools } = await client.listTools();
    expect(tools).toHaveLength(17);
    await client.callTool({ name: 'add_book', arguments: { title: 'From MCP' } });
    const result = await client.callTool({ name: 'search_library', arguments: { q: 'mcp' } });
    const [content] = result.content as { text: string }[];
    expect(JSON.parse(content!.text)).toMatchObject([{ title: 'From MCP', status: 'NOT_STARTED' }]);

    const { id } = JSON.parse(content!.text)[0];
    const deleted = await client.callTool({ name: 'delete_book', arguments: { id } });
    expect(deleted.content).toEqual([{ type: 'text', text: JSON.stringify({ deleted: id }) }]);
    expect((await call('GET', '/books')).body).toEqual([]);
    await client.close();
  });
});
