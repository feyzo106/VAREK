import "dotenv/config";
import crypto from "node:crypto";
import Fastify, { type FastifyInstance } from "fastify";
import cors from "@fastify/cors";
import rateLimit from "@fastify/rate-limit";
import websocket from "@fastify/websocket";
import type { WebSocket } from "ws";
import { z } from "zod";
import { initDatabase, getDatabaseHandle } from "./database/db.js";
import {
  generateRoomCode,
  hashPassword,
  verifyPassword,
  signToken,
  verifyToken,
  type TokenPayload,
} from "./auth/security.js";
import {
  createStandardGame,
  applyAction,
  applyDeploymentPreset,
  type ServerGameState,
  type PlayerColor,
  type GameAction,
} from "./game/ruleEngine.js";

const SERVER_VERSION = "0.5.0";

const TIME_CONTROL_CONFIG: Record<string, { initialMs: number; incrementMs: number }> = {
  bullet: { initialMs: 60_000, incrementMs: 1_000 },
  blitz: { initialMs: 180_000, incrementMs: 2_000 },
  rapid: { initialMs: 600_000, incrementMs: 5_000 },
  classical: { initialMs: 1_200_000, incrementMs: 10_000 },
  unlimited: { initialMs: 0, incrementMs: 0 },
};

interface ConnectedClient {
  socket: WebSocket;
  userId: string;
  username: string;
  isGuest: boolean;
  roomCode: string | null;
  matchId: string | null;
  lastChatAt: number;
}

interface RoomPlayer {
  userId: string;
  username: string;
  color: PlayerColor;
  ready: boolean;
  connected: boolean;
}

interface ActiveRoom {
  roomCode: string;
  roomName: string;
  hostId: string;
  password: string;
  timeControl: string;
  deploymentMode: "manual" | "balanced" | "defensive" | "aggressive" | "network" | "mobility";
  allowSpectators: boolean;
  status: "waiting" | "ready" | "in_match" | "closed";
  players: RoomPlayer[];
  matchId: string | null;
  createdAt: number;
}

interface ActiveMatch {
  matchId: string;
  roomCode: string;
  gameMode: "private" | "casual" | "ranked" | "custom";
  timeControl: string;
  players: Record<PlayerColor, { userId: string; username: string }>;
  loadedClients: Set<string>;
  clocksMs: Record<PlayerColor, number>;
  incrementMs: number;
  lastClockTickMs: number;
  clockRunning: boolean;
  state: ServerGameState;
  processedRequests: Set<string>;
  disconnectTimers: Map<string, NodeJS.Timeout>;
  drawOfferedBy: PlayerColor | null;
  rematchVotes: Set<string>;
}

const GuestAuthSchema = z.object({
  username: z.string().trim().min(2).max(24).regex(/^[a-zA-Z0-9_\- ]+$/),
});

const RegisterSchema = z.object({
  username: z.string().trim().min(3).max(24).regex(/^[a-zA-Z0-9_]+$/),
  email: z.string().email().max(255),
  password: z.string().min(8).max(128),
});

const LoginSchema = z.object({
  username: z.string().trim().min(1),
  password: z.string().min(1),
});

const MoveActionSchema = z.object({
  type: z.enum([
    "DEPLOY_INITIAL",
    "MOVE",
    "DEPLOY_RESERVE",
    "RESCUE_CAPTIVE",
    "DESTROY_CAPTIVE",
    "TRANSFORM",
    "PASS",
    "RESIGN",
  ]),
  pieceId: z.string().optional(),
  targetType: z.enum(["bastion", "raider", "breaker", "nexus"]).optional(),
  target: z.object({ q: z.number().int(), r: z.number().int() }).optional(),
});

