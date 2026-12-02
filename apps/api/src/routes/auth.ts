import { zValidator } from '@hono/zod-validator';
import { and, desc, eq, isNull } from 'drizzle-orm';
import { Hono } from 'hono';
import { z } from 'zod';
import { getDb, passwordResets, userProgress, users, type User } from '../db';
import {
  hashPassword,
  sha256Hex,
  signAuthToken,
  verifyPassword,
} from '../lib/crypto';
import {
  createEmailService,
  EmailDeliveryError,
  getAppPublicUrl,
} from '../lib/email';
import {
  renderPasswordResetTemplate,
  renderVerifyEmailTemplate,
  renderWelcomeTemplate,
} from '../lib/email-templates';
import {
  deleteOtpById,
  issueOtp,
  OTP_RESEND_COOLDOWN_SECONDS,
  verifyAndConsumeOtp,
} from '../lib/otp';
import { getJwtSecret, requireAuth } from '../middleware/auth';
import type { AppEnv } from '../types/env';

export const authRoutes = new Hono<AppEnv>();

const VERIFY_EMAIL_TTL_MINUTES = 10;
const PASSWORD_RESET_OTP_TTL_MINUTES = 15;
const PASSWORD_RESET_TOKEN_TTL_MINUTES = 10;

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

const verifyEmailSchema = z.object({
  email: z.string().trim().email('Ingresa un correo válido'),
  code: z
    .string()
    .trim()
    .regex(/^\d{6}$/, 'Ingresa el código de 6 dígitos'),
});

