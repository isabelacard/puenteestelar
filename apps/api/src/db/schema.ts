import { sql } from 'drizzle-orm';
import { integer, sqliteTable, text } from 'drizzle-orm/sqlite-core';

export const users = sqliteTable('users', {
  id: text('id').primaryKey(),
  email: text('email').notNull().unique(),
  displayName: text('display_name').notNull(),
  phone: text('phone').notNull().default(''),
  passwordHash: text('password_hash').notNull().default(''),
  onboardingCompleted: integer('onboarding_completed', { mode: 'boolean' })
    .notNull()
    .default(false),
  caregiverName: text('caregiver_name').notNull().default('Molly'),
  caregiverConfig: text('caregiver_config')
    .notNull()
    .default('{"hair":0,"backHair":0,"antenna":0,"color":0}'),
  childName: text('child_name').notNull().default('Daniel'),
  childConfig: text('child_config')
    .notNull()
    .default('{"hair":0,"backHair":0,"antenna":0,"color":0}'),
  createdAt: integer('created_at', { mode: 'timestamp' }).notNull(),
  updatedAt: integer('updated_at', { mode: 'timestamp' })
    .notNull()
    .default(sql`(unixepoch())`),
});

export const passwordResets = sqliteTable('password_resets', {
  id: text('id').primaryKey(),
  userId: text('user_id')
    .notNull()
    .references(() => users.id, { onDelete: 'cascade' }),
  tokenHash: text('token_hash').notNull(),
  expiresAt: integer('expires_at', { mode: 'timestamp' }).notNull(),
  usedAt: integer('used_at', { mode: 'timestamp' }),
  createdAt: integer('created_at', { mode: 'timestamp' }).notNull(),
});

export const userProgress = sqliteTable('user_progress', {
  userId: text('user_id')
    .primaryKey()
    .references(() => users.id, { onDelete: 'cascade' }),
  completedLevelsJson: text('completed_levels_json').notNull().default('{}'),
  activityDatesJson: text('activity_dates_json').notNull().default('[]'),
  reviewLscCorrect: integer('review_lsc_correct').notNull().default(0),
  reviewSpanishCorrect: integer('review_spanish_correct').notNull().default(0),
  consecutiveNoHintsLevels: integer('consecutive_no_hints_levels')
    .notNull()
    .default(0),
  maxConsecutiveNoHintsLevels: integer('max_consecutive_no_hints_levels')
    .notNull()
    .default(0),
  maxWordCorrectionsInLevel: integer('max_word_corrections_in_level')
    .notNull()
    .default(0),
  unlockedBadgesJson: text('unlocked_badges_json').notNull().default('{}'),
  updatedAt: integer('updated_at', { mode: 'timestamp' })
    .notNull()
    .default(sql`(unixepoch())`),
});

export type User = typeof users.$inferSelect;
export type NewUser = typeof users.$inferInsert;
export type PasswordReset = typeof passwordResets.$inferSelect;
export type UserProgress = typeof userProgress.$inferSelect;
export type NewUserProgress = typeof userProgress.$inferInsert;
