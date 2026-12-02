import { zValidator } from '@hono/zod-validator';
import { and, eq, gt } from 'drizzle-orm';
import { Hono } from 'hono';
import { z } from 'zod';
import { getDb, invitations, users } from '../db';
import {
  createEmailService,
  EmailDeliveryError,
  getAppPublicUrl,
} from '../lib/email';
import { renderInvitationTemplate } from '../lib/email-templates';
import { requireAuth } from '../middleware/auth';
import type { AppEnv } from '../types/env';

export const invitationRoutes = new Hono<AppEnv>();

const MAX_DAILY_INVITATIONS = 5;
const SAME_RECIPIENT_COOLDOWN_MS = 60 * 60 * 1000; // 1 hour

const sendInvitationSchema = z.object({
  email: z.string().trim().email('Ingresa un correo válido para el invitado'),
  recipientName: z
    .string()
    .trim()
    .max(60, 'El nombre no puede superar 60 caracteres')
    .optional()
    .default(''),
  personalMessage: z
    .string()
    .trim()
    .max(240, 'El mensaje personal no puede superar 240 caracteres')
    .optional()
    .default(''),
});

invitationRoutes.post(
  '/',
  requireAuth,
  zValidator('json', sendInvitationSchema, (result, c) => {
    if (!result.success) {
      const message =
        result.error.issues[0]?.message ?? 'Datos inválidos en la invitación';
      return c.json({ error: message }, 400);
    }
  }),
  async (c) => {
    const userId = c.get('userId');
    const body = c.req.valid('json');
    const recipientEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);
    const now = new Date();

    const inviter = await db
      .select({
        id: users.id,
        email: users.email,
        displayName: users.displayName,
      })
      .from(users)
      .where(eq(users.id, userId))
      .get();

    if (!inviter) {
      return c.json({ error: 'Usuario no encontrado' }, 401);
    }

    if (inviter.email.toLowerCase() === recipientEmail) {
      return c.json(
        { error: 'No puedes enviarte una invitación a tu propio correo.' },
        400,
      );
    }

    const dayAgo = new Date(now.getTime() - 24 * 60 * 60 * 1000);
    const recentSent = await db
      .select({
        id: invitations.id,
        recipientEmail: invitations.recipientEmail,
        sentAt: invitations.sentAt,
      })
      .from(invitations)
      .where(
        and(
          eq(invitations.inviterUserId, userId),
          gt(invitations.sentAt, dayAgo),
        ),
      )
      .all();

    if (recentSent.length >= MAX_DAILY_INVITATIONS) {
      return c.json(
        {
          error: `Alcanzaste el límite de ${MAX_DAILY_INVITATIONS} invitaciones en 24 horas.`,
          remainingToday: 0,
        },
        429,
      );
    }

    const hourAgoMs = now.getTime() - SAME_RECIPIENT_COOLDOWN_MS;
    const sentToSameRecently = recentSent.some(
      (item) =>
        item.recipientEmail === recipientEmail &&
        item.sentAt.getTime() > hourAgoMs,
    );

    if (sentToSameRecently) {
      return c.json(
        {
          error: 'Ya enviaste una invitación a este correo hace menos de una hora.',
        },
        429,
      );
    }

    const rendered = renderInvitationTemplate({
      inviterName: inviter.displayName,
      recipientName: body.recipientName,
      personalMessage: body.personalMessage,
      appUrl: getAppPublicUrl(c.env),
    });

    try {
      const emailService = createEmailService(c.env);
      await emailService.send({
        to: {
          email: recipientEmail,
          name: body.recipientName || undefined,
        },
        replyTo: {
          email: inviter.email,
          name: inviter.displayName,
        },
        subject: rendered.subject,
        html: rendered.html,
        text: rendered.text,
        tags: ['invitation'],
      });
    } catch (error) {
      const msg =
        error instanceof EmailDeliveryError
          ? error.message
          : 'No pudimos enviar la invitación en este momento.';
      return c.json({ error: msg }, 502);
    }

    await db.insert(invitations).values({
      id: crypto.randomUUID(),
      inviterUserId: userId,
      recipientEmail,
      recipientName: body.recipientName,
      personalMessage: body.personalMessage,
      sentAt: now,
    });

    const remainingToday = Math.max(
      0,
      MAX_DAILY_INVITATIONS - (recentSent.length + 1),
    );

    return c.json(
      {
        message: '¡Invitación enviada con éxito!',
        remainingToday,
      },
      201,
    );
  },
);