const resendVerificationSchema = z.object({
  email: z.string().trim().email('Ingresa un correo válido'),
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

const verifyResetOtpSchema = z.object({
  email: z.string().trim().email('Ingresa un correo válido'),
  code: z
    .string()
    .trim()
    .regex(/^\d{6}$/, 'Ingresa el código de 6 dígitos'),
});

const resetPasswordSchema = z.object({
  resetToken: z.string().trim().min(10, 'Token de restablecimiento inválido'),
  newPassword: z
    .string()
    .min(6, 'La nueva contraseña debe tener al menos 6 caracteres'),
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
    emailVerified: row.emailVerified,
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

function mapOtpVerifyError(result: {
  reason: 'invalid' | 'expired' | 'too_many_attempts';
  remainingAttempts?: number;
}): { error: string; code: string } {
  if (result.reason === 'expired') {
    return {
      error: 'Tu código expiró. Solicita uno nuevo para continuar.',
      code: 'OTP_EXPIRED',
    };
  }
  if (result.reason === 'too_many_attempts') {
    return {
      error:
        'Superaste el máximo de intentos. Solicita un nuevo código por correo.',
      code: 'OTP_TOO_MANY_ATTEMPTS',
    };
  }
  const suffix =
    result.remainingAttempts && result.remainingAttempts > 0
      ? ` (te quedan ${result.remainingAttempts} intento${result.remainingAttempts === 1 ? '' : 's'})`
      : '';
  return {
    error: `El código ingresado no es correcto${suffix}.`,
    code: 'OTP_INVALID',
  };
}

authRoutes.post(
  '/register',
  zValidator('json', registerSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const normalizedEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);
    const now = new Date();

    const existing = await db
      .select()
      .from(users)
      .where(eq(users.email, normalizedEmail))
      .get();

    if (existing && existing.emailVerified) {
      return c.json({ error: 'Este correo ya está registrado' }, 409);
    }

    const passwordHash = await hashPassword(body.password);
    let userId: string;

    if (existing && !existing.emailVerified) {
      userId = existing.id;
      await db
        .update(users)
        .set({
          displayName: body.name,
          caregiverName: body.name,
          phone: body.phone,
          passwordHash,
          updatedAt: now,
        })
        .where(eq(users.id, userId));
    } else {
      userId = crypto.randomUUID();
      await db.insert(users).values({
        id: userId,
        email: normalizedEmail,
        displayName: body.name,
        phone: body.phone,
        passwordHash,
        emailVerified: false,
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
    }

    const otpResult = await issueOtp(db, c.env, {
      userId,
      email: normalizedEmail,
      purpose: 'verify_email',
      ttlMinutes: VERIFY_EMAIL_TTL_MINUTES,
    });

    if (!otpResult.ok) {
      if (otpResult.reason === 'cooldown') {
        return c.json(
          {
            requiresVerification: true,
            email: normalizedEmail,
            cooldownSeconds: otpResult.retryAfterSeconds,
            message:
              'Ya enviamos un código a tu correo. Revisa tu bandeja o espera unos segundos para reenviar.',
          },
          200,
        );
      }
      return c.json(
        {
          error:
            'Alcanzaste el límite diario de códigos para este correo. Intenta más tarde.',
        },
        429,
      );
    }

    const rendered = renderVerifyEmailTemplate({
      name: body.name,
      code: otpResult.code,
      expiresMinutes: otpResult.expiresMinutes,
      appUrl: getAppPublicUrl(c.env),
    });

    try {
      const emailService = createEmailService(c.env);
      await emailService.send({
        to: { email: normalizedEmail, name: body.name },
        subject: rendered.subject,
        html: rendered.html,
        text: rendered.text,
        tags: ['verify-email-otp'],
      });
    } catch (error) {
      await deleteOtpById(db, otpResult.id);
      const msg =
        error instanceof EmailDeliveryError
          ? error.message
          : 'No pudimos enviar el correo de verificación. Intenta de nuevo.';
      return c.json({ error: msg }, 502);
    }

    return c.json(
      {
        requiresVerification: true,
        email: normalizedEmail,
        cooldownSeconds: otpResult.cooldownSeconds,
        message: 'Te enviamos un código de 6 dígitos a tu correo.',
      },
      201,
    );
  },
);

authRoutes.post(
  '/verify-email',
  zValidator('json', verifyEmailSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const normalizedEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);

    const check = await verifyAndConsumeOtp(db, c.env, {
      email: normalizedEmail,
      purpose: 'verify_email',
      code: body.code,
    });

    if (!check.ok) {
      const mapped = mapOtpVerifyError(check);
      return c.json(mapped, 400);
    }

    const now = new Date();
    await db
      .update(users)
      .set({
        emailVerified: true,
        emailVerifiedAt: now,
        updatedAt: now,
      })
      .where(eq(users.id, check.userId));

    const verifiedUser = await db
      .select()
      .from(users)
      .where(eq(users.id, check.userId))
      .get();

    if (!verifiedUser) {
      return c.json({ error: 'Usuario no encontrado' }, 404);
    }

    // Send welcome email in the background so verification completes fast and reliably.
    const welcomeTask = (async () => {
      try {
        const rendered = renderWelcomeTemplate({
          name: verifiedUser.displayName,
          appUrl: getAppPublicUrl(c.env),
        });
        const emailService = createEmailService(c.env);
        await emailService.send({
          to: { email: verifiedUser.email, name: verifiedUser.displayName },
          subject: rendered.subject,
          html: rendered.html,
          text: rendered.text,
          tags: ['welcome'],
        });
      } catch (err) {
        console.error('Welcome email failed (non-blocking):', err);
      }
    })();

    try {
      c.executionCtx.waitUntil(welcomeTask);
    } catch {
      await welcomeTask;
    }

    const token = await signAuthToken(
      { id: verifiedUser.id, email: verifiedUser.email },
      getJwtSecret(c.env),
    );

    return c.json({ token, user: serializeUser(verifiedUser) }, 200);
  },
);

authRoutes.post(
  '/resend-verification',
  zValidator('json', resendVerificationSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const normalizedEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);

    const user = await db
      .select()
      .from(users)
      .where(eq(users.email, normalizedEmail))
      .get();

    if (!user || user.emailVerified) {
      return c.json(
        {
          message:
            'Si la cuenta está pendiente de verificación, enviamos un nuevo código a tu correo.',
          cooldownSeconds: OTP_RESEND_COOLDOWN_SECONDS,
        },
        200,
      );
    }

    const otpResult = await issueOtp(db, c.env, {
      userId: user.id,
      email: normalizedEmail,
      purpose: 'verify_email',
      ttlMinutes: VERIFY_EMAIL_TTL_MINUTES,
    });

    if (!otpResult.ok) {
      if (otpResult.reason === 'cooldown') {
        return c.json(
          {
            error: `Espera ${otpResult.retryAfterSeconds} segundos antes de pedir otro código.`,
            code: 'OTP_COOLDOWN',
            retryAfterSeconds: otpResult.retryAfterSeconds,
          },
          429,
        );
      }
      return c.json(
        {
          error:
            'Alcanzaste el límite diario de códigos para este correo. Intenta más tarde.',
          code: 'OTP_DAILY_LIMIT',
        },
        429,
      );
    }

    const rendered = renderVerifyEmailTemplate({
      name: user.displayName,
      code: otpResult.code,
      expiresMinutes: otpResult.expiresMinutes,
      appUrl: getAppPublicUrl(c.env),
    });

    try {
      const emailService = createEmailService(c.env);
      await emailService.send({
        to: { email: user.email, name: user.displayName },
        subject: rendered.subject,
        html: rendered.html,
        text: rendered.text,
        tags: ['verify-email-otp'],
      });
    } catch (error) {
      await deleteOtpById(db, otpResult.id);
      const msg =
        error instanceof EmailDeliveryError
          ? error.message
          : 'No pudimos reenviar el código en este momento.';
      return c.json({ error: msg }, 502);
    }

    return c.json(
      {
        message: 'Enviamos un nuevo código de 6 dígitos a tu correo.',
        cooldownSeconds: otpResult.cooldownSeconds,
      },
      200,
    );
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

    if (!user.emailVerified) {
      return c.json(
        {
          error: 'Debes verificar tu correo con el código de 6 dígitos antes de ingresar.',
          code: 'EMAIL_NOT_VERIFIED',
          email: user.email,
        },
        403,
      );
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
      .select({
        id: users.id,
        email: users.email,
        displayName: users.displayName,
      })
      .from(users)
      .where(eq(users.email, normalizedEmail))
      .get();

    if (user) {
      const otpResult = await issueOtp(db, c.env, {
        userId: user.id,
        email: normalizedEmail,
        purpose: 'password_reset',
        ttlMinutes: PASSWORD_RESET_OTP_TTL_MINUTES,
      });

      if (otpResult.ok) {
        const rendered = renderPasswordResetTemplate({
          name: user.displayName,
          code: otpResult.code,
          expiresMinutes: otpResult.expiresMinutes,
          appUrl: getAppPublicUrl(c.env),
        });

        try {
          const emailService = createEmailService(c.env);
          await emailService.send({
            to: { email: user.email, name: user.displayName },
            subject: rendered.subject,
            html: rendered.html,
            text: rendered.text,
            tags: ['password-reset-otp'],
          });
        } catch (error) {
          await deleteOtpById(db, otpResult.id);
          console.error('Password reset email error:', error);
          const msg =
            error instanceof EmailDeliveryError
              ? error.message
              : 'No pudimos enviar el código en este momento.';
          return c.json({ error: msg }, 502);
        }
      } else if (otpResult.reason === 'cooldown') {
        return c.json(
          {
            error: `Espera ${otpResult.retryAfterSeconds} segundos antes de pedir otro código.`,
            code: 'OTP_COOLDOWN',
            retryAfterSeconds: otpResult.retryAfterSeconds,
          },
          429,
        );
      }
    }

    return c.json(
      {
        message:
          'Si el correo está registrado, te enviamos un código de 6 dígitos para recuperar tu contraseña.',
        cooldownSeconds: OTP_RESEND_COOLDOWN_SECONDS,
      },
      200,
    );
  },
);

authRoutes.post(
  '/verify-reset-otp',
  zValidator('json', verifyResetOtpSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const normalizedEmail = body.email.toLowerCase();
    const db = getDb(c.env.DB);

    const check = await verifyAndConsumeOtp(db, c.env, {
      email: normalizedEmail,
      purpose: 'password_reset',
      code: body.code,
    });

    if (!check.ok) {
      const mapped = mapOtpVerifyError(check);
      return c.json(mapped, 400);
    }

    const now = new Date();
    const rawResetToken = `${crypto.randomUUID()}-${crypto.randomUUID()}`;
    const tokenHash = await sha256Hex(rawResetToken);
    const expiresAt = new Date(
      now.getTime() + PASSWORD_RESET_TOKEN_TTL_MINUTES * 60 * 1000,
    );

    // Invalidate any older unused reset tokens for this user.
    await db
      .update(passwordResets)
      .set({ usedAt: now })
      .where(
        and(
          eq(passwordResets.userId, check.userId),
          isNull(passwordResets.usedAt),
        ),
      );

    await db.insert(passwordResets).values({
      id: crypto.randomUUID(),
      userId: check.userId,
      tokenHash,
      expiresAt,
      createdAt: now,
    });

    return c.json(
      {
        resetToken: rawResetToken,
        message: 'Código verificado. Ahora crea tu nueva contraseña.',
      },
      200,
    );
  },
);

authRoutes.post(
  '/reset-password',
  zValidator('json', resetPasswordSchema, validationHook),
  async (c) => {
    const body = c.req.valid('json');
    const db = getDb(c.env.DB);
    const now = new Date();
    const tokenHash = await sha256Hex(body.resetToken);

    const record = await db
      .select()
      .from(passwordResets)
      .where(
        and(
          eq(passwordResets.tokenHash, tokenHash),
          isNull(passwordResets.usedAt),
        ),
      )
      .orderBy(desc(passwordResets.createdAt))
      .get();

    if (!record) {
      return c.json(
        { error: 'El enlace o código ya fue usado o no es válido.' },
        400,
      );
    }

    if (record.expiresAt.getTime() <= now.getTime()) {
      await db
        .update(passwordResets)
        .set({ usedAt: now })
        .where(eq(passwordResets.id, record.id));
      return c.json(
        { error: 'Tu sesión de recuperación expiró. Solicita un código nuevo.' },
        400,
      );
    }

    const newPasswordHash = await hashPassword(body.newPassword);

    await db
      .update(users)
      .set({
        passwordHash: newPasswordHash,
        emailVerified: true,
        emailVerifiedAt: now,
        updatedAt: now,
      })
      .where(eq(users.id, record.userId));

    await db
      .update(passwordResets)
      .set({ usedAt: now })
      .where(eq(passwordResets.id, record.id));

    return c.json(
      {
        message:
          'Tu contraseña se actualizó correctamente. Ya puedes iniciar sesión.',
      },
      200,
    );
  },
);
