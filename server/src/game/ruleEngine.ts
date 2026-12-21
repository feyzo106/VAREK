import crypto from "node:crypto";

export type PlayerColor = "crimson" | "jade";
export type PieceType = "root" | "bastion" | "raider" | "breaker" | "nexus" | "shaper";
export type PieceZone = "board" | "reserve" | "captive" | "destroyed";
export type GamePhase = "DEPLOYMENT" | "BATTLE" | "ENDED";

export interface AxialCoord {
  q: number;
  r: number;
}

export interface PieceRecord {
  id: string;
  owner: PlayerColor;
  type: PieceType;
  zone: PieceZone;
  coord: AxialCoord | null;
}

export interface GameAction {
  type:
    | "DEPLOY_INITIAL"
    | "MOVE"
    | "DEPLOY_RESERVE"
    | "RESCUE_CAPTIVE"
    | "DESTROY_CAPTIVE"
    | "TRANSFORM"
    | "PASS"
    | "RESIGN";
  pieceId?: string;
  targetType?: "bastion" | "raider" | "breaker" | "nexus";
  target?: AxialCoord;
}

export interface ServerGameState {
  rulesetVersion: string;
  stateVersion: number;
  phase: GamePhase;
  firstDeployer: PlayerColor;
  activePlayer: PlayerColor;
  turnNumber: number;
  deploymentCounts: Record<PlayerColor, number>;
  essence: Record<PlayerColor, number>;
  pieces: PieceRecord[];
  sealOwners: Record<string, PlayerColor | "">;
  sealHoldTurns: Record<PlayerColor, number>;
  convergencePending: Record<PlayerColor, boolean>;
  consecutivePasses: number;
  noProgressTurns: number;
  stateHashCounts: Record<string, number>;
  stateHash: string;
  winner: PlayerColor | "draw" | "";
  victoryType: string;
  lastMove: Record<string, unknown>;
  moveHistory: Array<Record<string, unknown>>;
}

export const BOARD_RADIUS = 4;
export const DIRECTIONS: AxialCoord[] = [
  { q: 1, r: 0 },
  { q: 1, r: -1 },
  { q: 0, r: -1 },
  { q: -1, r: 0 },
  { q: -1, r: 1 },
  { q: 0, r: 1 },
];
export const OUTER_CORNERS: AxialCoord[] = [
  { q: 4, r: 0 },
  { q: 4, r: -4 },
  { q: 0, r: -4 },
  { q: -4, r: 0 },
  { q: -4, r: 4 },
  { q: 0, r: 4 },
];
const LINE_AXES: AxialCoord[] = [
  { q: 1, r: 0 },
  { q: 1, r: -1 },
  { q: 0, r: -1 },
];

export const PIECE_SPECS: Record<
  PieceType,
  { start: number; max: number; move: number; pressure: number; resistance: number; special: boolean }
> = {
  root: { start: 5, max: 5, move: 1, pressure: 1, resistance: 2, special: false },
  bastion: { start: 3, max: 4, move: 1, pressure: 1, resistance: 3, special: true },
  raider: { start: 3, max: 4, move: 2, pressure: 1, resistance: 2, special: true },
  breaker: { start: 2, max: 3, move: 1, pressure: 2, resistance: 2, special: true },
  nexus: { start: 1, max: 2, move: 1, pressure: 1, resistance: 2, special: true },
  shaper: { start: 1, max: 1, move: 1, pressure: 1, resistance: 2, special: true },
};

const PIECE_ORDER: PieceType[] = ["root", "bastion", "raider", "breaker", "nexus", "shaper"];
const TRANSFORM_TARGETS = new Set(["bastion", "raider", "breaker", "nexus"]);

export const coordKey = (c: AxialCoord): string => `${c.q},${c.r}`;
export const opponentOf = (p: PlayerColor): PlayerColor => (p === "crimson" ? "jade" : "crimson");
export const isValidCoord = (c: AxialCoord, radius = BOARD_RADIUS): boolean =>
  Math.max(Math.abs(c.q), Math.abs(c.r), Math.abs(c.q + c.r)) <= radius;
export const hexDistance = (a: AxialCoord, b: AxialCoord): number =>
  (Math.abs(a.q - b.q) + Math.abs(a.r - b.r) + Math.abs(-a.q - a.r - (-b.q - b.r))) / 2;
