import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { logger } from 'hono/logger';
import { getAppPublicUrl, isConsoleEmailMode } from './lib/email';
import {
  renderInvitationTemplate,
  renderPasswordResetTemplate,
  renderVerifyEmailTemplate,
  renderWelcomeTemplate,
} from './lib/email-templates';
import { authRoutes } from './routes/auth';
import { healthRoutes } from './routes/health';
import { invitationRoutes } from './routes/invitations';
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
    invitations: '/api/invitations',
    progress: '/api/progress',
    ws: '/ws/:room',
  });
});

app.route('/api/health', healthRoutes);
app.route('/api/auth', authRoutes);
app.route('/api/invitations', invitationRoutes);
app.route('/api/progress', progressRoutes);

// Local-only visual preview for the 4 HTML email templates.
app.get('/api/dev/email-preview/:template', (c) => {
  const host = new URL(c.req.url).hostname;
  const isLocal =
    host === '127.0.0.1' || host === 'localhost' || isConsoleEmailMode(c.env);
  if (!isLocal) {
    return c.json({ error: 'Not Found' }, 404);
  }

  const template = c.req.param('template');
  const appUrl = getAppPublicUrl(c.env);
  const rendered =
    template === 'verify'
      ? renderVerifyEmailTemplate({
          name: 'Molly',
          code: '482915',
          expiresMinutes: 10,
          appUrl,
        })
      : template === 'reset'
        ? renderPasswordResetTemplate({
            name: 'Molly',
            code: '739204',
            expiresMinutes: 15,
            appUrl,
          })
        : template === 'welcome'
          ? renderWelcomeTemplate({
              name: 'Molly',
              appUrl,
            })
          : template === 'invite'
            ? renderInvitationTemplate({
                inviterName: 'Molly',
                recipientName: 'Sofía',
                personalMessage:
                  '¡Te invito a practicar señas juntos con Daniel en Puente Estelar!',
                appUrl,
              })
            : null;

  if (!rendered) {
    return c.json(
      { error: 'Plantilla no encontrada. Usa: verify, reset, welcome o invite' },
      404,
    );
  }

  return c.html(rendered.html);
});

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
