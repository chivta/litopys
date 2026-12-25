ALTER TABLE `books` ADD `deleted_at` integer;--> statement-breakpoint
ALTER TABLE `collections` ADD `deleted_at` integer;--> statement-breakpoint
ALTER TABLE `notes` ADD `deleted_at` integer;--> statement-breakpoint
ALTER TABLE `reads` ADD `deleted_at` integer;