export const isDeployZone = (c: AxialCoord, owner: PlayerColor): boolean =>
  isValidCoord(c) && (owner === "crimson" ? c.r <= -3 : c.r >= 3);

export function getAllCoords(radius = BOARD_RADIUS): AxialCoord[] {
  const out: AxialCoord[] = [];
  for (let r = -radius; r <= radius; r++) {
    const qMin = Math.max(-radius, -r - radius);
    const qMax = Math.min(radius, -r + radius);
    for (let q = qMin; q <= qMax; q++) out.push({ q, r });
  }
  return out;
}

export function getNeighbors(c: AxialCoord): AxialCoord[] {
  const res: AxialCoord[] = [];
  for (const d of DIRECTIONS) {
    const n = { q: c.q + d.q, r: c.r + d.r };
    if (isValidCoord(n)) res.push(n);
  }
  return res;
}

function buildBoardMap(state: ServerGameState): Map<string, PieceRecord> {
  const map = new Map<string, PieceRecord>();
  for (const p of state.pieces) {
    if (p.zone === "board" && p.coord) map.set(coordKey(p.coord), p);
  }
  return map;
}

export function computeActiveNetwork(state: ServerGameState, owner: PlayerColor): Set<string> {
  const boardMap = buildBoardMap(state);
  const owned = state.pieces.filter((p) => p.owner === owner && p.zone === "board" && p.coord);
  const adj = new Map<string, Set<string>>();
  for (const p of owned) adj.set(p.id, new Set());

  const link = (a: string, b: string) => {
    if (a === b) return;
    adj.get(a)?.add(b);
    adj.get(b)?.add(a);
  };

  for (const p of owned) {
    const c = p.coord!;
    for (const d of DIRECTIONS) {
      const n = { q: c.q + d.q, r: c.r + d.r };
      if (!isValidCoord(n)) continue;
      const nb = boardMap.get(coordKey(n));
      if (nb && nb.owner === owner) {
        link(p.id, nb.id);
      } else if (!nb && p.type === "nexus") {
        const far = { q: c.q + d.q * 2, r: c.r + d.r * 2 };
        if (isValidCoord(far)) {
          const fp = boardMap.get(coordKey(far));
          if (fp && fp.owner === owner) link(p.id, fp.id);
        }
      }
    }
  }

  // Line formation endpoint bridges (3+ aligned)
  const ownedCoordSet = new Set(owned.map((p) => coordKey(p.coord!)));
  for (const axis of LINE_AXES) {
    for (const p of owned) {
      const start = p.coord!;
      if (ownedCoordSet.has(coordKey({ q: start.q - axis.q, r: start.r - axis.r }))) continue;
      const run: AxialCoord[] = [];
      let cur = start;
      while (ownedCoordSet.has(coordKey(cur))) {
        run.push(cur);
        cur = { q: cur.q + axis.q, r: cur.r + axis.r };
      }
      if (run.length >= 3) {
        const extend = (ep: AxialCoord, dir: AxialCoord) => {
          const mid = { q: ep.q + dir.q, r: ep.r + dir.r };
          const far = { q: ep.q + dir.q * 2, r: ep.r + dir.r * 2 };
          if (!isValidCoord(mid) || !isValidCoord(far) || boardMap.has(coordKey(mid))) return;
          const epP = boardMap.get(coordKey(ep));
          const farP = boardMap.get(coordKey(far));
          if (epP && farP && farP.owner === owner) link(epP.id, farP.id);
        };
        extend(run[run.length - 1], axis);
        extend(run[0], { q: -axis.q, r: -axis.r });
      }
    }
  }

  const active = new Set<string>();
  const queue: string[] = [];
  for (const p of owned) {
    if (isDeployZone(p.coord!, owner)) {
      active.add(p.id);
      queue.push(p.id);
    }
  }
  while (queue.length > 0) {
    const cur = queue.shift()!;
    for (const nxt of adj.get(cur) ?? []) {
      if (!active.has(nxt)) {
        active.add(nxt);
        queue.push(nxt);
      }
    }
  }
  return active;
}

