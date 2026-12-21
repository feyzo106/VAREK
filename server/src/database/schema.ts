import {
  pgTable,
  uuid,
  varchar,
  text,
  timestamp,
  integer,
  jsonb,
  primaryKey,
  uniqueIndex,
  index,
} from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: uuid("id").defaultRandom().primaryKey(),
  username: varchar("username", { length: 32 }).notNull().unique(),
  email: varchar("email", { length: 255 }).notNull().unique(),
  passwordHash: text("password_hash").notNull(),
  createdAt: timestamp("created_at", { withTimezone: true }).defaultNow().notNull(),
  updatedAt: timestamp("updated_at", { withTimezone: true }).defaultNow().notNull(),
  lastLoginAt: timestamp("last_login_at", { withTimezone: true }),
  accountStatus: varchar("account_status", { length: 24 }).default("active").notNull(),
});

export const profiles = pgTable("profiles", {
  userId: uuid("user_id").primaryKey().references(() => users.id, { onDelete: "cascade" }),
  displayName: varchar("display_name", { length: 48 }).notNull(),
  avatar: varchar("avatar", { length: 128 }).default("obsidian_hex").notNull(),
  country: varchar("country", { length: 8 }),
  preferredLanguage: varchar("preferred_language", { length: 8 }).default("tr").notNull(),
  selectedTheme: varchar("selected_theme", { length: 32 }).default("obsidian_dark").notNull(),
  bio: text("bio").default("").notNull(),
});

export const friendships = pgTable("friendships", {
  id: uuid("id").defaultRandom().primaryKey(),
  requesterId: uuid("requester_id").notNull().references(() => users.id, { onDelete: "cascade" }),
  receiverId: uuid("receiver_id").notNull().references(() => users.id, { onDelete: "cascade" }),
  status: varchar("status", { length: 16 }).default("pending").notNull(),
  createdAt: timestamp("created_at", { withTimezone: true }).defaultNow().notNull(),
  updatedAt: timestamp("updated_at", { withTimezone: true }).defaultNow().notNull(),
});

export const blockedUsers = pgTable(
  "blocked_users",
  {
    blockerId: uuid("blocker_id").notNull().references(() => users.id, { onDelete: "cascade" }),
    blockedId: uuid("blocked_id").notNull().references(() => users.id, { onDelete: "cascade" }),
    createdAt: timestamp("created_at", { withTimezone: true }).defaultNow().notNull(),
  },
  (t) => [primaryKey({ columns: [t.blockerId, t.blockedId] })]
);

export const rooms = pgTable(
  "rooms",
  {
    id: uuid("id").defaultRandom().primaryKey(),
    roomCode: varchar("room_code", { length: 6 }).notNull().unique(),
    hostId: uuid("host_id").notNull().references(() => users.id, { onDelete: "cascade" }),
    guestId: uuid("guest_id").references(() => users.id, { onDelete: "set null" }),
    status: varchar("status", { length: 24 }).default("waiting").notNull(),
    settings: jsonb("settings").default({}).notNull(),
    createdAt: timestamp("created_at", { withTimezone: true }).defaultNow().notNull(),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
  },
  (t) => [index("idx_rooms_status_expires").on(t.status, t.expiresAt)]
);

export const matches = pgTable(
  "matches",
  {
    id: uuid("id").defaultRandom().primaryKey(),
    playerOneId: uuid("player_one_id").notNull().references(() => users.id),
    playerTwoId: uuid("player_two_id").notNull().references(() => users.id),
    gameMode: varchar("game_mode", { length: 24 }).notNull(),
    rulesetVersion: varchar("ruleset_version", { length: 16 }).default("1.0.0").notNull(),
    status: varchar("status", { length: 24 }).default("deployment").notNull(),
    winnerId: uuid("winner_id").references(() => users.id),
    victoryType: varchar("victory_type", { length: 32 }),
    startedAt: timestamp("started_at", { withTimezone: true }).defaultNow().notNull(),
    endedAt: timestamp("ended_at", { withTimezone: true }),
    initialState: jsonb("initial_state").notNull(),
    finalState: jsonb("final_state"),
  },
  (t) => [
    index("idx_matches_p1").on(t.playerOneId, t.startedAt),
    index("idx_matches_p2").on(t.playerTwoId, t.startedAt),
  ]
);

