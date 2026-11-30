import { zValidator } from '@hono/zod-validator';
import { eq } from 'drizzle-orm';
import { Hono } from 'hono';
import { z } from 'zod';
import { getDb, passwordResets, userProgress, users, type User } from '../db';
import {
  hashPassword,
  sha256Hex,
  signAuthToken,
  verifyPassword,
} from '../lib/crypto';
import { getJwtSecret, requireAuth } from '../middleware/auth';
import type { AppEnv } from '../types/env';

export const authRoutes = new Hono<AppEnv>();

const characterConfigSchema = z.object({
  hair: z.number().int().min(-1).max(15).default(0),
  backHair: z.number().int().min(-1).max(15).default(1),
  hairColor: z.number().int().min(0).max(8).optional(),
  color: z.number().int().min(0).max(5).default(0),
  outfit: z.number().int().min(-1).max(10).default(-1),
  bottom: z.number().int().min(-1).max(7).default(-1),
  shoes: z.number().int().min(-1).max(2).default(-1),
  accessory: z.number().int().min(-1).max(0).default(-1),
  eyes: z.number().int().min(0).max(10).default(0),
  mouth: z.number().int().min(0).max(23).default(0),
  antenna: z.number().int().min(0).max(5).optional(),
});

const registerSchema = z.object({
  name: z.string().trim().min(2, 'Ingresa tu nombre (mínimo 2 caracteres)'),
  email: z.string().trim().email('Ingresa un correo válido'),
  password: z.string().min(6, 'La contraseña debe tener al menos 6 caracteres'),
  phone: z.string().trim().optional().default(''),
});

const loginSchema = z.object({
  email: z.string().trim().email('Ingresa un correo válido'),
  password: z.string().min(1, 'Ingresa tu contraseña'),
});

const updateProfileSchema = z.object({
  displayName: z.string().trim().min(2).optional(),
  email: z.string().trim().email('Ingresa un correo válido').optional(),
  phone: z.string().trim().optional(),
  password: z
    .string()
    .min(6, 'La nueva contraseña debe tener al menos 6 caracteres')
    .optional(),
  onboardingCompleted: z.boolean().optional(),
  caregiverName: z.string().trim().min(1).optional(),
  caregiverConfig: characterConfigSchema.optional(),
  childName: z.string().trim().min(1).optional(),
  childConfig: characterConfigSchema.optional(),
});

const forgotPasswordSchema = z.object({
  email: z.string().trim().email('Ingresa un correo válido'),
});

function parseCharacterConfig(
  raw: string,
  defaultHairColor = 0,
): Record<string, number> {
  try {
    const parsed = JSON.parse(raw) as Record<string, unknown>;
    return {
      hair: Number(parsed.hair ?? 0),
      backHair: Number(parsed.backHair ?? 1),
      hairColor: Number(parsed.hairColor ?? defaultHairColor),
      color: Number(parsed.color ?? 0),
      outfit: Number(parsed.outfit ?? -1),
      bottom: Number(parsed.bottom ?? -1),
      shoes: Number(parsed.shoes ?? -1),
      accessory: Number(parsed.accessory ?? -1),
      eyes: Number(parsed.eyes ?? 0),
      mouth: Number(parsed.mouth ?? 0),
    };
  } catch {
    return {
      hair: 0,
      backHair: 1,
      hairColor: defaultHairColor,
      color: 0,
      outfit: -1,
      bottom: -1,
      shoes: -1,
      accessory: -1,
      eyes: 0,
      mouth: 0,
    };
  }
}

function serializeUser(row: User) {
  return {
    id: row.id,
    email: row.email,
    displayName: row.displayName,
    phone: row.phone,
    onboardingCompleted: row.onboardingCompleted,
    caregiver: {
      name: row.caregiverName,
      config: parseCharacterConfig(row.caregiverConfig, 0),
    },
    child: {
      name: row.childName,
      config: parseCharacterConfig(row.childConfig, 1),
    },
  };
}

function validationHook(
  result: { success: boolean; error?: z.ZodError },
  c: { json: (data: unknown, status: 400) => Response },
) {
  if (!result.success) {
    const message =
      result.error?.issues[0]?.message ?? 'Datos inválidos en la solicitud';
    return c.json({ error: message }, 400);
  }
}

