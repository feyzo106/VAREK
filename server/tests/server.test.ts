import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import WebSocket from "ws";
import { buildServer } from "../src/index.js";
import { hashPassword, verifyPassword, generateRoomCode } from "../src/auth/security.js";
import { computeEloUpdate, getLeague } from "../src/ratings/elo.js";
import {
  createStandardGame,
  applyAction,
  getAllCoords,
  getNeighbors,
  hexDistance,
  isValidCoord,
  getLegalMovesForPiece,
  evaluatePressure,
  computeActiveNetwork,
} from "../src/game/ruleEngine.js";

test("Stage 1 shared board vectors match TypeScript engine identically", () => {
  const vecPath = path.resolve(process.cwd(), "../shared/test_vectors/stage1_board_vectors.json");
  const json = JSON.parse(fs.readFileSync(vecPath, "utf8"));
  assert.equal(getAllCoords(4).length, 61);
  for (const v of json.vectors) {
    if (v.id === "valid_and_invalid_coords") {
      for (const c of v.cases) assert.equal(isValidCoord({ q: c.q, r: c.r }), c.valid);
    } else if (v.id === "neighbor_counts") {
      for (const c of v.cases) assert.equal(getNeighbors({ q: c.q, r: c.r }).length, c.expected_neighbors);
    } else if (v.id === "hex_distances") {
      for (const c of v.cases) {
        assert.equal(hexDistance({ q: c.a[0], r: c.a[1] }, { q: c.b[0], r: c.b[1] }), c.distance);
      }
    }
  }
});

test("Core VAREK rules: pressure, Bastion non-stacking, solo Breaker block, Raider turn, Nexus link", () => {
  const st = createStandardGame("crimson");
  st.phase = "BATTLE";
  st.activePlayer = "crimson";
  const place = (id: string, q: number, r: number) => {
    const p = st.pieces.find((x) => x.id === id)!;
    p.zone = "board";
    p.coord = { q, r };
  };

  // Single Breaker cannot solo capture unprotected Root (pressure 2 >= res 2, but attackerCount == 1)
  place("crimson_breaker_01", 1, 0);
  place("jade_root_01", 0, 0);
  assert.equal(evaluatePressure(st, { q: 0, r: 0 }, "crimson").willCapture, false);

  // Adding a second attacker (Root) captures unprotected Root and awards +1 Essence
  place("crimson_root_01", -1, 1);
  const moveRes = applyAction(st, "crimson", { type: "MOVE", pieceId: "crimson_root_01", target: { q: -1, r: 0 } });
  assert.equal(moveRes.ok, true);
  assert.deepEqual(moveRes.captured, ["jade_root_01"]);
  assert.equal(st.essence.crimson, 4);

  // Bastion non-stacking + Raider 2-step turn
  const st2 = createStandardGame("crimson");
  st2.phase = "BATTLE";
  st2.activePlayer = "crimson";
  const p2 = (id: string, q: number, r: number) => {
    const p = st2.pieces.find((x) => x.id === id)!;
    p.zone = "board";
    p.coord = { q, r };
  };
  p2("crimson_raider_01", 0, 0);
  p2("crimson_root_01", 1, 0); // blocks (1,0)
  const raiderMoves = getLegalMovesForPiece(st2, "crimson_raider_01");
  assert.equal(raiderMoves.some((c) => c.q === 1 && c.r === 0), false); // cannot land on occupied
  assert.equal(raiderMoves.some((c) => c.q === 2 && c.r === -1), true); // can route via (1,-1) turning mid-move

  // Nexus bridges across 1 empty cell to activate piece
  const st3 = createStandardGame("crimson");
  st3.phase = "BATTLE";
  const p3 = (id: string, q: number, r: number) => {
    const p = st3.pieces.find((x) => x.id === id)!;
    p.zone = "board";
    p.coord = { q, r };
  };
  p3("crimson_nexus_01", 0, -3); // inside deploy zone
  p3("crimson_root_01", 0, -1); // 2 hexes away across empty (0,-2)
  const actNet = computeActiveNetwork(st3, "crimson");
  assert.equal(actNet.has("crimson_root_01"), true);
});