function recomputeSeals(state: ServerGameState): void {
  const boardMap = buildBoardMap(state);
  const actC = computeActiveNetwork(state, "crimson");
  const actJ = computeActiveNetwork(state, "jade");
  state.sealOwners = {};
  for (const d of DIRECTIONS) {
    const occ = boardMap.get(coordKey(d));
    if (occ && ((occ.owner === "crimson" && actC.has(occ.id)) || (occ.owner === "jade" && actJ.has(occ.id)))) {
      state.sealOwners[coordKey(d)] = occ.owner;
    } else {
      state.sealOwners[coordKey(d)] = "";
    }
  }
}

export function computeStateHash(state: ServerGameState): string {
  const phaseNum = state.phase === "DEPLOYMENT" ? 0 : state.phase === "BATTLE" ? 1 : 2;
  const parts: string[] = [
    `P:${phaseNum}|A:${state.activePlayer}|E:${state.essence.crimson},${state.essence.jade}|SH:${state.sealHoldTurns.crimson},${state.sealHoldTurns.jade}|CP:${state.convergencePending.crimson ? 1 : 0},${state.convergencePending.jade ? 1 : 0}`,
  ];
  const sorted = [...state.pieces].sort((a, b) => a.id.localeCompare(b.id));
  for (const p of sorted) {
    const q = p.zone === "board" && p.coord ? p.coord.q : 999;
    const r = p.zone === "board" && p.coord ? p.coord.r : 999;
    parts.push(`${p.id}:${p.owner}:${p.type}:${p.zone}:${q},${r}`);
  }
  return crypto.createHash("sha256").update(parts.join(";")).digest("hex");
}

export function applyDeploymentPreset(
  state: ServerGameState,
  preset: "balanced" | "defensive" | "aggressive" | "network" | "mobility" = "balanced"
): boolean {
  if (state.phase !== "DEPLOYMENT" || state.turnNumber !== 0) return false;
  const presets: Record<string, Array<{ type: PieceType; q: number; r: number }>> = {
    balanced: [
      { type: "root", q: 0, r: -4 },
      { type: "root", q: 2, r: -4 },
      { type: "root", q: 1, r: -3 },
      { type: "bastion", q: 2, r: -3 },
      { type: "raider", q: 0, r: -3 },
      { type: "breaker", q: 3, r: -3 },
      { type: "nexus", q: 1, r: -4 },
    ],
    defensive: [
      { type: "root", q: 1, r: -4 },
      { type: "root", q: 3, r: -4 },
      { type: "bastion", q: 0, r: -3 },
      { type: "bastion", q: 2, r: -3 },
      { type: "bastion", q: 3, r: -3 },
      { type: "nexus", q: 2, r: -4 },
      { type: "shaper", q: 1, r: -3 },
    ],
    aggressive: [
      { type: "root", q: 1, r: -4 },
      { type: "root", q: 2, r: -4 },
      { type: "breaker", q: 1, r: -3 },
      { type: "breaker", q: 2, r: -3 },
      { type: "raider", q: 0, r: -3 },
      { type: "raider", q: 3, r: -3 },
      { type: "bastion", q: 3, r: -4 },
    ],
    network: [
      { type: "root", q: 0, r: -4 },
      { type: "root", q: 2, r: -4 },
      { type: "root", q: 4, r: -4 },
      { type: "nexus", q: 1, r: -3 },
      { type: "shaper", q: 2, r: -3 },
      { type: "bastion", q: 3, r: -3 },
      { type: "raider", q: -1, r: -3 },
    ],
    mobility: [
      { type: "root", q: 1, r: -4 },
      { type: "root", q: 3, r: -4 },
      { type: "raider", q: -1, r: -3 },
      { type: "raider", q: 1, r: -3 },
      { type: "raider", q: 3, r: -3 },
      { type: "breaker", q: 2, r: -3 },
      { type: "nexus", q: 2, r: -4 },
    ],
  };
  const list = presets[preset] ?? presets.balanced;
  let ci = 0;
  let ji = 0;
  while (state.phase === "DEPLOYMENT") {
    const p = state.activePlayer;
    const item = p === "crimson" ? list[ci++] : list[ji++];
    const target = p === "crimson" ? { q: item.q, r: item.r } : { q: -item.q, r: -item.r };
    const piece = state.pieces.find((x) => x.owner === p && x.zone === "reserve" && x.type === item.type);
    if (!piece) return false;
    const res = applyAction(state, p, { type: "DEPLOY_INITIAL", pieceId: piece.id, target });
    if (!res.ok) return false;
  }
  return true;
}

