import { z } from 'zod';
import { buildApp } from './app.ts';
import { openContext } from './context.ts';

const env = z
  .object({
    API_TOKEN: z.string().min(1),
    TIMEZONE: z.string().default('UTC'),
    DATA_DIR: z.string().default('./data'),
    PORT: z.coerce.number().int().default(3000),
    HOST: z.string().default('0.0.0.0'),
  })
  .parse(process.env);

const ctx = openContext(env.DATA_DIR, env.TIMEZONE);
const app = await buildApp(ctx, env.API_TOKEN, true);
await app.listen({ port: env.PORT, host: env.HOST });

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => void app.close().then(() => process.exit(0)));
}
