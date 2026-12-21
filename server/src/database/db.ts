import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Pool } from "pg";
import { drizzle } from "drizzle-orm/node-postgres";
import * as schema from "./schema.js";

export interface DatabaseHandle {
  pool: Pool | null;
  db: ReturnType<typeof drizzle<typeof schema>> | null;
  configured: boolean;
  connected: boolean;
  migrated: boolean;
  lastError: string | null;
}

const handle: DatabaseHandle = {
  pool: null,
  db: null,
  configured: false,
  connected: false,
  migrated: false,
  lastError: null,
};

export async function initDatabase(): Promise<DatabaseHandle> {
  const url = process.env.DATABASE_URL?.trim();
  if (!url || url.includes("YOUR-NEON-HOST")) {
    handle.configured = false;
    handle.connected = false;
    handle.migrated = false;
    handle.lastError = "DATABASE_URL is not configured (Neon PostgreSQL credentials required).";
    return handle;
  }

  handle.configured = true;
  try {
    const pool = new Pool({
      connectionString: url,
      ssl: { rejectUnauthorized: false },
      max: 10,
      idleTimeoutMillis: 30_000,
    });
    await pool.query("SELECT 1");

    // Zero-touch idempotent schema bootstrap for Render/Railway free-tier deploys
    if (process.env.AUTO_MIGRATE !== "false") {
      const __dirname = path.dirname(fileURLToPath(import.meta.url));
      const candidates = [
        path.resolve(__dirname, "../../migrations/0001_initial_schema.sql"),
        path.resolve(process.cwd(), "migrations/0001_initial_schema.sql"),
      ];
      const migPath = candidates.find((p) => fs.existsSync(p));
      if (migPath) {
        const sql = fs.readFileSync(migPath, "utf8");
        await pool.query(sql);
        handle.migrated = true;
      }
    }

    handle.pool = pool;
    handle.db = drizzle(pool, { schema });
    handle.connected = true;
    handle.lastError = null;
  } catch (err) {
    handle.connected = false;
    handle.migrated = false;
    handle.lastError = err instanceof Error ? err.message : "Database connection failed";
  }
  return handle;
}

export function getDatabaseHandle(): DatabaseHandle {
  return handle;
}