export function createStandardGame(firstDeployer: PlayerColor = "crimson"): ServerGameState {
  const pieces: PieceRecord[] = [];
  for (const owner of ["crimson", "jade"] as PlayerColor[]) {
    for (const ptype of PIECE_ORDER) {
      for (let i = 1; i <= PIECE_SPECS[ptype].start; i++) {
        pieces.push({
          id: `${owner}_${ptype}_${String(i).padStart(2, "0")}`,
          owner,
          type: ptype,
          zone: "reserve",
          coord: null,
        });
      }
    }
  }
  const state: ServerGameState = {
    rulesetVersion: "1.0.0",
    stateVersion: 0,
    phase: "DEPLOYMENT",
    firstDeployer,
    activePlayer: firstDeployer,
    turnNumber: 0,
    deploymentCounts: { crimson: 0, jade: 0 },
    essence: { crimson: 3, jade: 3 },
    pieces,
    sealOwners: {},
    sealHoldTurns: { crimson: 0, jade: 0 },
    convergencePending: { crimson: false, jade: false },
    consecutivePasses: 0,
    noProgressTurns: 0,
    stateHashCounts: {},
    stateHash: "",
    winner: "",
    victoryType: "",
    lastMove: {},
    moveHistory: [],
  };
  recomputeSeals(state);
  state.stateHash = computeStateHash(state);
  state.stateHashCounts[state.stateHash] = 1;
  return state;
}

export function getLegalMovesForPiece(state: ServerGameState, pieceId: string): AxialCoord[] {
  if (state.phase !== "BATTLE") return [];
  const p = state.pieces.find((x) => x.id === pieceId);
  if (!p || p.zone !== "board" || !p.coord || p.owner !== state.activePlayer) return [];
  const boardMap = buildBoardMap(state);
  const range = PIECE_SPECS[p.type].move;

  if (range === 1) {
    return getNeighbors(p.coord).filter((n) => !boardMap.has(coordKey(n)));
  }

  // Raider: up to 2 empty steps, can turn mid-move, cannot jump
  const visited = new Map<string, number>([[coordKey(p.coord), 0]]);
  const queue: AxialCoord[] = [p.coord];
  const out: AxialCoord[] = [];
  while (queue.length > 0) {
    const cur = queue.shift()!;
    const dist = visited.get(coordKey(cur))!;
    if (dist >= range) continue;
    for (const n of getNeighbors(cur)) {
      const k = coordKey(n);
      if (boardMap.has(k) || visited.has(k)) continue;
      visited.set(k, dist + 1);
      out.push(n);
      queue.push(n);
    }
  }
  return out;
}

export function evaluatePressure(
  state: ServerGameState,
  targetCoord: AxialCoord,
  attacker: PlayerColor
): { attackerCount: number; totalPressure: number; totalResistance: number; ringCapture: boolean; willCapture: boolean } {
  const boardMap = buildBoardMap(state);
  const target = boardMap.get(coordKey(targetCoord));
  if (!target) {
    return { attackerCount: 0, totalPressure: 0, totalResistance: 0, ringCapture: false, willCapture: false };
  }
  const baseRes = PIECE_SPECS[target.type].resistance;
  let bastionBonus = 0;
  let attackerCount = 0;
  let totalPressure = 0;
  let allSix = true;

  for (const d of DIRECTIONS) {
    const n = { q: targetCoord.q + d.q, r: targetCoord.r + d.r };
    if (!isValidCoord(n)) {
      allSix = false;
      continue;
    }
    const occ = boardMap.get(coordKey(n));
    if (!occ) {
      allSix = false;
      continue;
    }
    if (occ.owner === attacker) {
      attackerCount++;
      totalPressure += PIECE_SPECS[occ.type].pressure;
    } else {
      allSix = false;
      if (occ.owner === target.owner && occ.type === "bastion") {
        bastionBonus = 1;
      }
    }
  }
  const totalResistance = baseRes + bastionBonus;
  return {
    attackerCount,
    totalPressure,
    totalResistance,
    ringCapture: allSix,
    willCapture: allSix || (attackerCount >= 2 && totalPressure >= totalResistance),
  };
}

