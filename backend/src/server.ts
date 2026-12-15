import dns from 'node:dns';
import type pg from 'pg';
import { buildApp } from './app.js';
import { loadDefaultBackendEnvFiles, loadEnv } from './config/env.js';
import { runMigrations } from './db/migrate.js';
import { createPgPool } from './db/pool.js';
import { OtpDeliveryService } from './services/otp-delivery.js';
import { MemoryFinTrackStore } from './store/memory-store.js';
import { PostgresFinTrackStore } from './store/postgres-store.js';

async function start() {
  dns.setDefaultResultOrder('ipv4first');
  loadDefaultBackendEnvFiles();
  const env = loadEnv();

  let pool: pg.Pool | null = null;
  let store;

  if (env.DATABASE_URL) {
    await runMigrations(env.DATABASE_URL, env.DATABASE_SSL);
    pool = createPgPool(env.DATABASE_URL, env.DATABASE_SSL, {
      max: env.PG_POOL_MAX,
      statementTimeoutMs: env.PG_STATEMENT_TIMEOUT_MS,
    });
    store = new PostgresFinTrackStore(pool);
  } else {
    console.info(
      `DATABASE_URL not set — using local file-backed store at ${env.LOCAL_STORE_FILE}.`,
    );
    store = await MemoryFinTrackStore.open(env.LOCAL_STORE_FILE);
  }

  const otpDelivery = new OtpDeliveryService(env);
  if (otpDelivery.isSmtpConfigured) {
    try {
      await otpDelivery.verifySmtp();
      console.info(`SMTP email delivery verified (${env.SMTP_HOST}:${env.SMTP_PORT}).`);
    } catch (err) {
      console.warn('SMTP verification failed at startup:', err instanceof Error ? err.message : err);
    }
  }

  const app = await buildApp({
    env,
    store,
    otpDelivery,
    checkReady: pool
      ? async () => {
          await pool!.query('SELECT 1');
          return true;
        }
      : undefined,
  });

  const cleanupTimer = setInterval(() => {
    void store.purgeExpiredAuthArtifacts().catch((err) => {
      console.warn('Auth artifact cleanup failed:', err instanceof Error ? err.message : err);
    });
  }, env.AUTH_CLEANUP_INTERVAL_MS);
  cleanupTimer.unref();

  const close = async () => {
    clearInterval(cleanupTimer);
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
