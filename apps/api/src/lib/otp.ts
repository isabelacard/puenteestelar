import { and, desc, eq, gt, isNull } from 'drizzle-orm';
import { emailOtps, getDb } from '../db';
import { getJwtSecret } from '../middleware/auth';
import type { Bindings } from '../types/env';
import {
  constantTimeEqualHex,
  generateNumericOtp,
  sha256Hex,
} from './crypto';

export type OtpPurpose = 'verify_email' | 'password_reset';

export const OTP_RESEND_COOLDOWN_SECONDS = 60;
const OTP_MAX_ATTEMPTS = 5;
const OTP_MAX_DAILY_PER_EMAIL = 10;

type DbInstance = ReturnType<typeof getDb>;

async function hashOtpCode(
  purpose: OtpPurpose,
  email: string,
  code: string,
  secret: string,
): Promise<string> {
  return sha256Hex(`${purpose}:${email.toLowerCase()}:${code}:${secret}`);
}

export type IssueOtpResult =
  | {
      ok: true;
      id: string;
      code: string;
      expiresMinutes: number;
      cooldownSeconds: number;
    }
  | { ok: false; reason: 'cooldown'; retryAfterSeconds: number }
  | { ok: false; reason: 'daily_limit' };

export async function deleteOtpById(db: DbInstance, id: string): Promise<void> {
  await db.delete(emailOtps).where(eq(emailOtps.id, id));
}

export async function issueOtp(
  db: DbInstance,
  env: Bindings,
  params: {
    userId: string;
    email: string;
    purpose: OtpPurpose;
    ttlMinutes: number;
  },
): Promise<IssueOtpResult> {
  const normalizedEmail = params.email.toLowerCase();
  const now = new Date();

  const latest = await db
    .select({ createdAt: emailOtps.createdAt })
    .from(emailOtps)
    .where(
      and(
        eq(emailOtps.email, normalizedEmail),
        eq(emailOtps.purpose, params.purpose),
      ),
    )
    .orderBy(desc(emailOtps.createdAt))
    .get();

  if (latest) {
    const elapsedSec = Math.floor(
      (now.getTime() - latest.createdAt.getTime()) / 1000,
    );
    if (elapsedSec < OTP_RESEND_COOLDOWN_SECONDS) {
      return {
        ok: false,
        reason: 'cooldown',
        retryAfterSeconds: Math.max(1, OTP_RESEND_COOLDOWN_SECONDS - elapsedSec),
      };
    }
  }

  const dayAgo = new Date(now.getTime() - 24 * 60 * 60 * 1000);
  const recent24h = await db
    .select({ id: emailOtps.id })
    .from(emailOtps)
    .where(
      and(
        eq(emailOtps.email, normalizedEmail),
        gt(emailOtps.createdAt, dayAgo),
      ),
    )
    .all();

  if (recent24h.length >= OTP_MAX_DAILY_PER_EMAIL) {
    return { ok: false, reason: 'daily_limit' };
  }

  // Invalidate any previous unconsumed OTPs for the same email & purpose.
  await db
    .update(emailOtps)
    .set({ consumedAt: now })
    .where(
      and(
        eq(emailOtps.email, normalizedEmail),
        eq(emailOtps.purpose, params.purpose),
        isNull(emailOtps.consumedAt),
      ),
    );

  const code = generateNumericOtp(6);
  const codeHash = await hashOtpCode(
    params.purpose,
    normalizedEmail,
    code,
    getJwtSecret(env),
  );
  const expiresAt = new Date(now.getTime() + params.ttlMinutes * 60 * 1000);

  const otpId = crypto.randomUUID();
  await db.insert(emailOtps).values({
    id: otpId,
    userId: params.userId,
    email: normalizedEmail,
    purpose: params.purpose,
    codeHash,
    attempts: 0,
    expiresAt,
    createdAt: now,
  });

  return {
    ok: true,
    id: otpId,
    code,
    expiresMinutes: params.ttlMinutes,
    cooldownSeconds: OTP_RESEND_COOLDOWN_SECONDS,
  };
}

export type VerifyOtpResult =
  | { ok: true; userId: string }
  | {
      ok: false;
      reason: 'invalid' | 'expired' | 'too_many_attempts';
      remainingAttempts?: number;
    };

export async function verifyAndConsumeOtp(
  db: DbInstance,
  env: Bindings,
  params: {
    email: string;
    purpose: OtpPurpose;
    code: string;
  },
): Promise<VerifyOtpResult> {
  const normalizedEmail = params.email.toLowerCase();
  const cleanCode = params.code.replace(/\D/g, '');
  const now = new Date();

  const record = await db
    .select()
    .from(emailOtps)
    .where(
      and(
        eq(emailOtps.email, normalizedEmail),
        eq(emailOtps.purpose, params.purpose),
        isNull(emailOtps.consumedAt),
      ),
    )
    .orderBy(desc(emailOtps.createdAt))
    .get();

  if (!record) {
    return { ok: false, reason: 'invalid' };
  }

  if (record.expiresAt.getTime() <= now.getTime()) {
    await db
      .update(emailOtps)
      .set({ consumedAt: now })
      .where(eq(emailOtps.id, record.id));
    return { ok: false, reason: 'expired' };
  }

  if (record.attempts >= OTP_MAX_ATTEMPTS) {
    await db
      .update(emailOtps)
      .set({ consumedAt: now })
      .where(eq(emailOtps.id, record.id));
    return { ok: false, reason: 'too_many_attempts' };
  }

  const candidateHash = await hashOtpCode(
    params.purpose,
    normalizedEmail,
    cleanCode,
    getJwtSecret(env),
  );

  if (!constantTimeEqualHex(candidateHash, record.codeHash)) {
    const nextAttempts = record.attempts + 1;
    const exhausted = nextAttempts >= OTP_MAX_ATTEMPTS;
    await db
      .update(emailOtps)
      .set({
        attempts: nextAttempts,
        ...(exhausted ? { consumedAt: now } : {}),
      })
      .where(eq(emailOtps.id, record.id));

    if (exhausted) {
      return { ok: false, reason: 'too_many_attempts' };
    }
    return {
      ok: false,
      reason: 'invalid',
      remainingAttempts: OTP_MAX_ATTEMPTS - nextAttempts,
    };
  }

  await db
    .update(emailOtps)
    .set({ consumedAt: now })
    .where(eq(emailOtps.id, record.id));

  return { ok: true, userId: record.userId };
}
