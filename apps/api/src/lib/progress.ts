import type { UserProgress } from '../db';

export const PLANET_IDS = ['familia', 'tiempo', 'emocion'] as const;
export type PlanetId = (typeof PLANET_IDS)[number];

export const LEVELS_PER_PLANET = 5;

const ISO_DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const MS_PER_DAY = 86_400_000;

export type CompletedLevelsMap = Record<PlanetId, number[]>;
export type UnlockedBadgesMap = Record<string, string>;

export interface RawProgressState {
  completedLevels: CompletedLevelsMap;
  activityDates: string[];
  reviewLscCorrect: number;
  reviewSpanishCorrect: number;
  consecutiveNoHintsLevels: number;
  maxConsecutiveNoHintsLevels: number;
  maxWordCorrectionsInLevel: number;
  unlockedBadges: UnlockedBadgesMap;
}

export interface PlanetProgressSummary {
  id: PlanetId;
  unlocked: boolean;
  completedLevels: number[];
  completedCount: number;
  totalLevels: number;
}

export interface BadgeEvaluation {
  id: string;
  earned: boolean;
  progress: number;
  target: number;
  unlockedAt: string | null;
}

export interface AvatarRewardSpec {
  slot:
    | 'hair'
    | 'backHair'
    | 'eyes'
    | 'mouth'
    | 'outfit'
    | 'bottom'
    | 'shoes'
    | 'accessory';
  index: number;
  label: string;
}

export const AVATAR_REWARDS_BY_LEVEL: Record<number, AvatarRewardSpec[]> = {
  1: [
    { slot: 'hair', index: 6, label: 'Flequillo lateral' },
    { slot: 'eyes', index: 6, label: 'Ojos corazón' },
    { slot: 'mouth', index: 6, label: 'Colmillo feliz' },
    { slot: 'accessory', index: 0, label: 'Gorra estelar' },
  ],
  2: [
    { slot: 'hair', index: 11, label: 'Puntas al lado' },
    { slot: 'backHair', index: 6, label: 'Capas medias' },
    { slot: 'mouth', index: 7, label: 'Gatito ancho' },
    { slot: 'shoes', index: 2, label: 'Tenis morados' },
  ],
  3: [
    { slot: 'backHair', index: 12, label: 'Corte liso medio' },
    { slot: 'mouth', index: 8, label: 'Lengüita pícara' },
    { slot: 'mouth', index: 9, label: 'Sorpresa' },
    { slot: 'outfit', index: 6, label: 'Hoodie rosa' },
  ],
  4: [
    { slot: 'hair', index: 7, label: 'Flequillo recto amplio' },
    { slot: 'mouth', index: 10, label: 'Carcajada' },
    { slot: 'bottom', index: 6, label: 'Falda rosa lazo' },
  ],
  5: [
    { slot: 'hair', index: 12, label: 'Despeinado estelar' },
    { slot: 'backHair', index: 8, label: 'Coletas estrella' },
    { slot: 'eyes', index: 7, label: 'Pestañas amplias' },
    { slot: 'outfit', index: 7, label: 'Suéter gatito' },
  ],
  6: [
    { slot: 'backHair', index: 7, label: 'Rizos largos' },
    { slot: 'mouth', index: 11, label: 'Traviesa' },
    { slot: 'mouth', index: 12, label: 'Ondulada' },
  ],
  7: [
    { slot: 'hair', index: 8, label: 'Flequillo ligero' },
    { slot: 'backHair', index: 13, label: 'Coleta baja' },
    { slot: 'outfit', index: 8, label: 'Camisa corazón' },
  ],
  8: [
    { slot: 'hair', index: 13, label: 'Cortina masculina' },
    { slot: 'eyes', index: 8, label: 'Guiño travieso' },
    { slot: 'mouth', index: 13, label: 'Besito' },
    { slot: 'mouth', index: 14, label: 'Sonrisa radiante' },
  ],
  9: [
    { slot: 'backHair', index: 9, label: 'Moños espaciales' },
    { slot: 'mouth', index: 15, label: 'Puchero cómico' },
    { slot: 'bottom', index: 7, label: 'Falda corazón' },
  ],
  10: [
    { slot: 'hair', index: 9, label: 'Cortina ondulada' },
    { slot: 'backHair', index: 14, label: 'Corte clásico' },
    { slot: 'mouth', index: 16, label: 'Doble colmillo' },
    { slot: 'outfit', index: 9, label: 'Conjunto cárdigan' },
  ],
  11: [
    { slot: 'hair', index: 14, label: 'Mechón rebelde' },
    { slot: 'eyes', index: 9, label: 'Destello cósmico' },
    { slot: 'mouth', index: 17, label: 'Sonrisita tierna' },
  ],
  12: [
    { slot: 'backHair', index: 10, label: 'Coleta lateral' },
    { slot: 'mouth', index: 18, label: 'Dientes estelares' },
    { slot: 'mouth', index: 19, label: 'Curva serena' },
  ],
  13: [
    { slot: 'hair', index: 10, label: 'Flequillo estrella' },
    { slot: 'hair', index: 15, label: 'Largo partido' },
    { slot: 'mouth', index: 20, label: 'Zigzag espacial' },
  ],
  14: [
    { slot: 'backHair', index: 15, label: 'Estilo lobo' },
    { slot: 'eyes', index: 10, label: 'Mirada de lado' },
    { slot: 'mouth', index: 21, label: 'Asombrado' },
  ],
  15: [
    { slot: 'backHair', index: 11, label: 'Ondulado con lazo' },
    { slot: 'mouth', index: 22, label: 'Risa corazón' },
    { slot: 'mouth', index: 23, label: 'Media sonrisa' },
    { slot: 'outfit', index: 10, label: 'Vestido marinero' },
  ],
};