export const matchMoves = pgTable(
  "match_moves",
  {
    id: uuid("id").defaultRandom().primaryKey(),
    matchId: uuid("match_id").notNull().references(() => matches.id, { onDelete: "cascade" }),
    turnNumber: integer("turn_number").notNull(),
    playerId: uuid("player_id").notNull().references(() => users.id),
    actionType: varchar("action_type", { length: 32 }).notNull(),
    actionData: jsonb("action_data").notNull(),
    stateHash: varchar("state_hash", { length: 64 }).notNull(),
    createdAt: timestamp("created_at", { withTimezone: true }).defaultNow().notNull(),
  },
  (t) => [uniqueIndex("uq_match_moves_turn").on(t.matchId, t.turnNumber)]
);

export const matchSnapshots = pgTable(
  "match_snapshots",
  {
    id: uuid("id").defaultRandom().primaryKey(),
    matchId: uuid("match_id").notNull().references(() => matches.id, { onDelete: "cascade" }),
    stateVersion: integer("state_version").notNull(),
    gameState: jsonb("game_state").notNull(),
    createdAt: timestamp("created_at", { withTimezone: true }).defaultNow().notNull(),
  },
  (t) => [uniqueIndex("uq_match_snapshots_ver").on(t.matchId, t.stateVersion)]
);

export const playerRatings = pgTable(
  "player_ratings",
  {
    userId: uuid("user_id").notNull().references(() => users.id, { onDelete: "cascade" }),
    gameMode: varchar("game_mode", { length: 24 }).default("ranked").notNull(),
    rating: integer("rating").default(1000).notNull(),
    highestRating: integer("highest_rating").default(1000).notNull(),
    gamesPlayed: integer("games_played").default(0).notNull(),
    wins: integer("wins").default(0).notNull(),
    losses: integer("losses").default(0).notNull(),
    draws: integer("draws").default(0).notNull(),
  },
  (t) => [primaryKey({ columns: [t.userId, t.gameMode] })]
);

export const playerStatistics = pgTable("player_statistics", {
  userId: uuid("user_id").primaryKey().references(() => users.id, { onDelete: "cascade" }),
  totalMatches: integer("total_matches").default(0).notNull(),
  totalWins: integer("total_wins").default(0).notNull(),
  totalLosses: integer("total_losses").default(0).notNull(),
  totalDraws: integer("total_draws").default(0).notNull(),
  piecesCaptured: integer("pieces_captured").default(0).notNull(),
  piecesLost: integer("pieces_lost").default(0).notNull(),
  transformations: integer("transformations").default(0).notNull(),
  sealVictories: integer("seal_victories").default(0).notNull(),
  convergenceVictories: integer("convergence_victories").default(0).notNull(),
  eliminationVictories: integer("elimination_victories").default(0).notNull(),
});

export const refreshSessions = pgTable("refresh_sessions", {
  id: uuid("id").defaultRandom().primaryKey(),
  userId: uuid("user_id").notNull().references(() => users.id, { onDelete: "cascade" }),
  tokenHash: varchar("token_hash", { length: 128 }).notNull().unique(),
  expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
  revokedAt: timestamp("revoked_at", { withTimezone: true }),
});

export const playerSettings = pgTable("player_settings", {
  userId: uuid("user_id").primaryKey().references(() => users.id, { onDelete: "cascade" }),
  audioSettings: jsonb("audio_settings").default({}).notNull(),
  graphicsSettings: jsonb("graphics_settings").default({}).notNull(),
  accessibilitySettings: jsonb("accessibility_settings").default({}).notNull(),
  gameplaySettings: jsonb("gameplay_settings").default({}).notNull(),
});

export const matchMessages = pgTable("match_messages", {
  id: uuid("id").defaultRandom().primaryKey(),
  matchId: uuid("match_id").notNull().references(() => matches.id, { onDelete: "cascade" }),
  senderId: uuid("sender_id").notNull().references(() => users.id),
  message: varchar("message", { length: 500 }).notNull(),
  createdAt: timestamp("created_at", { withTimezone: true }).defaultNow().notNull(),
});
