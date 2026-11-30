import { zValidator } from '@hono/zod-validator';
import { eq } from 'drizzle-orm';
import { Hono } from 'hono';
import { z } from 'zod';
import { getDb, userProgress } from '../db';
import {
  addActivityDate,
  buildProgressResponse,
  evaluateAndPersistBadges,
  getNewlyUnlockedAvatarRewards,
  isPlanetUnlocked,
  LEVELS_PER_PLANET,
  normalizeIsoDate,
  parseRawProgressFromRow,
  PLANET_IDS,
} from '../lib/progress';
import { requireAuth } from '../middleware/auth';
import type { AppEnv } from '../types/env';

export const progressRoutes = new Hono<AppEnv>();

const isoDateSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Fecha inválida');

const levelCompleteSchema = z.object({
  planetId: z.enum(PLANET_IDS),
  levelNumber: z.number().int().min(1).max(LEVELS_PER_PLANET),
  usedHints: z.boolean().optional().default(false),
  correctedWordsCount: z.number().int().min(0).max(50).optional().default(0),
  activityDate: isoDateSchema.optional(),
});

const reviewSessionSchema = z.object({
  lscCorrectDelta: z.number().int().min(0).max(100).optional().default(0),
  spanishCorrectDelta: z.number().int().min(0).max(100).optional().default(0),
  correctedWordsCount: z.number().int().min(0).max(50).optional().default(0),
  activityDate: isoDateSchema.optional(),
});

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

progressRoutes.use('*', requireAuth);

progressRoutes.get('/', async (c) => {
  const userId = c.get('userId');
  const todayIso = normalizeIsoDate(c.req.query('today'));
  const db = getDb(c.env.DB);

  const row = await db
    .select()
    .from(userProgress)
    .where(eq(userProgress.userId, userId))
    .get();

  const raw = parseRawProgressFromRow(row);
  return c.json({ progress: buildProgressResponse(raw, todayIso) }, 200);
});

progressRoutes.post(
  '/level-complete',
  zValidator('json', levelCompleteSchema, validationHook),
  async (c) => {
    const userId = c.get('userId');
    const body = c.req.valid('json');
    const todayIso = normalizeIsoDate(body.activityDate);
    const db = getDb(c.env.DB);

    const existingRow = await db
      .select()
      .from(userProgress)
      .where(eq(userProgress.userId, userId))
      .get();

    const raw = parseRawProgressFromRow(existingRow);

    if (!isPlanetUnlocked(raw.completedLevels, body.planetId)) {
      return c.json(
        { error: 'Completa el planeta anterior para desbloquear este nivel.' },
        400,
      );
    }

    const currentPlanetLevels = raw.completedLevels[body.planetId];
    const maxAllowedLevel = currentPlanetLevels.length + 1;
    if (body.levelNumber > maxAllowedLevel) {
      return c.json(
        { error: 'Debes completar los niveles anteriores en orden.' },
        400,
      );
    }

    const prevCompletedLevels = raw.completedLevels;
    const updatedPlanetLevels = Array.from(
      new Set([...currentPlanetLevels, body.levelNumber]),
    ).sort((a, b) => a - b);

    raw.completedLevels = {
      ...raw.completedLevels,
      [body.planetId]: updatedPlanetLevels,
    };
    const newlyUnlockedRewards = getNewlyUnlockedAvatarRewards(
      prevCompletedLevels,
      raw.completedLevels,
    );
    raw.activityDates = addActivityDate(raw.activityDates, todayIso);

    if (body.usedHints) {
      raw.consecutiveNoHintsLevels = 0;
    } else {
      raw.consecutiveNoHintsLevels += 1;
      raw.maxConsecutiveNoHintsLevels = Math.max(
        raw.maxConsecutiveNoHintsLevels,
        raw.consecutiveNoHintsLevels,
      );
    }

    raw.maxWordCorrectionsInLevel = Math.max(
      raw.maxWordCorrectionsInLevel,
      body.correctedWordsCount,
    );

    const now = new Date();
    const { unlockedBadges, newlyUnlockedBadges } = evaluateAndPersistBadges(
      raw,
      now.toISOString(),
    );
    raw.unlockedBadges = unlockedBadges;

    const values = {
      userId,
      completedLevelsJson: JSON.stringify(raw.completedLevels),
      activityDatesJson: JSON.stringify(raw.activityDates),
      reviewLscCorrect: raw.reviewLscCorrect,
      reviewSpanishCorrect: raw.reviewSpanishCorrect,
      consecutiveNoHintsLevels: raw.consecutiveNoHintsLevels,
      maxConsecutiveNoHintsLevels: raw.maxConsecutiveNoHintsLevels,
      maxWordCorrectionsInLevel: raw.maxWordCorrectionsInLevel,
      unlockedBadgesJson: JSON.stringify(raw.unlockedBadges),
      updatedAt: now,
    };

    await db
      .insert(userProgress)
      .values(values)
      .onConflictDoUpdate({
        target: userProgress.userId,
        set: {
          completedLevelsJson: values.completedLevelsJson,
          activityDatesJson: values.activityDatesJson,
          consecutiveNoHintsLevels: values.consecutiveNoHintsLevels,
          maxConsecutiveNoHintsLevels: values.maxConsecutiveNoHintsLevels,
          maxWordCorrectionsInLevel: values.maxWordCorrectionsInLevel,
          unlockedBadgesJson: values.unlockedBadgesJson,
          updatedAt: values.updatedAt,
        },
      });

    return c.json(
      {
        progress: buildProgressResponse(raw, todayIso),
        newlyUnlockedBadges,
        newlyUnlockedRewards,
      },
      200,
    );
  },
);