export function getNewlyUnlockedAvatarRewards(
  prevCompletedLevels: CompletedLevelsMap,
  nextCompletedLevels: CompletedLevelsMap,
): AvatarRewardSpec[] {
  const prevTotal = PLANET_IDS.reduce(
    (acc, id) => acc + prevCompletedLevels[id].length,
    0,
  );
  const nextTotal = PLANET_IDS.reduce(
    (acc, id) => acc + nextCompletedLevels[id].length,
    0,
  );
  if (nextTotal <= prevTotal) return [];
  const rewards: AvatarRewardSpec[] = [];
  for (let lvl = prevTotal + 1; lvl <= nextTotal; lvl += 1) {
    const items = AVATAR_REWARDS_BY_LEVEL[lvl];
    if (items) {
      rewards.push(...items);
    }
  }
  return rewards;
}

export interface ProgressResponsePayload {
  streakDays: number;
  activityDates: string[];
  reviewUnlocked: boolean;
  planets: PlanetProgressSummary[];
  stats: {
    totalCompletedLevels: number;
    completedPlanetsCount: number;
    reviewLscCorrect: number;
    reviewSpanishCorrect: number;
    consecutiveNoHintsLevels: number;
    maxConsecutiveNoHintsLevels: number;
    maxWordCorrectionsInLevel: number;
  };
  badges: BadgeEvaluation[];
}

export function createEmptyRawProgress(): RawProgressState {
  return {
    completedLevels: {
      familia: [],
      tiempo: [],
      emocion: [],
    },
    activityDates: [],
    reviewLscCorrect: 0,
    reviewSpanishCorrect: 0,
    consecutiveNoHintsLevels: 0,
    maxConsecutiveNoHintsLevels: 0,
    maxWordCorrectionsInLevel: 0,
    unlockedBadges: {},
  };
}

export function getUtcTodayIso(): string {
  return new Date().toISOString().slice(0, 10);
}

export function normalizeIsoDate(input?: string): string {
  if (!input || !ISO_DATE_RE.test(input)) {
    return getUtcTodayIso();
  }
  const parsed = parseIsoDateUtcMs(input);
  return parsed === null ? getUtcTodayIso() : input;
}

function parseIsoDateUtcMs(iso: string): number | null {
  if (!ISO_DATE_RE.test(iso)) return null;
  const [yearStr, monthStr, dayStr] = iso.split('-');
  const year = Number(yearStr);
  const month = Number(monthStr);
  const day = Number(dayStr);
  const ms = Date.UTC(year, month - 1, day);
  const check = new Date(ms);
  if (
    check.getUTCFullYear() !== year ||
    check.getUTCMonth() !== month - 1 ||
    check.getUTCDate() !== day
  ) {
    return null;
  }
  return ms;
}

function formatUtcMsToIso(ms: number): string {
  return new Date(ms).toISOString().slice(0, 10);
}

export function addActivityDate(dates: string[], dateIso: string): string[] {
  const valid = new Set<string>();
  for (const d of dates) {
    if (parseIsoDateUtcMs(d) !== null) {
      valid.add(d);
    }
  }
  if (parseIsoDateUtcMs(dateIso) !== null) {
    valid.add(dateIso);
  }
  return Array.from(valid).sort();
}

