import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadDefaultBackendEnvFiles, loadEnv } from '../config/env.js';
import { createPgPool, type DatabaseSslMode } from './pool.js';

export async function runMigrations(
  databaseUrl: string,
  sslMode: DatabaseSslMode = 'auto',
): Promise<void> {
  const pool = createPgPool(databaseUrl, sslMode);
  try {
    const dir = path.dirname(fileURLToPath(import.meta.url));
    const sqlPath = path.resolve(dir, '../../sql/001_init.sql');
    const sql = await fs.readFile(sqlPath, 'utf8');
    await pool.query(sql);
  } finally {
    await pool.end();
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  loadDefaultBackendEnvFiles();
  const env = loadEnv();
  if (!env.DATABASE_URL) {
    console.error('DATABASE_URL must be set to run migrations.');
    process.exit(1);
  }
  await runMigrations(env.DATABASE_URL, env.DATABASE_SSL);
  console.info('FinTrack database schema migration completed.');
}