progressRoutes.post(
  '/review-session',
  zValidator('json', reviewSessionSchema, validationHook),
  async (c) => {
    const userId = c.get('userId');
    const body = c.req.valid('json');
    const todayIso = normalizeIsoDate(body.activityDate);
    const db = getDb(c.env.DB);

    const existingRow = await db
      .select()
      .from(userProgress)
      .where(eq(userProgress.userId, userId))
      .get();

    const raw = parseRawProgressFromRow(existingRow);

    const totalCompletedLevels = PLANET_IDS.reduce(
      (acc, id) => acc + raw.completedLevels[id].length,
      0,
    );

    if (totalCompletedLevels < 1) {
      return c.json(
        { error: 'Completa el nivel 1 para desbloquear el modo repaso' },
        400,
      );
    }

    raw.reviewLscCorrect += body.lscCorrectDelta;
    raw.reviewSpanishCorrect += body.spanishCorrectDelta;
    raw.maxWordCorrectionsInLevel = Math.max(
      raw.maxWordCorrectionsInLevel,
      body.correctedWordsCount,
    );

    if (body.lscCorrectDelta + body.spanishCorrectDelta > 0) {
      raw.activityDates = addActivityDate(raw.activityDates, todayIso);
    }

    const now = new Date();
    const { unlockedBadges, newlyUnlockedBadges } = evaluateAndPersistBadges(
      raw,
      now.toISOString(),
    );
    raw.unlockedBadges = unlockedBadges;

    const values = {
      userId,
      completedLevelsJson: JSON.stringify(raw.completedLevels),
      activityDatesJson: JSON.stringify(raw.activityDates),
      reviewLscCorrect: raw.reviewLscCorrect,
      reviewSpanishCorrect: raw.reviewSpanishCorrect,
      consecutiveNoHintsLevels: raw.consecutiveNoHintsLevels,
      maxConsecutiveNoHintsLevels: raw.maxConsecutiveNoHintsLevels,
      maxWordCorrectionsInLevel: raw.maxWordCorrectionsInLevel,
      unlockedBadgesJson: JSON.stringify(raw.unlockedBadges),
      updatedAt: now,
    };

    await db
      .insert(userProgress)
      .values(values)
      .onConflictDoUpdate({
        target: userProgress.userId,
        set: {
          activityDatesJson: values.activityDatesJson,
          reviewLscCorrect: values.reviewLscCorrect,
          reviewSpanishCorrect: values.reviewSpanishCorrect,
          maxWordCorrectionsInLevel: values.maxWordCorrectionsInLevel,
          unlockedBadgesJson: values.unlockedBadgesJson,
          updatedAt: values.updatedAt,
        },
      });

    return c.json(
      {
        progress: buildProgressResponse(raw, todayIso),
        newlyUnlockedBadges,
      },
      200,
    );
  },
);
