import crypto from "node:crypto";

const ACCESS_SECRET = process.env.JWT_ACCESS_SECRET || "varek-dev-access-secret-change-in-prod-64chars-min";
const REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || "varek-dev-refresh-secret-change-in-prod-64chars-min";
const ROOM_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // Ambiguity-free 32-char alphabet

export interface TokenPayload {
  sub: string;
  username: string;
  isGuest: boolean;
  exp: number;
}

type Argon2SyncFn = (
  algorithm: "argon2id",
  params: {
    message: string;
    nonce: Buffer;
    parallelism: number;
    tagLength: number;
    memory: number;
    passes: number;
  }
) => Buffer;

const argon2SyncFn = (crypto as unknown as { argon2Sync?: Argon2SyncFn }).argon2Sync;

export function hashPassword(password: string): string {
  const salt = crypto.randomBytes(16);
  if (argon2SyncFn) {
    const derived = argon2SyncFn("argon2id", {
      message: password,
      nonce: salt,
      parallelism: 1,
      tagLength: 32,
      memory: 65536,
      passes: 3,
    });
    return `argon2id$65536$3$1$${salt.toString("hex")}$${derived.toString("hex")}`;
  }
  const derived = crypto.scryptSync(password, salt, 32, { N: 16384, r: 8, p: 1 });
  return `scrypt$16384$8$1$${salt.toString("hex")}$${derived.toString("hex")}`;
}

export function verifyPassword(password: string, stored: string): boolean {
  const parts = stored.split("$");
  if (parts.length !== 6) return false;
  const [alg, p1, p2, p3, saltHex, expectedHex] = parts;
  const salt = Buffer.from(saltHex, "hex");
  const expected = Buffer.from(expectedHex, "hex");
  if (alg === "argon2id" && argon2SyncFn) {
    const actual = argon2SyncFn("argon2id", {
      message: password,
      nonce: salt,
      parallelism: Number(p3),
      tagLength: expected.length,
      memory: Number(p1),
      passes: Number(p2),
    });
    return crypto.timingSafeEqual(expected, actual);
  }
  if (alg === "scrypt") {
    const actual = crypto.scryptSync(password, salt, expected.length, {
      N: Number(p1),
      r: Number(p2),
      p: Number(p3),
    });
    return crypto.timingSafeEqual(expected, actual);
  }
  return false;
}

export function signToken(payload: Omit<TokenPayload, "exp">, ttlSeconds: number, refresh = false): string {
  const full: TokenPayload = { ...payload, exp: Math.floor(Date.now() / 1000) + ttlSeconds };
  const body = Buffer.from(JSON.stringify(full)).toString("base64url");
  const sig = crypto
    .createHmac("sha256", refresh ? REFRESH_SECRET : ACCESS_SECRET)
    .update(body)
    .digest("base64url");
  return `${body}.${sig}`;
}

export function verifyToken(token: string, refresh = false): TokenPayload | null {
  const parts = token.split(".");
  if (parts.length !== 2) return null;
  const [body, sig] = parts;
  const expected = crypto
    .createHmac("sha256", refresh ? REFRESH_SECRET : ACCESS_SECRET)
    .update(body)
    .digest("base64url");
  if (sig.length !== expected.length) return null;
  if (!crypto.timingSafeEqual(Buffer.from(sig), Buffer.from(expected))) return null;
  try {
    const parsed = JSON.parse(Buffer.from(body, "base64url").toString("utf8")) as TokenPayload;
    if (parsed.exp < Math.floor(Date.now() / 1000)) return null;
    return parsed;
  } catch {
    return null;
  }
}

export function generateRoomCode(): string {
  const bytes = crypto.randomBytes(6);
  let code = "";
  for (let i = 0; i < 6; i++) {
    code += ROOM_ALPHABET[bytes[i] % ROOM_ALPHABET.length];
  }
  return code;
}

export function sha256Hex(value: string): string {
  return crypto.createHash("sha256").update(value).digest("hex");
}