function canTransformRoot(state: ServerGameState, owner: PlayerColor, rootId: string): boolean {
  const root = state.pieces.find((p) => p.id === rootId);
  if (!root || root.owner !== owner || root.zone !== "board" || root.type !== "root" || !root.coord) return false;
  const active = computeActiveNetwork(state, owner);
  if (!active.has(root.id)) return false;
  const boardMap = buildBoardMap(state);
  const a = root.coord;
  for (let i = 0; i < 6; i++) {
    const b = { q: a.q + DIRECTIONS[i].q, r: a.r + DIRECTIONS[i].r };
    const c = { q: a.q + DIRECTIONS[(i + 1) % 6].q, r: a.r + DIRECTIONS[(i + 1) % 6].r };
    const pb = boardMap.get(coordKey(b));
    const pc = boardMap.get(coordKey(c));
    if (pb && pc && pb.owner === owner && pc.owner === owner && active.has(pb.id) && active.has(pc.id)) {
      if (pb.type === "shaper" || pc.type === "shaper") return true;
    }
  }
  return false;
}

export function validateAction(
  state: ServerGameState,
  player: PlayerColor,
  action: GameAction
): { ok: boolean; code: string } {
  if (state.phase === "ENDED") return { ok: false, code: "MATCH_ENDED" };
  if (action.type === "RESIGN") return { ok: true, code: "OK" };
  if (player !== state.activePlayer) return { ok: false, code: "NOT_YOUR_TURN" };
  const boardMap = buildBoardMap(state);

  switch (action.type) {
    case "DEPLOY_INITIAL": {
      if (state.phase !== "DEPLOYMENT") return { ok: false, code: "WRONG_PHASE" };
      const p = state.pieces.find((x) => x.id === action.pieceId);
      if (!p || p.owner !== player || p.zone !== "reserve") return { ok: false, code: "PIECE_NOT_IN_RESERVE" };
      if (!action.target || !isDeployZone(action.target, player)) return { ok: false, code: "OUTSIDE_DEPLOY_ZONE" };
      if (boardMap.has(coordKey(action.target))) return { ok: false, code: "CELL_OCCUPIED" };
      const placed = state.deploymentCounts[player];
      const remAfter = 6 - placed;
      const rootsPlaced = state.pieces.filter((x) => x.owner === player && x.zone === "board" && x.type === "root").length;
      if (p.type !== "root" && rootsPlaced + remAfter < 2) return { ok: false, code: "MIN_ROOTS_REQUIRED" };
      return { ok: true, code: "OK" };
    }
    case "MOVE": {
      if (state.phase !== "BATTLE") return { ok: false, code: "DEPLOY_FIRST" };
      if (!action.pieceId || !action.target || !isValidCoord(action.target)) return { ok: false, code: "INVALID_CELL" };
      const legal = getLegalMovesForPiece(state, action.pieceId);
      if (!legal.some((c) => c.q === action.target!.q && c.r === action.target!.r)) {
        return { ok: false, code: "ILLEGAL_MOVE" };
      }
      return { ok: true, code: "OK" };
    }
    case "DEPLOY_RESERVE": {
      if (state.phase !== "BATTLE") return { ok: false, code: "WRONG_PHASE" };
      if (state.essence[player] < 1) return { ok: false, code: "INSUFFICIENT_ESSENCE" };
      const p = state.pieces.find((x) => x.id === action.pieceId);
      if (!p || p.owner !== player || p.zone !== "reserve") return { ok: false, code: "PIECE_NOT_IN_RESERVE" };
      if (!action.target || !isDeployZone(action.target, player) || boardMap.has(coordKey(action.target))) {
        return { ok: false, code: "INVALID_DEPLOY_CELL" };
      }
      return { ok: true, code: "OK" };
    }
    case "RESCUE_CAPTIVE": {
      if (state.phase !== "BATTLE") return { ok: false, code: "WRONG_PHASE" };
      const p = state.pieces.find((x) => x.id === action.pieceId);
      if (!p || p.owner !== player || p.zone !== "captive") return { ok: false, code: "PIECE_NOT_CAPTIVE" };
      const cost = p.type === "root" ? 2 : 3;
      if (state.essence[player] < cost) return { ok: false, code: "INSUFFICIENT_ESSENCE" };
      if (!action.target || !isDeployZone(action.target, player) || boardMap.has(coordKey(action.target))) {
        return { ok: false, code: "INVALID_DEPLOY_CELL" };
      }
      return { ok: true, code: "OK" };
    }
    case "DESTROY_CAPTIVE": {
      if (state.phase !== "BATTLE") return { ok: false, code: "WRONG_PHASE" };
      if (state.essence[player] < 2) return { ok: false, code: "INSUFFICIENT_ESSENCE" };
      const p = state.pieces.find((x) => x.id === action.pieceId);
      if (!p || p.owner !== opponentOf(player) || p.zone !== "captive") return { ok: false, code: "NOT_ENEMY_CAPTIVE" };
      return { ok: true, code: "OK" };
    }
    case "TRANSFORM": {
      if (state.phase !== "BATTLE") return { ok: false, code: "WRONG_PHASE" };
      if (state.essence[player] < 2) return { ok: false, code: "INSUFFICIENT_ESSENCE" };
      if (!action.pieceId || !action.targetType || !TRANSFORM_TARGETS.has(action.targetType)) {
        return { ok: false, code: "INVALID_TRANSFORM_TARGET" };
      }
      if (!canTransformRoot(state, player, action.pieceId)) return { ok: false, code: "NO_ACTIVE_SHAPER_TRIANGLE" };
      const owned = state.pieces.filter((x) => x.owner === player && x.type === action.targetType && x.zone !== "destroyed").length;
      if (owned >= PIECE_SPECS[action.targetType].max) return { ok: false, code: "PIECE_LIMIT_REACHED" };
      return { ok: true, code: "OK" };
    }
    case "PASS":
      return state.phase === "BATTLE" ? { ok: true, code: "OK" } : { ok: false, code: "WRONG_PHASE" };
    default:
      return { ok: false, code: "UNKNOWN_ACTION" };
  }
}

