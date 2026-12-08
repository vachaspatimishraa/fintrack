import pg from 'pg';
import { buildApp } from './app.js';
import { loadDefaultBackendEnvFiles, loadEnv } from './config/env.js';
import { runMigrations } from './db/migrate.js';
import { MemoryFinTrackStore } from './store/memory-store.js';
import { PostgresFinTrackStore } from './store/postgres-store.js';

const { Pool } = pg;

async function start() {
  loadDefaultBackendEnvFiles();
  const env = loadEnv();

  let pool: pg.Pool | null = null;
  let store;

  if (env.DATABASE_URL) {
    await runMigrations(env.DATABASE_URL);
    pool = new Pool({ connectionString: env.DATABASE_URL });
    store = new PostgresFinTrackStore(pool);
  } else {
    console.info(
      `DATABASE_URL not set — using local file-backed store at ${env.LOCAL_STORE_FILE}.`,
    );
    store = await MemoryFinTrackStore.open(env.LOCAL_STORE_FILE);
  }

  const app = await buildApp({ env, store });

  const close = async () => {
    await app.close();
    await pool?.end();
    process.exit(0);
  };
  process.on('SIGINT', close);
  process.on('SIGTERM', close);

  await app.listen({ port: env.PORT, host: '0.0.0.0' });
  console.info(`FinTrack backend listening on http://0.0.0.0:${env.PORT}`);
}

start().catch((err) => {
  console.error('Failed to start FinTrack backend:', err);
  process.exit(1);
});
