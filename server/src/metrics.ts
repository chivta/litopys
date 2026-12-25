import type { FastifyInstance } from 'fastify';
import { Counter, Histogram, Registry, collectDefaultMetrics } from 'prom-client';

export const METRICS_PATH = '/metrics';
const MS_PER_SECOND = 1000;
const UNMATCHED_ROUTE = 'unmatched';

export function registerMetrics(app: FastifyInstance, skip: string[]) {
  const registry = new Registry();
  collectDefaultMetrics({ register: registry });
  const labelNames = ['method', 'route', 'status'];
  const requests = new Counter({ name: 'http_requests_total', help: 'HTTP requests', labelNames, registers: [registry] });
  const duration = new Histogram({
    name: 'http_request_duration_seconds',
    help: 'HTTP request duration',
    labelNames,
    registers: [registry],
  });

  app.addHook('onResponse', async (request, reply) => {
    const route = request.routeOptions.url ?? UNMATCHED_ROUTE;
    if (skip.includes(route)) return;
    const labels = { method: request.method, route, status: reply.raw.statusCode };
    requests.inc(labels);
    duration.observe(labels, reply.elapsedTime / MS_PER_SECOND);
  });
  app.get(METRICS_PATH, async (_request, reply) => reply.type(registry.contentType).send(await registry.metrics()));
}