test("Security (Argon2id + Room Codes) and ELO rating calculation", () => {
  const hash = hashPassword("VarekSecure#2026");
  assert.equal(verifyPassword("VarekSecure#2026", hash), true);
  assert.equal(verifyPassword("WrongPassword", hash), false);
  assert.equal(generateRoomCode().length, 6);
  const elo = computeEloUpdate(1000, 1000, 1);
  assert.equal(elo.newRatingA, 1016);
  assert.equal(elo.newRatingB, 984);
  assert.equal(getLeague(1000), "Silver");
  assert.equal(getLeague(2250), "Ascendant");
});

test("Authoritative WebSocket Multiplayer: Create Room, Join, Ready, Start, Sync Moves, Reject Invalid, Reconnect", async () => {
  process.env.NODE_ENV = "test";
  const app = await buildServer();
  const address = await app.listen({ port: 0, host: "127.0.0.1" });
  const wsUrl = address.replace("http://", "ws://") + "/ws";

  // Verify /health and /ready
  const healthRes = await fetch(`${address}/health`);
  assert.equal(healthRes.status, 200);
  const readyRes = await fetch(`${address}/ready`);
  assert.equal(readyRes.status, 200);

  const connectClient = (name: string, userId?: string) =>
    new Promise<{ ws: WebSocket; msgs: Record<string, unknown>[]; next: (t: string) => Promise<Record<string, unknown>> }>(
      (resolve, reject) => {
        const ws = new WebSocket(wsUrl);
        const msgs: Record<string, unknown>[] = [];
        const waiters: Array<{ type: string; fn: (m: Record<string, unknown>) => void }> = [];
        ws.on("message", (buf) => {
          const m = JSON.parse(buf.toString("utf8")) as Record<string, unknown>;
          const idx = waiters.findIndex((w) => w.type === m.type);
          if (idx >= 0) {
            const w = waiters.splice(idx, 1)[0];
            w.fn(m);
          } else {
            msgs.push(m);
          }
        });
        ws.on("open", () => {
          ws.send(JSON.stringify({ type: "AUTHENTICATE", guestName: name, ...(userId ? { userId } : {}) }));
          resolve({
            ws,
            msgs,
            next: (t: string) => {
              const found = msgs.findIndex((m) => m.type === t);
              if (found >= 0) return Promise.resolve(msgs.splice(found, 1)[0]);
              return new Promise((res) => waiters.push({ type: t, fn: res }));
            },
          });
        });
        ws.on("error", reject);
      }
    );

  const p1 = await connectClient("HostFeyzo");
  const auth1 = await p1.next("AUTHENTICATED");
  const p2 = await connectClient("GuestRiv");
  await p2.next("AUTHENTICATED");

  // Create room -> 6 char code
  p1.ws.send(JSON.stringify({ type: "CREATE_ROOM", timeControl: "rapid" }));
  const created = await p1.next("ROOM_CREATED");
  const roomCode = (created.room as { roomCode: string }).roomCode;
  assert.equal(roomCode.length, 6);

  // Player 2 joins
  p2.ws.send(JSON.stringify({ type: "JOIN_ROOM", roomCode }));
  await p1.next("PLAYER_JOINED");
  await p2.next("PLAYER_JOINED");

  // Both ready
  p1.ws.send(JSON.stringify({ type: "PLAYER_READY", roomCode, ready: true }));
  await p1.next("ROOM_UPDATED");
  await p2.next("ROOM_UPDATED");
  p2.ws.send(JSON.stringify({ type: "PLAYER_READY", roomCode, ready: true }));
  await p1.next("ROOM_UPDATED");
  await p2.next("ROOM_UPDATED");

  // Host starts match
  p1.ws.send(JSON.stringify({ type: "START_MATCH", roomCode }));
  const start1 = await p1.next("MATCH_STARTED");
  const start2 = await p2.next("MATCH_STARTED");
  const matchId = String(start1.matchId);
  const state0 = start1.state as ServerGameState;
  assert.equal(start1.matchId, start2.matchId);

  // Determine who deploys first
  const firstClient = state0.activePlayer === start1.yourColor ? p1 : p2;
  const secondClient = firstClient === p1 ? p2 : p1;
  const firstColor = state0.activePlayer;
  const targetCoord = firstColor === "crimson" ? { q: 0, r: -4 } : { q: 0, r: 4 };

  // Out-of-turn move MUST be rejected
  secondClient.ws.send(
    JSON.stringify({
      type: "MAKE_MOVE",
      matchId,
      requestId: "req-illegal-turn",
      expectedVersion: 0,
      action: { type: "DEPLOY_INITIAL", pieceId: `${opponentOfColor(firstColor)}_root_01`, target: { q: 0, r: firstColor === "crimson" ? 4 : -4 } },
    })
  );
  const rej = await secondClient.next("MOVE_REJECTED");
  assert.equal(rej.code, "NOT_YOUR_TURN");

  // Valid deployment move by active player syncs to BOTH clients
  firstClient.ws.send(
    JSON.stringify({
      type: "MAKE_MOVE",
      matchId,
      requestId: "req-001",
      expectedVersion: 0,
      action: { type: "DEPLOY_INITIAL", pieceId: `${firstColor}_root_01`, target: targetCoord },
    })
  );
  const upd1 = await p1.next("GAME_STATE_UPDATED");
  const upd2 = await p2.next("GAME_STATE_UPDATED");
  assert.equal((upd1.state as ServerGameState).stateVersion, 1);
  assert.equal((upd1.state as ServerGameState).stateHash, (upd2.state as ServerGameState).stateHash);

  // Duplicate requestId MUST be rejected
  firstClient.ws.send(
    JSON.stringify({
      type: "MAKE_MOVE",
      matchId,
      requestId: "req-001",
      expectedVersion: 1,
      action: { type: "DEPLOY_INITIAL", pieceId: `${firstColor}_root_02`, target: targetCoord },
    })
  );
  const dup = await firstClient.next("MOVE_REJECTED");
  assert.equal(dup.code, "DUPLICATE_REQUEST");

  // Disconnect & Reconnect -> STATE_SYNC restores match state!
  p1.ws.close();
  await p2.next("PLAYER_DISCONNECTED");
  const p1Re = await connectClient("HostFeyzo", String(auth1.userId));
  await p1Re.next("AUTHENTICATED");
  const syncMsg = await p1Re.next("STATE_SYNC");
  assert.equal((syncMsg.state as ServerGameState).stateVersion, 1);
  await p2.next("PLAYER_RECONNECTED");

  p1Re.ws.close();
  p2.ws.close();
  await app.close();
});

