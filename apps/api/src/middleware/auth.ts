import { createMiddleware } from 'hono/factory';
import { verifyAuthToken } from '../lib/crypto';
import type { AppEnv, Bindings } from '../types/env';

const FALLBACK_DEV_SECRET = 'dev-puente-estelar-secret-change-in-prod';

export function getJwtSecret(env: Bindings): string {
  return env.JWT_SECRET && env.JWT_SECRET.trim().length > 0
    ? env.JWT_SECRET
    : FALLBACK_DEV_SECRET;
}

export const requireAuth = createMiddleware<AppEnv>(async (c, next) => {
  const authHeader = c.req.header('Authorization') ?? '';
  if (!authHeader.startsWith('Bearer ')) {
    return c.json({ error: 'Sesión inválida o expirada' }, 401);
  }

  const token = authHeader.slice('Bearer '.length).trim();
  if (!token) {
    return c.json({ error: 'Sesión inválida o expirada' }, 401);
  }

  try {
    const payload = await verifyAuthToken(token, getJwtSecret(c.env));
    if (!payload.sub) {
      return c.json({ error: 'Sesión inválida o expirada' }, 401);
    }
    c.set('userId', payload.sub);
    c.set('userEmail', payload.email);
    await next();
  } catch {
    return c.json({ error: 'Sesión inválida o expirada' }, 401);
  }
});
