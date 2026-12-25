CREATE TABLE `book_tags` (
	`book_id` integer NOT NULL,
	`name` text NOT NULL,
	PRIMARY KEY(`book_id`, `name`),
	FOREIGN KEY (`book_id`) REFERENCES `books`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE TABLE `books` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`source_key` text,
	`title` text NOT NULL,
	`authors` text DEFAULT '[]' NOT NULL,
	`translators` text DEFAULT '[]' NOT NULL,
	`publisher` text DEFAULT '' NOT NULL,
	`isbn` text DEFAULT '' NOT NULL,
	`publication_date` text DEFAULT '' NOT NULL,
	`language` text DEFAULT '' NOT NULL,
	`description` text DEFAULT '' NOT NULL,
	`link` text DEFAULT '' NOT NULL,
	`cover_type` text,
	`book_type` text DEFAULT 'paperBook' NOT NULL,
	`page_type` text DEFAULT 'PAGE' NOT NULL,
	`total_page` real DEFAULT 0 NOT NULL,
	`real_total_page` real DEFAULT 0 NOT NULL,
	`wishlist` integer DEFAULT false NOT NULL,
	`owned` integer DEFAULT true NOT NULL,
	`series_id` integer,
	`series_number` real DEFAULT 0 NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	FOREIGN KEY (`series_id`) REFERENCES `series`(`id`) ON UPDATE no action ON DELETE no action
);
--> statement-breakpoint
CREATE UNIQUE INDEX `books_source_key_unique` ON `books` (`source_key`);--> statement-breakpoint
CREATE TABLE `collection_books` (
	`collection_id` integer NOT NULL,
	`book_id` integer NOT NULL,
	PRIMARY KEY(`collection_id`, `book_id`),
	FOREIGN KEY (`collection_id`) REFERENCES `collections`(`id`) ON UPDATE no action ON DELETE cascade,
	FOREIGN KEY (`book_id`) REFERENCES `books`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE TABLE `collections` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`source_key` text,
	`name` text NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX `collections_source_key_unique` ON `collections` (`source_key`);--> statement-breakpoint
CREATE TABLE `daily_goal` (
	`id` integer PRIMARY KEY NOT NULL,
	`condition` text NOT NULL,
	`target` real NOT NULL
);
--> statement-breakpoint
CREATE TABLE `notes` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`source_key` text,
	`book_id` integer NOT NULL,
	`type` text NOT NULL,
	`content` text NOT NULL,
	`page` real,
	`liked` integer DEFAULT false NOT NULL,
	`created_at` integer NOT NULL,
	`updated_at` integer NOT NULL,
	FOREIGN KEY (`book_id`) REFERENCES `books`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE UNIQUE INDEX `notes_source_key_unique` ON `notes` (`source_key`);--> statement-breakpoint
CREATE TABLE `page_logs` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`read_id` integer NOT NULL,
	`page` real NOT NULL,
	`created_at` integer NOT NULL,
	FOREIGN KEY (`read_id`) REFERENCES `reads`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE INDEX `page_logs_read_id` ON `page_logs` (`read_id`);--> statement-breakpoint
CREATE TABLE `pauses` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`read_id` integer NOT NULL,
	`start` integer NOT NULL,
	`end` integer,
	FOREIGN KEY (`read_id`) REFERENCES `reads`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE INDEX `pauses_read_id` ON `pauses` (`read_id`);--> statement-breakpoint
CREATE TABLE `reads` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`book_id` integer NOT NULL,
	`nth` integer NOT NULL,
	`status` text NOT NULL,
	`start` integer NOT NULL,
	`end` integer,
	`star` real,
	`comment` text DEFAULT '' NOT NULL,
	`page` real DEFAULT 0 NOT NULL,
	FOREIGN KEY (`book_id`) REFERENCES `books`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE INDEX `reads_book_id` ON `reads` (`book_id`);--> statement-breakpoint
CREATE TABLE `series` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`name` text NOT NULL
);
--> statement-breakpoint
CREATE UNIQUE INDEX `series_name_unique` ON `series` (`name`);--> statement-breakpoint
CREATE TABLE `sessions` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`read_id` integer NOT NULL,
	`started_at` integer NOT NULL,
	`elapsed_sec` integer NOT NULL,
	FOREIGN KEY (`read_id`) REFERENCES `reads`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE INDEX `sessions_read_id` ON `sessions` (`read_id`);--> statement-breakpoint
CREATE TABLE `yearly_goals` (
	`year` integer PRIMARY KEY NOT NULL,
	`target` integer NOT NULL
);
