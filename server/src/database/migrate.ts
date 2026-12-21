import "dotenv/config";
import fs from "node:fs";
import path from "node:path";
import { Pool } from "pg";

async function runMigrations() {
  const url = process.env.DATABASE_URL?.trim();
  if (!url || url.includes("YOUR-NEON-HOST")) {
    console.error("ERROR: DATABASE_URL is not configured. Copy .env.example to .env and provide your Neon PostgreSQL SSL URL.");
    process.exit(1);
  }
  const pool = new Pool({ connectionString: url, ssl: { rejectUnauthorized: false } });
  try {
    const migDir = path.resolve(process.cwd(), "migrations");
    const files = fs.readdirSync(migDir).filter((f) => f.endsWith(".sql")).sort();
    for (const file of files) {
      const sql = fs.readFileSync(path.join(migDir, file), "utf8");
      console.log(`Applying migration: ${file}...`);
      await pool.query(sql);
      console.log(`Applied ${file} successfully.`);
    }
    console.log("All Neon PostgreSQL migrations completed.");
  } finally {
    await pool.end();
  }
}

runMigrations().catch((err) => {
  console.error("Migration failed:", err instanceof Error ? err.message : err);
  process.exit(1);
});