export function applyAction(
  state: ServerGameState,
  player: PlayerColor,
  action: GameAction
): { ok: boolean; code: string; captured: string[] } {
  const v = validateAction(state, player, action);
  if (!v.ok) return { ok: false, code: v.code, captured: [] };

  const opp = opponentOf(player);
  const prevSeals = { ...state.sealOwners };
  let madeProgress = false;
  let fromCoord: AxialCoord | null = null;
  let toCoord: AxialCoord | null = null;

  if (action.type === "RESIGN") {
    state.phase = "ENDED";
    state.winner = opp;
    state.victoryType = "resign";
    state.stateVersion++;
    state.turnNumber++;
    state.lastMove = { player, action, captured: [] };
    state.moveHistory.push(state.lastMove);
    state.stateHash = computeStateHash(state);
    return { ok: true, code: "OK", captured: [] };
  }

  if (action.type === "DEPLOY_INITIAL") {
    const p = state.pieces.find((x) => x.id === action.pieceId)!;
    p.zone = "board";
    p.coord = { ...action.target! };
    toCoord = p.coord;
    state.deploymentCounts[player]++;
    recomputeSeals(state);
    state.stateVersion++;
    state.turnNumber++;
    state.lastMove = { player, action, captured: [], to: toCoord };
    state.moveHistory.push(state.lastMove);
    if (state.deploymentCounts.crimson >= 7 && state.deploymentCounts.jade >= 7) {
      state.phase = "BATTLE";
      state.activePlayer = opponentOf(state.firstDeployer);
    } else {
      state.activePlayer = opp;
    }
    state.stateHash = computeStateHash(state);
    state.stateHashCounts[state.stateHash] = (state.stateHashCounts[state.stateHash] ?? 0) + 1;
    return { ok: true, code: "OK", captured: [] };
  }

  switch (action.type) {
    case "MOVE": {
      const p = state.pieces.find((x) => x.id === action.pieceId)!;
      fromCoord = p.coord ? { ...p.coord } : null;
      p.coord = { ...action.target! };
      toCoord = p.coord;
      state.consecutivePasses = 0;
      break;
    }
    case "DEPLOY_RESERVE": {
      const p = state.pieces.find((x) => x.id === action.pieceId)!;
      state.essence[player] = Math.max(0, state.essence[player] - 1);
      p.zone = "board";
      p.coord = { ...action.target! };
      toCoord = p.coord;
      state.consecutivePasses = 0;
      madeProgress = true;
      break;
    }
    case "RESCUE_CAPTIVE": {
      const p = state.pieces.find((x) => x.id === action.pieceId)!;
      const cost = p.type === "root" ? 2 : 3;
      state.essence[player] = Math.max(0, state.essence[player] - cost);
      p.zone = "board";
      p.coord = { ...action.target! };
      toCoord = p.coord;
      state.consecutivePasses = 0;
      madeProgress = true;
      break;
    }
    case "DESTROY_CAPTIVE": {
      const p = state.pieces.find((x) => x.id === action.pieceId)!;
      state.essence[player] = Math.max(0, state.essence[player] - 2);
      p.zone = "destroyed";
      p.coord = null;
      state.consecutivePasses = 0;
      madeProgress = true;
      break;
    }
    case "TRANSFORM": {
      const p = state.pieces.find((x) => x.id === action.pieceId)!;
      state.essence[player] = Math.max(0, state.essence[player] - 2);
      p.type = action.targetType!;
      toCoord = p.coord;
      state.consecutivePasses = 0;
      madeProgress = true;
      break;
    }
    case "PASS": {
      state.consecutivePasses++;
      break;
    }
  }

  // Simultaneous captures only against opponent (no chaining)
  const captured: string[] = [];
  for (const ep of state.pieces) {
    if (ep.owner === opp && ep.zone === "board" && ep.coord) {
      if (evaluatePressure(state, ep.coord, player).willCapture) {
        captured.push(ep.id);
      }
    }
  }
  for (const cid of captured) {
    const p = state.pieces.find((x) => x.id === cid)!;
    p.zone = "captive";
    p.coord = null;
  }
  if (captured.length > 0) {
    state.essence[player] = Math.min(6, state.essence[player] + captured.length);
    madeProgress = true;
  }

  recomputeSeals(state);
  for (const d of DIRECTIONS) {
    if ((prevSeals[coordKey(d)] ?? "") !== (state.sealOwners[coordKey(d)] ?? "")) {
      madeProgress = true;
      break;
    }
  }
  state.noProgressTurns = madeProgress ? 0 : state.noProgressTurns + 1;

  // Victory checks before draw checks
  const countSeals = (owner: PlayerColor) =>
    DIRECTIONS.filter((d) => state.sealOwners[coordKey(d)] === owner).length;

  if (countSeals(opp) >= 4) state.sealHoldTurns[opp]++;
  else state.sealHoldTurns[opp] = 0;

  if (state.sealHoldTurns[opp] >= 2) {
    state.phase = "ENDED";
    state.winner = opp;
    state.victoryType = "seal";
  } else {
    if (countSeals(player) < 4) state.sealHoldTurns[player] = 0;
    const remOpp = state.pieces.filter((x) => x.owner === opp && x.zone !== "destroyed").length;
    const remPlayer = state.pieces.filter((x) => x.owner === player && x.zone !== "destroyed").length;
    if (remOpp <= 4) {
      state.phase = "ENDED";
      state.winner = player;
      state.victoryType = "elimination";
    } else if (remPlayer <= 4) {
      state.phase = "ENDED";
      state.winner = opp;
      state.victoryType = "elimination";
    }
  }

  state.stateVersion++;
  state.turnNumber++;
  state.lastMove = {
    player,
    action,
    captured,
    ...(fromCoord ? { from: fromCoord } : {}),
    ...(toCoord ? { to: toCoord } : {}),
  };
  state.moveHistory.push(state.lastMove);

  if (state.phase !== "ENDED") {
    state.activePlayer = opp;
  }
  state.stateHash = computeStateHash(state);
  state.stateHashCounts[state.stateHash] = (state.stateHashCounts[state.stateHash] ?? 0) + 1;

  if (state.phase !== "ENDED") {
    if (state.stateHashCounts[state.stateHash] >= 3) {
      state.phase = "ENDED";
      state.winner = "draw";
      state.victoryType = "threefold_repetition";
    } else if (state.consecutivePasses >= 2) {
      state.phase = "ENDED";
      state.winner = "draw";
      state.victoryType = "consecutive_passes";
    } else if (state.noProgressTurns >= 40) {
      state.phase = "ENDED";
      state.winner = "draw";
      state.victoryType = "no_progress_40";
    }
  }

  return { ok: true, code: "OK", captured };
}
