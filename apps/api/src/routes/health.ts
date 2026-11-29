import { Hono } from 'hono';
import type { AppEnv } from '../types/env';

export const healthRoutes = new Hono<AppEnv>();

healthRoutes.get('/', async (c) => {
  try {
    await c.env.DB.prepare('SELECT 1 as ok').first();
    return c.json({
      status: 'ok',
      db: 'up',
      runtime: 'cloudflare-workers',
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    return c.json(
      {
        status: 'error',
        db: 'down',
        runtime: 'cloudflare-workers',
        message: error instanceof Error ? error.message : 'Database check failed',
        timestamp: new Date().toISOString(),
      },
      503,
    );
  }
});
