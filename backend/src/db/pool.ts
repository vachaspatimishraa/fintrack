import pg from 'pg';

const { Pool } = pg;

export type DatabaseSslMode = 'auto' | 'true' | 'false' | 'no-verify';

const LOCAL_PG_HOSTS = new Set(['localhost', '127.0.0.1', '::1', 'postgres', 'db']);

function shouldEnableSsl(databaseUrl: string): boolean {
  try {
    const parsed = new URL(databaseUrl);
    if (LOCAL_PG_HOSTS.has(parsed.hostname.toLowerCase())) {
      return false;
    }
    const sslMode = parsed.searchParams.get('sslmode')?.toLowerCase();
    // Let pg honor explicit certificate verification or disable directives when requested.
    if (sslMode === 'verify-full' || sslMode === 'verify-ca' || sslMode === 'disable') {
      return false;
    }
    return true;
  } catch {
    return false;
  }
}

export interface CreatePgPoolOptions {
  max?: number;
  statementTimeoutMs?: number;
}

/** Creates a pg.Pool tuned for both local Postgres and serverless Neon connections. */
export function createPgPool(
  databaseUrl: string,
  sslMode: DatabaseSslMode = 'auto',
  options: CreatePgPoolOptions = {},
): pg.Pool {
  const enableStrictSsl =
    sslMode === 'true' || (sslMode === 'auto' && shouldEnableSsl(databaseUrl));
  const enableNoVerifySsl = sslMode === 'no-verify';

  const pool = new Pool({
    connectionString: databaseUrl,
    ...(enableStrictSsl
      ? { ssl: { rejectUnauthorized: true } }
      : enableNoVerifySsl
        ? { ssl: { rejectUnauthorized: false } }
        : {}),
    max: options.max ?? 20,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 15_000,
    query_timeout: options.statementTimeoutMs ?? 30_000,
  });

  // Prevent unhandled pool errors when serverless Postgres (e.g. Neon) closes idle connections.
  pool.on('error', (err) => {
    console.warn('PostgreSQL idle client error:', err instanceof Error ? err.message : err);
  });

  return pool;
}
