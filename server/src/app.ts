import { createHash, timingSafeEqual } from 'node:crypto';
import multipart from '@fastify/multipart';
import { toNodeHandler } from '@modelcontextprotocol/node';
import { createMcpHandler } from '@modelcontextprotocol/server';
import Fastify from 'fastify';
import { z } from 'zod';
import type { Context } from './context.ts';
import { mcpServer } from './mcp.ts';
import { METRICS_PATH, registerMetrics } from './metrics.ts';
import { registerRoutes } from './routes.ts';

const HEALTH_PATH = '/health';

const digest = (value: string) => createHash('sha256').update(value).digest();

export async function buildApp(ctx: Context, apiToken: string, logger = false) {
  const app = Fastify({ logger });
  const expected = digest(`Bearer ${apiToken}`);

  app.addHook('onRequest', async (request, reply) => {
    if (request.routeOptions.url === HEALTH_PATH) return;
    if (!timingSafeEqual(digest(request.headers.authorization ?? ''), expected)) {
      return reply.code(401).send({ error: 'Unauthorized' });
    }
  });
  app.setNotFoundHandler((_request, reply) => reply.code(404).send({ error: 'Not found' }));
  app.setErrorHandler((error, request, reply) => {
    if (error instanceof z.ZodError) return reply.code(400).send({ error: z.prettifyError(error) });
    const { statusCode = 500, message } = error as { statusCode?: number; message: string };
    if (statusCode >= 500) request.log.error(error);
    return reply.code(statusCode).send({ error: statusCode === 500 ? 'Internal server error' : message });
  });

  registerMetrics(app, [HEALTH_PATH, METRICS_PATH]);
  app.get(HEALTH_PATH, async () => ({ status: 'ok' }));
  await app.register(multipart);
  registerRoutes(app, ctx);

  const mcp = toNodeHandler(createMcpHandler(() => mcpServer(ctx)));
  app.all('/mcp', async (request, reply) => {
    reply.hijack();
    await mcp(request.raw, reply.raw, request.body);
  });

  return app;
}