export async function buildServer(): Promise<FastifyInstance> {
  const app = Fastify({
    logger: process.env.NODE_ENV !== "test",
    trustProxy: true,
  });

  await app.register(cors, { origin: true, credentials: true });
  await app.register(rateLimit, {
    max: Number(process.env.RATE_LIMIT_MAX_REQUESTS || 120),
    timeWindow: Number(process.env.RATE_LIMIT_WINDOW_MS || 60_000),
  });
  await app.register(websocket);

  await initDatabase();

  const clientsByUser = new Map<string, ConnectedClient>();
  const rooms = new Map<string, ActiveRoom>();
  const matches = new Map<string, ActiveMatch>();
  const RECONNECT_GRACE_SEC = Number(process.env.WS_RECONNECT_GRACE_SECONDS || 120);

  const sendJson = (socket: WebSocket | undefined, payload: Record<string, unknown>) => {
    if (socket && socket.readyState === 1) {
      socket.send(JSON.stringify(payload));
    }
  };

  const broadcastRoom = (room: ActiveRoom, event: Record<string, unknown>) => {
    for (const p of room.players) {
      sendJson(clientsByUser.get(p.userId)?.socket, event);
    }
  };

  const serializeRoom = (room: ActiveRoom) => ({
    roomCode: room.roomCode,
    roomName: room.roomName,
    hostId: room.hostId,
    hasPassword: room.password.length > 0,
    timeControl: room.timeControl,
    deploymentMode: room.deploymentMode,
    allowSpectators: room.allowSpectators,
    status: room.status,
    matchId: room.matchId,
    players: room.players,
  });

  // --- Keepalive & Stale Room Sweeper (prevents Render/Railway proxy WS drops) ---
  const keepaliveTimer = setInterval(() => {
    for (const c of clientsByUser.values()) {
      if (c.socket.readyState === 1) {
        try {
          c.socket.ping();
        } catch {
          // ignore closed socket race
        }
      }
    }
    const cutoff = Date.now() - 2 * 60 * 60 * 1000;
    for (const [code, room] of rooms.entries()) {
      if (room.status !== "in_match" && room.createdAt < cutoff) {
        rooms.delete(code);
      }
    }
  }, 25_000);
  keepaliveTimer.unref();

  app.addHook("onClose", async () => {
    clearInterval(keepaliveTimer);
    for (const m of matches.values()) {
      for (const t of m.disconnectTimers.values()) clearTimeout(t);
      m.disconnectTimers.clear();
    }
  });

  // --- Root, Health & Readiness ---
  app.get("/", async () => ({
    service: "varek-authoritative-server",
    serverVersion: SERVER_VERSION,
    rulesetVersion: "1.0.0",
    endpoints: { health: "/health", ready: "/ready", websocket: "/ws" },
  }));

  app.get("/health", async () => ({
    status: "ok",
    service: "varek-authoritative-server",
    serverVersion: SERVER_VERSION,
    rulesetVersion: "1.0.0",
    timestamp: new Date().toISOString(),
  }));

  app.get("/ready", async () => {
    const db = getDatabaseHandle();
    return {
      status: "ready",
      serverVersion: SERVER_VERSION,
      rulesetVersion: "1.0.0",
      websocket: "ready",
      database: db.connected ? "connected" : db.configured ? "error" : "not_configured",
      databaseMigrated: db.migrated,
      databaseNote: db.lastError,
      activeRooms: rooms.size,
      activeMatches: matches.size,
    };
  });

  // --- Auth Endpoints ---
  app.post("/api/v1/auth/guest", async (req, reply) => {
    const parsed = GuestAuthSchema.safeParse(req.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: "INVALID_USERNAME" });
    }
    const userId = crypto.randomUUID();
    const accessToken = signToken({ sub: userId, username: parsed.data.username, isGuest: true }, 3600);
    const refreshToken = signToken({ sub: userId, username: parsed.data.username, isGuest: true }, 86400 * 7, true);
    return {
      user: { id: userId, username: parsed.data.username, isGuest: true, elo: 1000 },
      accessToken,
      refreshToken,
    };
  });

  app.post("/api/v1/auth/register", async (req, reply) => {
    const db = getDatabaseHandle();
    if (!db.connected || !db.pool) {
      return reply.code(503).send({
        error: "DATABASE_NOT_CONFIGURED",
        message: "Neon PostgreSQL DATABASE_URL is required for permanent accounts. Use /api/v1/auth/guest for session play.",
      });
    }
    const parsed = RegisterSchema.safeParse(req.body);
    if (!parsed.success) return reply.code(400).send({ error: "VALIDATION_FAILED" });
    const passwordHash = hashPassword(parsed.data.password);
    try {
      const inserted = await db.pool.query(
        "INSERT INTO users (username, email, password_hash) VALUES ($1, $2, $3) RETURNING id, username",
        [parsed.data.username, parsed.data.email.toLowerCase(), passwordHash]
      );
      const user = inserted.rows[0];
      await db.pool.query("INSERT INTO profiles (user_id, display_name) VALUES ($1, $2)", [user.id, user.username]);
      await db.pool.query("INSERT INTO player_ratings (user_id, game_mode, rating) VALUES ($1, 'ranked', 1000)", [user.id]);
      await db.pool.query("INSERT INTO player_statistics (user_id) VALUES ($1)", [user.id]);
      const accessToken = signToken({ sub: user.id, username: user.username, isGuest: false }, 900);
      const refreshToken = signToken({ sub: user.id, username: user.username, isGuest: false }, 86400 * 30, true);
      return reply.code(201).send({ user, accessToken, refreshToken });
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "";
      if (msg.includes("unique")) return reply.code(409).send({ error: "USERNAME_OR_EMAIL_TAKEN" });
      return reply.code(500).send({ error: "REGISTRATION_FAILED" });
    }
  });

  app.post("/api/v1/auth/login", async (req, reply) => {
    const db = getDatabaseHandle();
    if (!db.connected || !db.pool) {
      return reply.code(503).send({ error: "DATABASE_NOT_CONFIGURED" });
    }
    const parsed = LoginSchema.safeParse(req.body);
    if (!parsed.success) return reply.code(400).send({ error: "VALIDATION_FAILED" });
    const q = await db.pool.query("SELECT id, username, password_hash FROM users WHERE username = $1", [
      parsed.data.username,
    ]);
    if (q.rows.length === 0 || !verifyPassword(parsed.data.password, q.rows[0].password_hash)) {
      return reply.code(401).send({ error: "INVALID_CREDENTIALS" });
    }
    const user = q.rows[0];
    const accessToken = signToken({ sub: user.id, username: user.username, isGuest: false }, 900);
    const refreshToken = signToken({ sub: user.id, username: user.username, isGuest: false }, 86400 * 30, true);
    return { user: { id: user.id, username: user.username }, accessToken, refreshToken };
  });

  app.get("/api/v1/leaderboard", async (_req, reply) => {
    const db = getDatabaseHandle();
    if (!db.connected || !db.pool) {
      return reply.code(200).send({ databaseConnected: false, entries: [] });
    }
    const res = await db.pool.query(
      `SELECT u.username, r.rating, r.wins, r.losses, r.draws
       FROM player_ratings r JOIN users u ON u.id = r.user_id
       WHERE r.game_mode = 'ranked' ORDER BY r.rating DESC LIMIT 50`
    );
    return { databaseConnected: true, entries: res.rows };
  });

  // --- Authoritative WebSocket Gateway ---
  app.get("/ws", { websocket: true }, (socket) => {
    let client: ConnectedClient | null = null;

    socket.on("message", (raw: Buffer) => {
      let msg: Record<string, unknown>;
      try {
        msg = JSON.parse(raw.toString("utf8")) as Record<string, unknown>;
      } catch {
        sendJson(socket, { type: "ERROR", code: "INVALID_JSON" });
        return;
      }

      const type = String(msg.type || "");
      if (type === "PING") {
        sendJson(socket, { type: "PONG", clientTime: msg.clientTime ?? Date.now(), serverTime: Date.now() });
        return;
      }

      if (type === "AUTHENTICATE") {
        const token = String(msg.token || "");
        let payload: TokenPayload | null = token ? verifyToken(token) : null;
        if (!payload && typeof msg.guestName === "string" && msg.guestName.trim().length >= 2) {
          const gName = msg.guestName.trim().slice(0, 24);
          const gid = typeof msg.userId === "string" && msg.userId.length > 4 ? msg.userId : crypto.randomUUID();
          payload = { sub: gid, username: gName, isGuest: true, exp: Math.floor(Date.now() / 1000) + 3600 };
        }
        if (!payload) {
          sendJson(socket, { type: "ERROR", code: "UNAUTHORIZED" });
          return;
        }
        const existing = clientsByUser.get(payload.sub);
        client = {
          socket,
          userId: payload.sub,
          username: payload.username,
          isGuest: payload.isGuest,
          roomCode: existing?.roomCode ?? null,
          matchId: existing?.matchId ?? null,
          lastChatAt: 0,
        };
        clientsByUser.set(client.userId, client);
        sendJson(socket, {
          type: "AUTHENTICATED",
          userId: client.userId,
          username: client.username,
          isGuest: client.isGuest,
        });

        // Reconnect into active match if within 120s grace window!
        if (client.matchId && matches.has(client.matchId)) {
          const m = matches.get(client.matchId)!;
          const timer = m.disconnectTimers.get(client.userId);
          if (timer) {
            clearTimeout(timer);
            m.disconnectTimers.delete(client.userId);
          }
          const myColor: PlayerColor = m.players.crimson.userId === client.userId ? "crimson" : "jade";
          const oppColor: PlayerColor = myColor === "crimson" ? "jade" : "crimson";
          sendJson(socket, {
            type: "STATE_SYNC",
            matchId: m.matchId,
            roomCode: m.roomCode,
            yourColor: myColor,
            opponentName: m.players[oppColor].username,
            clocksMs: m.clocksMs,
            state: m.state,
          });
          sendJson(clientsByUser.get(m.players[oppColor].userId)?.socket, {
            type: "PLAYER_RECONNECTED",
            userId: client.userId,
            username: client.username,
          });
        }
        return;
      }

      if (!client) {
        sendJson(socket, { type: "ERROR", code: "NOT_AUTHENTICATED" });
        return;
      }

      switch (type) {
        case "CREATE_ROOM": {
          let code = generateRoomCode();
          while (rooms.has(code)) code = generateRoomCode();
          const chosenColor: PlayerColor = msg.hostColor === "jade" ? "jade" : "crimson";
          const allowedModes = new Set(["manual", "balanced", "defensive", "aggressive", "network", "mobility"]);
          const rawDep = String(msg.deploymentMode || "manual");
          const depMode = allowedModes.has(rawDep)
            ? (rawDep as ActiveRoom["deploymentMode"])
            : "manual";
          const roomName =
            typeof msg.roomName === "string" && msg.roomName.trim().length > 0
              ? msg.roomName.trim().slice(0, 32)
              : `${client.username} Odası`;
          const room: ActiveRoom = {
            roomCode: code,
            roomName,
            hostId: client.userId,
            password: typeof msg.password === "string" ? msg.password.trim() : "",
            timeControl: typeof msg.timeControl === "string" ? msg.timeControl : "rapid",
            deploymentMode: depMode,
            allowSpectators: Boolean(msg.allowSpectators),
            status: "waiting",
            players: [
              {
                userId: client.userId,
                username: client.username,
                color: chosenColor,
                ready: false,
                connected: true,
              },
            ],
            matchId: null,
            createdAt: Date.now(),
          };
          rooms.set(code, room);
          client.roomCode = code;
          sendJson(socket, { type: "ROOM_CREATED", room: serializeRoom(room) });
          break;
        }

        case "JOIN_ROOM": {
          const code = String(msg.roomCode || "").trim().toUpperCase();
          const room = rooms.get(code);
          if (!room) {
            sendJson(socket, { type: "ERROR", code: "ROOM_NOT_FOUND" });
            return;
          }
          if (room.status === "closed") {
            sendJson(socket, { type: "ERROR", code: "ROOM_CLOSED" });
            return;
          }
          if (room.status === "in_match") {
            sendJson(socket, { type: "ERROR", code: "MATCH_ALREADY_STARTED" });
            return;
          }
          if (room.password && room.password !== String(msg.password || "").trim()) {
            sendJson(socket, { type: "ERROR", code: "INVALID_ROOM_PASSWORD" });
            return;
          }
          const already = room.players.find((p) => p.userId === client!.userId);
          if (!already) {
            if (room.players.length >= 2) {
              sendJson(socket, { type: "ERROR", code: "ROOM_FULL" });
              return;
            }
            const usedColor = room.players[0]?.color ?? "crimson";
            room.players.push({
              userId: client.userId,
              username: client.username,
              color: usedColor === "crimson" ? "jade" : "crimson",
              ready: false,
              connected: true,
            });
          } else {
            already.connected = true;
          }
          client.roomCode = code;
          broadcastRoom(room, { type: "PLAYER_JOINED", room: serializeRoom(room) });
          break;
        }

        case "PLAYER_LEFT": {
          if (!client.roomCode) return;
          const room = rooms.get(client.roomCode);
          client.roomCode = null;
          if (!room) return;
          room.players = room.players.filter((p) => p.userId !== client!.userId);
          if (room.players.length === 0) {
            rooms.delete(room.roomCode);
          } else {
            if (room.hostId === client.userId) room.hostId = room.players[0].userId;
            broadcastRoom(room, { type: "ROOM_UPDATED", room: serializeRoom(room) });
          }
          break;
        }

        case "PLAYER_READY": {
          const code = String(msg.roomCode || client.roomCode || "").toUpperCase();
          const room = rooms.get(code);
          if (!room) return;
          const rp = room.players.find((p) => p.userId === client!.userId);
          if (!rp) return;
          rp.ready = Boolean(msg.ready);
          room.status = room.players.length === 2 && room.players.every((p) => p.ready) ? "ready" : "waiting";
          broadcastRoom(room, { type: "ROOM_UPDATED", room: serializeRoom(room) });
          break;
        }

        case "START_MATCH": {
          const code = String(msg.roomCode || client.roomCode || "").toUpperCase();
          const room = rooms.get(code);
          if (!room) {
            sendJson(socket, { type: "ERROR", code: "ROOM_NOT_FOUND" });
            return;
          }
          if (room.hostId !== client.userId) {
            sendJson(socket, { type: "ERROR", code: "HOST_ONLY" });
            return;
          }
          if (room.players.length !== 2 || !room.players.every((p) => p.ready)) {
            sendJson(socket, { type: "ERROR", code: "PLAYERS_NOT_READY" });
            return;
          }
          const crimsonP = room.players.find((p) => p.color === "crimson") ?? room.players[0];
          const jadeP = room.players.find((p) => p.userId !== crimsonP.userId)!;
          const firstDeployer: PlayerColor = crypto.randomInt(0, 2) === 0 ? "crimson" : "jade";
          const matchId = crypto.randomUUID();
          const state = createStandardGame(firstDeployer);
          if (room.deploymentMode !== "manual") {
            applyDeploymentPreset(state, room.deploymentMode);
          }
          const tc = TIME_CONTROL_CONFIG[room.timeControl] ?? TIME_CONTROL_CONFIG.rapid;
          const match: ActiveMatch = {
            matchId,
            roomCode: room.roomCode,
            gameMode: "private",
            timeControl: room.timeControl,
            players: {
              crimson: { userId: crimsonP.userId, username: crimsonP.username },
              jade: { userId: jadeP.userId, username: jadeP.username },
            },
            loadedClients: new Set(),
            clocksMs: { crimson: tc.initialMs, jade: tc.initialMs },
            incrementMs: tc.incrementMs,
            lastClockTickMs: Date.now(),
            clockRunning: false,
            state,
            processedRequests: new Set(),
            disconnectTimers: new Map(),
            drawOfferedBy: null,
            rematchVotes: new Set(),
          };
          matches.set(matchId, match);
          room.status = "in_match";
          room.matchId = matchId;

          for (const color of ["crimson", "jade"] as PlayerColor[]) {
            const c = clientsByUser.get(match.players[color].userId);
            if (c) {
              c.matchId = matchId;
              const oppColor: PlayerColor = color === "crimson" ? "jade" : "crimson";
              sendJson(c.socket, {
                type: "MATCH_STARTED",
                matchId,
                roomCode: room.roomCode,
                yourColor: color,
                opponentName: match.players[oppColor].username,
                timeControl: room.timeControl,
                clocksMs: match.clocksMs,
                rulesetVersion: state.rulesetVersion,
                state,
              });
            }
          }
          break;
        }

        case "MATCH_LOADED": {
          const match = matches.get(String(msg.matchId || client.matchId || ""));
          if (!match) return;
          match.loadedClients.add(client.userId);
          if (match.loadedClients.size >= 2 && !match.clockRunning && match.clocksMs.crimson > 0) {
            match.clockRunning = true;
            match.lastClockTickMs = Date.now();
          }
          break;
        }

        case "VERIFY_HASH": {
          const match = matches.get(String(msg.matchId || client.matchId || ""));
          if (!match) return;
          const clientHash = String(msg.stateHash || "");
          if (clientHash !== match.state.stateHash) {
            sendJson(socket, {
              type: "STATE_SYNC",
              matchId: match.matchId,
              roomCode: match.roomCode,
              clocksMs: match.clocksMs,
              state: match.state,
            });
          } else {
            sendJson(socket, { type: "HASH_VERIFIED", matchId: match.matchId, stateHash: match.state.stateHash });
          }
          break;
        }

        case "MAKE_MOVE": {
          const matchId = String(msg.matchId || client.matchId || "");
          const requestId = String(msg.requestId || "");
          const expectedVersion = Number(msg.expectedVersion);
          const match = matches.get(matchId);
          if (!match) {
            sendJson(socket, { type: "MOVE_REJECTED", requestId, code: "MATCH_NOT_FOUND" });
            return;
          }
          if (requestId && match.processedRequests.has(requestId)) {
            sendJson(socket, {
              type: "MOVE_REJECTED",
              requestId,
              code: "DUPLICATE_REQUEST",
              stateVersion: match.state.stateVersion,
            });
            return;
          }
          if (Number.isInteger(expectedVersion) && expectedVersion !== match.state.stateVersion) {
            sendJson(socket, {
              type: "MOVE_REJECTED",
              requestId,
              code: "VERSION_CONFLICT",
              stateVersion: match.state.stateVersion,
            });
            sendJson(socket, { type: "STATE_SYNC", matchId, roomCode: match.roomCode, state: match.state });
            return;
          }
          const myColor: PlayerColor | null =
            match.players.crimson.userId === client.userId
              ? "crimson"
              : match.players.jade.userId === client.userId
              ? "jade"
              : null;
          if (!myColor) {
            sendJson(socket, { type: "MOVE_REJECTED", requestId, code: "NOT_A_MATCH_PLAYER" });
            return;
          }
          const parsedAction = MoveActionSchema.safeParse(msg.action);
          if (!parsedAction.success) {
            sendJson(socket, { type: "MOVE_REJECTED", requestId, code: "INVALID_ACTION_SCHEMA" });
            return;
          }

          // Update server-authoritative clock for mover
          if (match.clockRunning && match.state.phase === "BATTLE" && match.clocksMs[myColor] > 0) {
            const nowMs = Date.now();
            const spent = Math.max(0, nowMs - match.lastClockTickMs);
            match.clocksMs[myColor] = Math.max(0, match.clocksMs[myColor] - spent + match.incrementMs);
            match.lastClockTickMs = nowMs;
          }

          const result = applyAction(match.state, myColor, parsedAction.data as GameAction);
          if (!result.ok) {
            sendJson(socket, {
              type: "MOVE_REJECTED",
              requestId,
              code: result.code,
              stateVersion: match.state.stateVersion,
            });
            return;
          }
          if (requestId) match.processedRequests.add(requestId);
          match.drawOfferedBy = null;

          for (const color of ["crimson", "jade"] as PlayerColor[]) {
            const targetSock = clientsByUser.get(match.players[color].userId)?.socket;
            sendJson(targetSock, {
              type: "GAME_STATE_UPDATED",
              matchId,
              requestId,
              clocksMs: match.clocksMs,
              state: match.state,
            });
            if (match.state.phase === "ENDED") {
              sendJson(targetSock, {
                type: "MATCH_ENDED",
                matchId,
                winner: match.state.winner,
                victoryType: match.state.victoryType,
              });
            }
          }
          break;
        }

        case "REQUEST_SYNC": {
          const matchId = String(msg.matchId || client.matchId || "");
          const match = matches.get(matchId);
          if (match) {
            sendJson(socket, { type: "STATE_SYNC", matchId, roomCode: match.roomCode, state: match.state });
          }
          break;
        }

        case "CHAT_MESSAGE": {
          const now = Date.now();
          if (now - client.lastChatAt < 750) {
            sendJson(socket, { type: "ERROR", code: "CHAT_RATE_LIMITED" });
            return;
          }
          client.lastChatAt = now;
          const matchId = String(msg.matchId || client.matchId || "");
          const match = matches.get(matchId);
          const text = String(msg.message || "").trim().slice(0, 300);
          if (!match || !text) return;
          for (const color of ["crimson", "jade"] as PlayerColor[]) {
            sendJson(clientsByUser.get(match.players[color].userId)?.socket, {
              type: "CHAT_MESSAGE",
              matchId,
              sender: client.username,
              message: text,
            });
          }
          break;
        }

        case "OFFER_DRAW": {
          const match = matches.get(String(msg.matchId || client.matchId || ""));
          if (!match || match.state.phase === "ENDED") return;
          const myColor: PlayerColor = match.players.crimson.userId === client.userId ? "crimson" : "jade";
          match.drawOfferedBy = myColor;
          const oppColor: PlayerColor = myColor === "crimson" ? "jade" : "crimson";
          sendJson(clientsByUser.get(match.players[oppColor].userId)?.socket, {
            type: "OFFER_DRAW",
            matchId: match.matchId,
            from: client.username,
          });
          break;
        }

        case "ACCEPT_DRAW": {
          const match = matches.get(String(msg.matchId || client.matchId || ""));
          if (!match || !match.drawOfferedBy || match.state.phase === "ENDED") return;
          match.state.phase = "ENDED";
          match.state.winner = "draw";
          match.state.victoryType = "mutual_agreement";
          for (const color of ["crimson", "jade"] as PlayerColor[]) {
            sendJson(clientsByUser.get(match.players[color].userId)?.socket, {
              type: "MATCH_ENDED",
              matchId: match.matchId,
              winner: "draw",
              victoryType: "mutual_agreement",
            });
          }
          break;
        }

        case "REJECT_DRAW": {
          const match = matches.get(String(msg.matchId || client.matchId || ""));
          if (!match || !match.drawOfferedBy) return;
          const offerer = match.drawOfferedBy;
          match.drawOfferedBy = null;
          sendJson(clientsByUser.get(match.players[offerer].userId)?.socket, {
            type: "REJECT_DRAW",
            matchId: match.matchId,
          });
          break;
        }

        case "REMATCH_REQUEST": {
          const match = matches.get(String(msg.matchId || client.matchId || ""));
          if (!match || match.state.phase !== "ENDED") return;
          match.rematchVotes.add(client.userId);
          if (match.rematchVotes.size >= 2) {
            const newId = crypto.randomUUID();
            const nextState = createStandardGame(match.state.firstDeployer === "crimson" ? "jade" : "crimson");
            const tc = TIME_CONTROL_CONFIG[match.timeControl] ?? TIME_CONTROL_CONFIG.rapid;
            const nextMatch: ActiveMatch = {
              matchId: newId,
              roomCode: match.roomCode,
              gameMode: match.gameMode,
              timeControl: match.timeControl,
              players: { crimson: match.players.jade, jade: match.players.crimson },
              loadedClients: new Set(),
              clocksMs: { crimson: tc.initialMs, jade: tc.initialMs },
              incrementMs: tc.incrementMs,
              lastClockTickMs: Date.now(),
              clockRunning: false,
              state: nextState,
              processedRequests: new Set(),
              disconnectTimers: new Map(),
              drawOfferedBy: null,
              rematchVotes: new Set(),
            };
            matches.set(newId, nextMatch);
            for (const color of ["crimson", "jade"] as PlayerColor[]) {
              const c = clientsByUser.get(nextMatch.players[color].userId);
              if (c) {
                c.matchId = newId;
                const oppColor: PlayerColor = color === "crimson" ? "jade" : "crimson";
                sendJson(c.socket, {
                  type: "MATCH_STARTED",
                  matchId: newId,
                  roomCode: nextMatch.roomCode,
                  yourColor: color,
                  opponentName: nextMatch.players[oppColor].username,
                  timeControl: nextMatch.timeControl,
                  clocksMs: nextMatch.clocksMs,
                  rulesetVersion: nextState.rulesetVersion,
                  state: nextState,
                });
              }
            }
          }
          break;
        }
      }
    });

    socket.on("close", () => {
      if (!client) return;
      const uid = client.userId;
      const mid = client.matchId;
      if (mid && matches.has(mid)) {
        const match = matches.get(mid)!;
        if (match.state.phase !== "ENDED") {
          const myColor: PlayerColor = match.players.crimson.userId === uid ? "crimson" : "jade";
          const oppColor: PlayerColor = myColor === "crimson" ? "jade" : "crimson";
          sendJson(clientsByUser.get(match.players[oppColor].userId)?.socket, {
            type: "PLAYER_DISCONNECTED",
            userId: uid,
            graceSeconds: RECONNECT_GRACE_SEC,
          });
          const t = setTimeout(() => {
            if (match.state.phase !== "ENDED") {
              match.state.phase = "ENDED";
              match.state.winner = oppColor;
              match.state.victoryType = "disconnect";
              sendJson(clientsByUser.get(match.players[oppColor].userId)?.socket, {
                type: "MATCH_ENDED",
                matchId: mid,
                winner: oppColor,
                victoryType: "disconnect",
              });
            }
          }, RECONNECT_GRACE_SEC * 1000);
          t.unref();
          match.disconnectTimers.set(uid, t);
        }
      }
    });
  });

  return app;
}

if (process.argv[1]?.endsWith("index.ts") || process.argv[1]?.endsWith("index.js")) {
  const port = Number(process.env.PORT || 8080);
  const host = process.env.HOST || "0.0.0.0";
  const server = await buildServer();
  await server.listen({ port, host });
  console.log(`VAREK Authoritative Server listening on http://${host}:${port}`);
}
