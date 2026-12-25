import { createHash, timingSafeEqual } from 'node:crypto';
import multipart from '@fastify/multipart';
import { toNodeHandler } from '@modelcontextprotocol/node';
import { createMcpHandler } from '@modelcontextprotocol/server';
import Fastify from 'fastify';
import { z } from 'zod';
import type { Context } from './context.ts';
import { mcpServer } from './mcp.ts';
import { METRICS_PATH, registerMetrics } from './metrics.ts';
import { APP_CLIENT_ID, MCP_CLIENT_ID, issuerUrl, tokenVerifier } from './oidc.ts';
import { registerRoutes } from './routes.ts';

const HEALTH_PATH = '/health';
const MCP_PATH = '/mcp';
const AUTH_PATH = '/auth';
const AUTH_TOKEN_PATH = '/auth/token';
const RESOURCE_METADATA_PATH = `/.well-known/oauth-protected-resource${MCP_PATH}`;
const OPEN_PATHS = [HEALTH_PATH, AUTH_PATH, RESOURCE_METADATA_PATH];
const MCP_SCOPES = ['openid', 'offline_access'];

const digest = (value: string) => createHash('sha256').update(value).digest();

export interface Oidc {
  baseUrl: string;
  publicUrl: string;
}

export async function buildApp(ctx: Context, apiToken: string, logger = false, oidc?: Oidc) {
  const app = Fastify({ logger });
  const expected = digest(`Bearer ${apiToken}`);

  const signIn = oidc && {
    verifyApp: tokenVerifier(oidc.baseUrl, APP_CLIENT_ID),
    verifyMcp: tokenVerifier(oidc.baseUrl, MCP_CLIENT_ID),
    challenge: `Bearer resource_metadata="${oidc.publicUrl}${RESOURCE_METADATA_PATH}"`,
  };
  const isApiToken = (authorization: string) => timingSafeEqual(digest(authorization), expected);

  app.addHook('onRequest', async (request, reply) => {
    const { url = '' } = request.routeOptions;
    if (OPEN_PATHS.includes(url)) return;
    const authorization = request.headers.authorization ?? '';
    const authorized =
      signIn && url === AUTH_TOKEN_PATH
        ? await signIn.verifyApp(authorization)
        : isApiToken(authorization) || (url === MCP_PATH && (await signIn?.verifyMcp(authorization)));
    if (!authorized) {
      if (signIn && url === MCP_PATH) reply.header('www-authenticate', signIn.challenge);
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
  app.all(MCP_PATH, async (request, reply) => {
    reply.hijack();
    await mcp(request.raw, reply.raw, request.body);
  });

  if (oidc) {
    app.get(AUTH_PATH, async () => ({ issuer: issuerUrl(oidc.baseUrl, APP_CLIENT_ID), clientId: APP_CLIENT_ID }));
    app.post(AUTH_TOKEN_PATH, async () => ({ token: apiToken }));
    app.get(RESOURCE_METADATA_PATH, async () => ({
      resource: `${oidc.publicUrl}${MCP_PATH}`,
      authorization_servers: [issuerUrl(oidc.baseUrl, MCP_CLIENT_ID)],
      scopes_supported: MCP_SCOPES,
      bearer_methods_supported: ['header'],
    }));
  }

  return app;
}
