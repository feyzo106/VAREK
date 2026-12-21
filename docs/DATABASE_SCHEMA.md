# VAREK — Veritabanı Şeması (Database Schema)

- **Motor:** Neon PostgreSQL (SSL zorunlu: `sslmode=require`)
- **Migration & ORM:** Drizzle ORM (`server/migrations/`)
- **Primary Key Politikası:** Tüm ana tablolarda `UUID` (`gen_random_uuid()`).

## Tablolar

1. `users` — `id (PK)`, `username (UNIQUE)`, `email (UNIQUE)`, `password_hash` (Argon2id), `created_at`, `updated_at`, `last_login_at`, `account_status (CHECK: active|suspended|deleted)`.
2. `profiles` — `user_id (PK, FK -> users.id ON DELETE CASCADE)`, `display_name`, `avatar`, `country`, `preferred_language (CHECK: tr|en)`, `selected_theme`, `bio`.
3. `friendships` — `id (PK)`, `requester_id (FK)`, `receiver_id (FK)`, `status (CHECK: pending|accepted|declined)`, `created_at`, `updated_at`, `CHECK (requester_id <> receiver_id)`, `UNIQUE (LEAST(requester_id, receiver_id), GREATEST(requester_id, receiver_id))`.
4. `blocked_users` — `blocker_id (FK)`, `blocked_id (FK)`, `created_at`, `PRIMARY KEY (blocker_id, blocked_id)`, `CHECK (blocker_id <> blocked_id)`.
5. `rooms` — `id (PK)`, `room_code (UNIQUE, 6 char)`, `host_id (FK)`, `guest_id (FK nullable)`, `status (CHECK: waiting|ready|in_match|closed|expired)`, `settings (JSONB)`, `created_at`, `expires_at`.
6. `matches` — `id (PK)`, `player_one_id (FK)`, `player_two_id (FK)`, `game_mode (CHECK: private|casual|ranked|custom)`, `ruleset_version`, `status (CHECK: deployment|active|completed|abandoned)`, `winner_id (FK nullable)`, `victory_type`, `started_at`, `ended_at`, `initial_state (JSONB)`, `final_state (JSONB)`.
7. `match_moves` — `id (PK)`, `match_id (FK)`, `turn_number`, `player_id (FK)`, `action_type`, `action_data (JSONB)`, `state_hash`, `created_at`, `UNIQUE (match_id, turn_number)`.
8. `match_snapshots` — `id (PK)`, `match_id (FK)`, `state_version`, `game_state (JSONB)`, `created_at`, `UNIQUE (match_id, state_version)`.
9. `player_ratings` — `user_id (FK)`, `game_mode`, `rating (DEFAULT 1000)`, `highest_rating (DEFAULT 1000)`, `games_played`, `wins`, `losses`, `draws`, `PRIMARY KEY (user_id, game_mode)`.
10. `player_statistics` — `user_id (PK, FK)`, `total_matches`, `total_wins`, `total_losses`, `total_draws`, `pieces_captured`, `pieces_lost`, `transformations`, `seal_victories`, `convergence_victories`, `elimination_victories`.
11. `refresh_sessions` — `id (PK)`, `user_id (FK)`, `token_hash (UNIQUE)`, `expires_at`, `revoked_at`.
12. `player_settings` — `user_id (PK, FK)`, `audio_settings (JSONB)`, `graphics_settings (JSONB)`, `accessibility_settings (JSONB)`, `gameplay_settings (JSONB)`.
13. `match_messages` — `id (PK)`, `match_id (FK)`, `sender_id (FK)`, `message (CHECK length <= 500)`, `created_at`.

## İndeks ve Performans Politikası

- `matches(player_one_id, started_at DESC)` ve `matches(player_two_id, started_at DESC)` ile hızlı maç geçmişi.
- `player_ratings(game_mode, rating DESC)` ile liderlik tablosu sorguları.
- `rooms(status, expires_at)` ile süresi dolan oda temizliği.
- Mouse hareketi, hover veya animasyon verileri asla veritabanına yazılmaz.

> **Uygulama Durumu:** Drizzle şema ve SQL migration dosyaları **Aşama 4 — Backend** kapsamında oluşturulacaktır.