test("Full Online Match Lifecycle: Preset Deployment, MATCH_LOADED, VERIFY_HASH, Battle Move, Draw, and Rematch", async () => {
  process.env.NODE_ENV = "test";
  const app = await buildServer();
  const address = await app.listen({ port: 0, host: "127.0.0.1" });
  const wsUrl = address.replace("http://", "ws://") + "/ws";

  const openClient = (name: string) =>
    new Promise<{ ws: WebSocket; next: (t: string) => Promise<Record<string, unknown>> }>((resolve, reject) => {
      const ws = new WebSocket(wsUrl);
      const msgs: Record<string, unknown>[] = [];
      const waiters: Array<{ type: string; fn: (m: Record<string, unknown>) => void }> = [];
      ws.on("message", (buf) => {
        const m = JSON.parse(buf.toString("utf8")) as Record<string, unknown>;
        const idx = waiters.findIndex((w) => w.type === m.type);
        if (idx >= 0) waiters.splice(idx, 1)[0].fn(m);
        else msgs.push(m);
      });
      ws.on("open", () => {
        ws.send(JSON.stringify({ type: "AUTHENTICATE", guestName: name }));
        resolve({
          ws,
          next: (t: string) => {
            const found = msgs.findIndex((m) => m.type === t);
            if (found >= 0) return Promise.resolve(msgs.splice(found, 1)[0]);
            return new Promise((res) => waiters.push({ type: t, fn: res }));
          },
        });
      });
      ws.on("error", reject);
    });

  const c1 = await openClient("Alpha");
  await c1.next("AUTHENTICATED");
  const c2 = await openClient("Beta");
  await c2.next("AUTHENTICATED");

  // Create room with balanced preset + password
  c1.ws.send(JSON.stringify({ type: "CREATE_ROOM", roomName: "Arena", password: "secret", deploymentMode: "balanced", hostColor: "crimson" }));
  const created = await c1.next("ROOM_CREATED");
  const code = (created.room as { roomCode: string }).roomCode;

  // Wrong password rejected
  c2.ws.send(JSON.stringify({ type: "JOIN_ROOM", roomCode: code, password: "wrong" }));
  assert.equal((await c2.next("ERROR")).code, "INVALID_ROOM_PASSWORD");

  // Correct password joins
  c2.ws.send(JSON.stringify({ type: "JOIN_ROOM", roomCode: code, password: "secret" }));
  await c1.next("PLAYER_JOINED");
  await c2.next("PLAYER_JOINED");

  c1.ws.send(JSON.stringify({ type: "PLAYER_READY", roomCode: code, ready: true }));
  await c1.next("ROOM_UPDATED");
  await c2.next("ROOM_UPDATED");
  c2.ws.send(JSON.stringify({ type: "PLAYER_READY", roomCode: code, ready: true }));
  await c1.next("ROOM_UPDATED");
  await c2.next("ROOM_UPDATED");

  c1.ws.send(JSON.stringify({ type: "START_MATCH", roomCode: code }));
  const s1 = await c1.next("MATCH_STARTED");
  const s2 = await c2.next("MATCH_STARTED");
  const mid = String(s1.matchId);
  const st0 = s1.state as ServerGameState;
  assert.equal(st0.phase, "BATTLE");

  // Joining an already-started room yields MATCH_ALREADY_STARTED
  const c3 = await openClient("Gamma");
  await c3.next("AUTHENTICATED");
  c3.ws.send(JSON.stringify({ type: "JOIN_ROOM", roomCode: code, password: "secret" }));
  assert.equal((await c3.next("ERROR")).code, "MATCH_ALREADY_STARTED");
  c3.ws.close();

  // Both send MATCH_LOADED + VERIFY_HASH
  c1.ws.send(JSON.stringify({ type: "MATCH_LOADED", matchId: mid }));
  c2.ws.send(JSON.stringify({ type: "MATCH_LOADED", matchId: mid }));
  c1.ws.send(JSON.stringify({ type: "VERIFY_HASH", matchId: mid, stateHash: st0.stateHash }));
  assert.equal((await c1.next("HASH_VERIFIED")).stateHash, st0.stateHash);

  // Active player makes a real BATTLE move
  const activeCol = st0.activePlayer;
  const mover = s1.yourColor === activeCol ? c1 : c2;
  const moverPiece = st0.pieces.find((p) => p.owner === activeCol && p.zone === "board" && p.coord?.r === (activeCol === "crimson" ? -3 : 3))!;
  const stepR = activeCol === "crimson" ? -2 : 2;
  mover.ws.send(
    JSON.stringify({
      type: "MAKE_MOVE",
      matchId: mid,
      requestId: "battle-mv-1",
      expectedVersion: st0.stateVersion,
      action: { type: "MOVE", pieceId: moverPiece.id, target: { q: moverPiece.coord!.q, r: stepR } },
    })
  );
  const u1 = await c1.next("GAME_STATE_UPDATED");
  const u2 = await c2.next("GAME_STATE_UPDATED");
  assert.equal((u1.state as ServerGameState).stateHash, (u2.state as ServerGameState).stateHash);

  // Offer draw -> Reject -> Offer again -> Accept -> Match Ended -> Rematch!
  c1.ws.send(JSON.stringify({ type: "OFFER_DRAW", matchId: mid }));
  await c2.next("OFFER_DRAW");
  c2.ws.send(JSON.stringify({ type: "REJECT_DRAW", matchId: mid }));
  await c1.next("REJECT_DRAW");
  c1.ws.send(JSON.stringify({ type: "OFFER_DRAW", matchId: mid }));
  await c2.next("OFFER_DRAW");
  c2.ws.send(JSON.stringify({ type: "ACCEPT_DRAW", matchId: mid }));
  assert.equal((await c1.next("MATCH_ENDED")).victoryType, "mutual_agreement");
  assert.equal((await c2.next("MATCH_ENDED")).victoryType, "mutual_agreement");

  // Rematch
  c1.ws.send(JSON.stringify({ type: "REMATCH_REQUEST", matchId: mid }));
  c2.ws.send(JSON.stringify({ type: "REMATCH_REQUEST", matchId: mid }));
  const r1 = await c1.next("MATCH_STARTED");
  const r2 = await c2.next("MATCH_STARTED");
  assert.notEqual(r1.matchId, mid);
  assert.equal(r1.matchId, r2.matchId);

  c1.ws.close();
  c2.ws.close();
  await app.close();
});

function opponentOfColor(c: string): string {
  return c === "crimson" ? "jade" : "crimson";
}