authRoutes.post(
  '/register',
  zValidator('json', registerSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const normalizedEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);

    const existing = await db
      .select({ id: users.id })
      .from(users)
      .where(eq(users.email, normalizedEmail))
      .get();

    if (existing) {
      return c.json({ error: 'Este correo ya está registrado' }, 409);
    }

    const now = new Date();
    const userId = crypto.randomUUID();
    const passwordHash = await hashPassword(body.password);

    await db.insert(users).values({
      id: userId,
      email: normalizedEmail,
      displayName: body.name,
      phone: body.phone,
      passwordHash,
      onboardingCompleted: false,
      caregiverName: body.name,
      childName: 'Daniel',
      createdAt: now,
      updatedAt: now,
    });

    await db.insert(userProgress).values({
      userId,
      completedLevelsJson: '{}',
      activityDatesJson: '[]',
      reviewLscCorrect: 0,
      reviewSpanishCorrect: 0,
      consecutiveNoHintsLevels: 0,
      maxConsecutiveNoHintsLevels: 0,
      maxWordCorrectionsInLevel: 0,
      unlockedBadgesJson: '{}',
      updatedAt: now,
    });

    const created = await db
      .select()
      .from(users)
      .where(eq(users.id, userId))
      .get();

    if (!created) {
      return c.json({ error: 'No fue posible crear la cuenta' }, 500);
    }

    const token = await signAuthToken(
      { id: created.id, email: created.email },
      getJwtSecret(c.env),
    );

    return c.json({ token, user: serializeUser(created) }, 201);
  },
);

authRoutes.post(
  '/login',
  zValidator('json', loginSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const normalizedEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);

    const user = await db
      .select()
      .from(users)
      .where(eq(users.email, normalizedEmail))
      .get();

    if (!user || !(await verifyPassword(body.password, user.passwordHash))) {
      return c.json({ error: 'Correo o contraseña incorrectos' }, 401);
    }

    const token = await signAuthToken(
      { id: user.id, email: user.email },
      getJwtSecret(c.env),
    );

    return c.json({ token, user: serializeUser(user) }, 200);
  },
);

authRoutes.get('/me', requireAuth, async (c) => {
  const userId = c.get('userId');
  const db = getDb(c.env.DB);

  const user = await db
    .select()
    .from(users)
    .where(eq(users.id, userId))
    .get();

  if (!user) {
    return c.json({ error: 'Usuario no encontrado' }, 401);
  }

  return c.json({ user: serializeUser(user) }, 200);
});

authRoutes.patch(
  '/profile',
  requireAuth,
  zValidator('json', updateProfileSchema, validationHook),
  async (c) => {
    const userId = c.get('userId');
    const body = c.req.valid('json');
    const db = getDb(c.env.DB);

    const current = await db
      .select()
      .from(users)
      .where(eq(users.id, userId))
      .get();

    if (!current) {
      return c.json({ error: 'Usuario no encontrado' }, 404);
    }

    const updates: Partial<typeof users.$inferInsert> = {
      updatedAt: new Date(),
    };

    if (body.email !== undefined) {
      const nextEmail = body.email.toLowerCase();
      if (nextEmail !== current.email) {
        const conflict = await db
          .select({ id: users.id })
          .from(users)
          .where(eq(users.email, nextEmail))
          .get();
        if (conflict && conflict.id !== userId) {
          return c.json({ error: 'Este correo ya está en uso' }, 409);
        }
        updates.email = nextEmail;
      }
    }

    if (body.displayName !== undefined) {
      updates.displayName = body.displayName;
    }
    if (body.phone !== undefined) {
      updates.phone = body.phone;
    }
    if (body.password !== undefined && body.password.length > 0) {
      updates.passwordHash = await hashPassword(body.password);
    }
    if (body.onboardingCompleted !== undefined) {
      updates.onboardingCompleted = body.onboardingCompleted;
    }
    if (body.caregiverName !== undefined) {
      updates.caregiverName = body.caregiverName;
    }
    if (body.caregiverConfig !== undefined) {
      updates.caregiverConfig = JSON.stringify(body.caregiverConfig);
    }
    if (body.childName !== undefined) {
      updates.childName = body.childName;
    }
    if (body.childConfig !== undefined) {
      updates.childConfig = JSON.stringify(body.childConfig);
    }

    await db.update(users).set(updates).where(eq(users.id, userId));

    const updated = await db
      .select()
      .from(users)
      .where(eq(users.id, userId))
      .get();

    if (!updated) {
      return c.json({ error: 'No fue posible actualizar el perfil' }, 500);
    }

    return c.json({ user: serializeUser(updated) }, 200);
  },
);

authRoutes.post(
  '/forgot-password',
  zValidator('json', forgotPasswordSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const normalizedEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);

    const user = await db
      .select({ id: users.id })
      .from(users)
      .where(eq(users.email, normalizedEmail))
      .get();

    if (user) {
      const rawToken = crypto.randomUUID();
      const tokenHash = await sha256Hex(rawToken);
      const now = new Date();
      const expiresAt = new Date(now.getTime() + 15 * 60 * 1000);

      await db.insert(passwordResets).values({
        id: crypto.randomUUID(),
        userId: user.id,
        tokenHash,
        expiresAt,
        createdAt: now,
      });
    }

    return c.json(
      {
        message:
          'Si el correo existe, enviamos un enlace para restablecer tu contraseña.',
      },
      200,
    );
  },
);
