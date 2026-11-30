CREATE TABLE `password_resets` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`token_hash` text NOT NULL,
	`expires_at` integer NOT NULL,
	`used_at` integer,
	`created_at` integer NOT NULL,
	FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
ALTER TABLE `users` ADD `phone` text DEFAULT '' NOT NULL;--> statement-breakpoint
ALTER TABLE `users` ADD `password_hash` text DEFAULT '' NOT NULL;--> statement-breakpoint
ALTER TABLE `users` ADD `onboarding_completed` integer DEFAULT false NOT NULL;--> statement-breakpoint
ALTER TABLE `users` ADD `caregiver_name` text DEFAULT 'Molly' NOT NULL;--> statement-breakpoint
ALTER TABLE `users` ADD `caregiver_config` text DEFAULT '{"hair":0,"backHair":0,"antenna":0,"color":0}' NOT NULL;--> statement-breakpoint
ALTER TABLE `users` ADD `child_name` text DEFAULT 'Daniel' NOT NULL;--> statement-breakpoint
ALTER TABLE `users` ADD `child_config` text DEFAULT '{"hair":0,"backHair":0,"antenna":0,"color":0}' NOT NULL;--> statement-breakpoint
ALTER TABLE `users` ADD `updated_at` integer DEFAULT (unixepoch()) NOT NULL;