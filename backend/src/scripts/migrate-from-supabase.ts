import pg from 'pg';
import { loadDefaultBackendEnvFiles, loadEnv } from '../config/env.js';
import { runMigrations } from '../db/migrate.js';
import {
  HttpSupabaseStorageReader,
  migrateFromSupabase,
  type MigrationReport,
} from '../migration/supabase-migrator.js';
import { ReceiptStorageService } from '../services/receipt-storage.js';

const { Pool } = pg;

function formatReport(report: MigrationReport): string {
  const lines: string[] = [];
  lines.push(`Mode: ${report.dryRun ? 'DRY RUN (no target DB/file writes)' : 'LIVE MIGRATION'}`);
  lines.push(
    `Users: source=${report.users.sourceCount}, eligible=${report.users.migratedCount}, skippedAnonymous=${report.users.skippedAnonymous}, legacyPasswordResetNeeded=${report.users.legacyPasswordUsersRequiringReset}, targetTotal=${report.users.targetCount}`,
  );
  for (const t of report.tables) {
    lines.push(
      `Table ${t.table}: present=${t.presentInSource}, source=${t.sourceCount}, migrated=${t.migratedCount}, skippedOrphans=${t.skippedOrphans}, targetTotal=${t.targetCount}`,
    );
  }
  lines.push(
    `Receipts: listed=${report.receipts.objectsListed}, copied=${report.receipts.objectsCopied}, txUrlsRewritten=${report.receipts.transactionUrlsRewritten}, failed=${report.receipts.missingOrFailedKeys.length}`,
  );
  lines.push(
    `Integrity checks: txWithoutUser=${report.orphanChecks.transactionsWithoutUser}, txWithoutAccount=${report.orphanChecks.transactionsWithoutAccount}`,
  );
  return lines.join('\n');
}

async function main(): Promise<void> {
  const dryRun = process.argv.includes('--dry-run');
  loadDefaultBackendEnvFiles();

  const env = loadEnv();
  const sourceDbUrl = process.env.SUPABASE_DB_URL?.trim() ?? '';
  const targetDbUrl = env.DATABASE_URL.trim();
  const supabaseUrl = process.env.SUPABASE_URL?.trim() ?? '';
  const supabaseServiceKey = process.env.SUPABASE_SERVICE_ROLE_KEY?.trim() ?? '';

  if (!sourceDbUrl) {
    throw new Error('SUPABASE_DB_URL must be set to connect read-only to Supabase Postgres.');
  }
  if (!targetDbUrl) {
    throw new Error('DATABASE_URL must be set to connect to the target PostgreSQL database.');
  }

  // Ensure target schema exists before migrating rows (even on dry-run target count queries).
  await runMigrations(targetDbUrl);

  const sourcePool = new Pool({
    connectionString: sourceDbUrl,
    ssl: sourceDbUrl.includes('localhost') || sourceDbUrl.includes('127.0.0.1')
      ? undefined
      : { rejectUnauthorized: false },
  });
  const targetPool = new Pool({
    connectionString: targetDbUrl,
  });

  const receiptStorage = new ReceiptStorageService(env);
  const storageReader =
    supabaseUrl && supabaseServiceKey
      ? new HttpSupabaseStorageReader(supabaseUrl, supabaseServiceKey)
      : null;

  if (!storageReader) {
    console.warn(
      'Notice: SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY not set — skipping receipts bucket binary transfer.',
    );
  }

  const targetClient = await targetPool.connect();
  try {
    if (!dryRun) {
      await targetClient.query('BEGIN');
    }

    const report = await migrateFromSupabase({
      sourceDb: sourcePool,
      targetDb: targetClient,
      receiptStorage,
      storageReader,
      dryRun,
    });

    if (!dryRun) {
      await targetClient.query('COMMIT');
    }

    console.info(formatReport(report));
    if (report.receipts.missingOrFailedKeys.length > 0) {
      console.error('Some receipt objects failed to transfer cleanly.');
      process.exitCode = 1;
    }
  } catch (err) {
    if (!dryRun) {
      await targetClient.query('ROLLBACK').catch(() => undefined);
    }
    throw err;
  } finally {
    targetClient.release();
    await Promise.all([sourcePool.end(), targetPool.end()]);
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  await main();
}