export function computeStreakDays(
  activityDates: string[],
  todayIso: string,
): number {
  const todayMs = parseIsoDateUtcMs(todayIso);
  if (todayMs === null || activityDates.length === 0) {
    return 0;
  }

  const validDates = new Set<string>();
  for (const d of activityDates) {
    if (d <= todayIso && parseIsoDateUtcMs(d) !== null) {
      validDates.add(d);
    }
  }

  if (validDates.size === 0) {
    return 0;
  }

  const yesterdayIso = formatUtcMsToIso(todayMs - MS_PER_DAY);
  let cursorMs: number;
  if (validDates.has(todayIso)) {
    cursorMs = todayMs;
  } else if (validDates.has(yesterdayIso)) {
    cursorMs = todayMs - MS_PER_DAY;
  } else {
    return 0;
  }

  let streak = 0;
  while (validDates.has(formatUtcMsToIso(cursorMs))) {
    streak += 1;
    cursorMs -= MS_PER_DAY;
  }
  return streak;
}

export function parseCompletedLevelsJson(rawJson: string): CompletedLevelsMap {
  const base: CompletedLevelsMap = {
    familia: [],
    tiempo: [],
    emocion: [],
  };
  try {
    const parsed = JSON.parse(rawJson) as Record<string, unknown>;
    for (const planetId of PLANET_IDS) {
      const value = parsed[planetId];
      if (Array.isArray(value)) {
        const clean = Array.from(
          new Set(
            value
              .map((n) => Number(n))
              .filter(
                (n) => Number.isInteger(n) && n >= 1 && n <= LEVELS_PER_PLANET,
              ),
          ),
        ).sort((a, b) => a - b);
        base[planetId] = clean;
      }
    }
  } catch {
    return base;
  }
  return base;
}

export function parseActivityDatesJson(rawJson: string): string[] {
  try {
    const parsed = JSON.parse(rawJson) as unknown;
    if (!Array.isArray(parsed)) return [];
    const valid = new Set<string>();
    for (const item of parsed) {
      if (typeof item === 'string' && parseIsoDateUtcMs(item) !== null) {
        valid.add(item);
      }
    }
    return Array.from(valid).sort();
  } catch {
    return [];
  }
}

export function parseUnlockedBadgesJson(rawJson: string): UnlockedBadgesMap {
  try {
    const parsed = JSON.parse(rawJson) as Record<string, unknown>;
    const result: UnlockedBadgesMap = {};
    for (const [key, val] of Object.entries(parsed)) {
      if (typeof val === 'string' && val.length > 0) {
        result[key] = val;
      }
    }
    return result;
  } catch {
    return {};
  }
}

export function parseRawProgressFromRow(
  row?: UserProgress | null,
): RawProgressState {
  if (!row) {
    return createEmptyRawProgress();
  }
  return {
    completedLevels: parseCompletedLevelsJson(row.completedLevelsJson),
    activityDates: parseActivityDatesJson(row.activityDatesJson),
    reviewLscCorrect: Math.max(0, row.reviewLscCorrect),
    reviewSpanishCorrect: Math.max(0, row.reviewSpanishCorrect),
    consecutiveNoHintsLevels: Math.max(0, row.consecutiveNoHintsLevels),
    maxConsecutiveNoHintsLevels: Math.max(0, row.maxConsecutiveNoHintsLevels),
    maxWordCorrectionsInLevel: Math.max(0, row.maxWordCorrectionsInLevel),
    unlockedBadges: parseUnlockedBadgesJson(row.unlockedBadgesJson),
  };
}

export function isPlanetUnlocked(
  completedLevels: CompletedLevelsMap,
  planetId: PlanetId,
): boolean {
  if (planetId === 'familia') return true;
  if (planetId === 'tiempo') {
    return completedLevels.familia.length >= LEVELS_PER_PLANET;
  }
  return (
    completedLevels.familia.length >= LEVELS_PER_PLANET &&
    completedLevels.tiempo.length >= LEVELS_PER_PLANET
  );
}

interface BadgeRule {
  id: string;
  target: number;
  getProgress: (ctx: {
    totalCompletedLevels: number;
    maxLevelsInAnyPlanet: number;
    completedPlanetsCount: number;
    reviewLscCorrect: number;
    reviewSpanishCorrect: number;
    maxConsecutiveNoHintsLevels: number;
    maxWordCorrectionsInLevel: number;
  }) => number;
}

