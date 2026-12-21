-- VAREK Initial Neon PostgreSQL Schema Migration (0001)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username VARCHAR(32) NOT NULL UNIQUE,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_login_at TIMESTAMPTZ,
  account_status VARCHAR(24) NOT NULL DEFAULT 'active' CHECK (account_status IN ('active', 'suspended', 'deleted'))
);

CREATE TABLE IF NOT EXISTS profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  display_name VARCHAR(48) NOT NULL,
  avatar VARCHAR(128) NOT NULL DEFAULT 'obsidian_hex',
  country VARCHAR(8),
  preferred_language VARCHAR(8) NOT NULL DEFAULT 'tr' CHECK (preferred_language IN ('tr', 'en')),
  selected_theme VARCHAR(32) NOT NULL DEFAULT 'obsidian_dark',
  bio TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS friendships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  receiver_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status VARCHAR(16) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'declined')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (requester_id <> receiver_id)
);

CREATE TABLE IF NOT EXISTS blocked_users (
  blocker_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  blocked_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (blocker_id, blocked_id),
  CHECK (blocker_id <> blocked_id)
);

CREATE TABLE IF NOT EXISTS rooms (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  room_code VARCHAR(6) NOT NULL UNIQUE,
  host_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  guest_id UUID REFERENCES users(id) ON DELETE SET NULL,
  status VARCHAR(24) NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'ready', 'in_match', 'closed', 'expired')),
  settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS matches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  player_one_id UUID NOT NULL REFERENCES users(id),
  player_two_id UUID NOT NULL REFERENCES users(id),
  game_mode VARCHAR(24) NOT NULL CHECK (game_mode IN ('private', 'casual', 'ranked', 'custom')),
  ruleset_version VARCHAR(16) NOT NULL DEFAULT '1.0.0',
  status VARCHAR(24) NOT NULL DEFAULT 'deployment' CHECK (status IN ('deployment', 'active', 'completed', 'abandoned')),
  winner_id UUID REFERENCES users(id),
  victory_type VARCHAR(32),
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  ended_at TIMESTAMPTZ,
  initial_state JSONB NOT NULL,
  final_state JSONB
);

CREATE TABLE IF NOT EXISTS match_moves (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  turn_number INT NOT NULL,
  player_id UUID NOT NULL REFERENCES users(id),
  action_type VARCHAR(32) NOT NULL,
  action_data JSONB NOT NULL,
  state_hash VARCHAR(64) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (match_id, turn_number)
);

CREATE TABLE IF NOT EXISTS match_snapshots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  state_version INT NOT NULL,
  game_state JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (match_id, state_version)
);

CREATE TABLE IF NOT EXISTS player_ratings (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  game_mode VARCHAR(24) NOT NULL DEFAULT 'ranked',
  rating INT NOT NULL DEFAULT 1000,
  highest_rating INT NOT NULL DEFAULT 1000,
  games_played INT NOT NULL DEFAULT 0,
  wins INT NOT NULL DEFAULT 0,
  losses INT NOT NULL DEFAULT 0,
  draws INT NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, game_mode)
);

CREATE TABLE IF NOT EXISTS player_statistics (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  total_matches INT NOT NULL DEFAULT 0,
  total_wins INT NOT NULL DEFAULT 0,
  total_losses INT NOT NULL DEFAULT 0,
  total_draws INT NOT NULL DEFAULT 0,
  pieces_captured INT NOT NULL DEFAULT 0,
  pieces_lost INT NOT NULL DEFAULT 0,
  transformations INT NOT NULL DEFAULT 0,
  seal_victories INT NOT NULL DEFAULT 0,
  convergence_victories INT NOT NULL DEFAULT 0,
  elimination_victories INT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS refresh_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash VARCHAR(128) NOT NULL UNIQUE,
  expires_at TIMESTAMPTZ NOT NULL,
  revoked_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS player_settings (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  audio_settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  graphics_settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  accessibility_settings JSONB NOT NULL DEFAULT '{}'::jsonb,
  gameplay_settings JSONB NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE IF NOT EXISTS match_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  match_id UUID NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES users(id),
  message VARCHAR(500) NOT NULL CHECK (char_length(message) <= 500),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_rooms_status_expires ON rooms(status, expires_at);
CREATE INDEX IF NOT EXISTS idx_matches_p1 ON matches(player_one_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_matches_p2 ON matches(player_two_id, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_ratings_leaderboard ON player_ratings(game_mode, rating DESC);
