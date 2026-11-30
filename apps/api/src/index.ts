import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { logger } from 'hono/logger';
import { authRoutes } from './routes/auth';
import { healthRoutes } from './routes/health';
import { progressRoutes } from './routes/progress';
import type { AppEnv } from './types/env';

const app = new Hono<AppEnv>();

app.use('*', logger());
app.use('*', async (c, next) => {
  const origin = c.env.CORS_ORIGIN || '*';
  const middleware = cors({
    origin,
    allowMethods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowHeaders: ['Content-Type', 'Authorization'],
  });
  return middleware(c, next);
});

app.get('/', (c) => {
  return c.json({
    name: 'puenteestelar-api',
    status: 'running',
    health: '/api/health',
    auth: '/api/auth',
    progress: '/api/progress',
    ws: '/ws/:room',
  });
});

app.route('/api/health', healthRoutes);
app.route('/api/auth', authRoutes);
app.route('/api/progress', progressRoutes);

app.get('/ws/:room', async (c) => {
  const room = c.req.param('room');
  const id = c.env.REALTIME_ROOM.idFromName(room);
  const stub = c.env.REALTIME_ROOM.get(id);
  return stub.fetch(c.req.raw);
});

app.notFound((c) => {
  return c.json({ error: 'Not Found', path: c.req.path }, 404);
});

app.onError((err, c) => {
  console.error('Unhandled error:', err);
  return c.json(
    {
      error: 'Internal Server Error',
      message: err.message,
    },
    500,
  );
});

export { RealtimeRoom } from './realtime/realtime-room';
export default app;
