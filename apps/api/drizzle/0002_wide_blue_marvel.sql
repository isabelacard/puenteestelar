CREATE TABLE `user_progress` (
	`user_id` text PRIMARY KEY NOT NULL,
	`completed_levels_json` text DEFAULT '{}' NOT NULL,
	`activity_dates_json` text DEFAULT '[]' NOT NULL,
	`review_lsc_correct` integer DEFAULT 0 NOT NULL,
	`review_spanish_correct` integer DEFAULT 0 NOT NULL,
	`consecutive_no_hints_levels` integer DEFAULT 0 NOT NULL,
	`max_consecutive_no_hints_levels` integer DEFAULT 0 NOT NULL,
	`max_word_corrections_in_level` integer DEFAULT 0 NOT NULL,
	`unlocked_badges_json` text DEFAULT '{}' NOT NULL,
	`updated_at` integer DEFAULT (unixepoch()) NOT NULL,
	FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE cascade
);