const BADGE_RULES: BadgeRule[] = [
  {
    id: 'primer_contacto',
    target: 1,
    getProgress: (ctx) => Math.min(ctx.totalCompletedLevels, 1),
  },
  {
    id: 'en_orbita',
    target: 3,
    getProgress: (ctx) => Math.min(ctx.maxLevelsInAnyPlanet, 3),
  },
  {
    id: 'alienigena_experto',
    target: 5,
    getProgress: (ctx) => Math.min(ctx.reviewLscCorrect, 5),
  },
  {
    id: 'territorio_lunar',
    target: 5,
    getProgress: (ctx) => Math.min(ctx.reviewSpanishCorrect, 5),
  },
  {
    id: 'estrella_gemela',
    target: 1,
    getProgress: (ctx) => Math.min(ctx.completedPlanetsCount, 1),
  },
  {
    id: 'ojo_de_cometa',
    target: 3,
    getProgress: (ctx) => Math.min(ctx.maxConsecutiveNoHintsLevels, 3),
  },
  {
    id: 'astronauta_veterano',
    target: 2,
    getProgress: (ctx) => Math.min(ctx.completedPlanetsCount, 2),
  },
  {
    id: 'despegue',
    target: 3,
    getProgress: (ctx) => Math.min(ctx.maxWordCorrectionsInLevel, 3),
  },
  {
    id: 'explorador_cosmico',
    target: 3,
    getProgress: (ctx) => Math.min(ctx.completedPlanetsCount, 3),
  },
];

export function evaluateAndPersistBadges(
  raw: RawProgressState,
  nowIso: string = new Date().toISOString(),
): {
  unlockedBadges: UnlockedBadgesMap;
  badges: BadgeEvaluation[];
  newlyUnlockedBadges: string[];
} {
  const counts = PLANET_IDS.map((id) => raw.completedLevels[id].length);
  const totalCompletedLevels = counts.reduce((acc, c) => acc + c, 0);
  const maxLevelsInAnyPlanet = Math.max(0, ...counts);
  const completedPlanetsCount = counts.filter(
    (c) => c >= LEVELS_PER_PLANET,
  ).length;

  const unlockedBadges: UnlockedBadgesMap = { ...raw.unlockedBadges };
  const newlyUnlockedBadges: string[] = [];

  const ctx = {
    totalCompletedLevels,
    maxLevelsInAnyPlanet,
    completedPlanetsCount,
    reviewLscCorrect: raw.reviewLscCorrect,
    reviewSpanishCorrect: raw.reviewSpanishCorrect,
    maxConsecutiveNoHintsLevels: raw.maxConsecutiveNoHintsLevels,
    maxWordCorrectionsInLevel: raw.maxWordCorrectionsInLevel,
  };

  const badges: BadgeEvaluation[] = BADGE_RULES.map((rule) => {
    const rawProgress = Math.max(0, rule.getProgress(ctx));
    const alreadyEarnedAt = unlockedBadges[rule.id];
    const conditionMet = rawProgress >= rule.target;

    let earnedAt: string | null = alreadyEarnedAt ?? null;
    if (!earnedAt && conditionMet) {
      earnedAt = nowIso;
      unlockedBadges[rule.id] = earnedAt;
      newlyUnlockedBadges.push(rule.id);
    }

    const earned = earnedAt !== null;
    return {
      id: rule.id,
      earned,
      progress: earned ? rule.target : Math.min(rawProgress, rule.target),
      target: rule.target,
      unlockedAt: earnedAt,
    };
  });

  return {
    unlockedBadges,
    badges,
    newlyUnlockedBadges,
  };
}

export function buildProgressResponse(
  raw: RawProgressState,
  todayIso: string,
): ProgressResponsePayload {
  const planets: PlanetProgressSummary[] = PLANET_IDS.map((id) => {
    const completed = raw.completedLevels[id];
    return {
      id,
      unlocked: isPlanetUnlocked(raw.completedLevels, id),
      completedLevels: completed,
      completedCount: completed.length,
      totalLevels: LEVELS_PER_PLANET,
    };
  });

  const totalCompletedLevels = planets.reduce(
    (acc, p) => acc + p.completedCount,
    0,
  );
  const completedPlanetsCount = planets.filter(
    (p) => p.completedCount >= LEVELS_PER_PLANET,
  ).length;

  const { badges } = evaluateAndPersistBadges(raw);

  return {
    streakDays: computeStreakDays(raw.activityDates, todayIso),
    activityDates: raw.activityDates,
    reviewUnlocked: totalCompletedLevels >= 1,
    planets,
    stats: {
      totalCompletedLevels,
      completedPlanetsCount,
      reviewLscCorrect: raw.reviewLscCorrect,
      reviewSpanishCorrect: raw.reviewSpanishCorrect,
      consecutiveNoHintsLevels: raw.consecutiveNoHintsLevels,
      maxConsecutiveNoHintsLevels: raw.maxConsecutiveNoHintsLevels,
      maxWordCorrectionsInLevel: raw.maxWordCorrectionsInLevel,
    },
    badges,
  };
}
