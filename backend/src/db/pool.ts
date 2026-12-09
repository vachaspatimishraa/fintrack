import pg from 'pg';

const { Pool } = pg;

export type DatabaseSslMode = 'auto' | 'true' | 'false';

const LOCAL_PG_HOSTS = new Set(['localhost', '127.0.0.1', '::1', 'postgres', 'db']);

function shouldEnableAutoSsl(databaseUrl: string): boolean {
  try {
    const parsed = new URL(databaseUrl);
    if (LOCAL_PG_HOSTS.has(parsed.hostname.toLowerCase())) {
      return false;
    }
    const sslMode = parsed.searchParams.get('sslmode')?.toLowerCase();
    // Let pg honor explicit verify-full / verify-ca certificates when requested.
    if (sslMode === 'verify-full' || sslMode === 'verify-ca' || sslMode === 'disable') {
      return false;
    }
    return true;
  } catch {
    return false;
  }
}

/** Creates a pg.Pool tuned for both local Postgres and serverless Neon connections. */
export function createPgPool(
  databaseUrl: string,
  sslMode: DatabaseSslMode = 'auto',
): pg.Pool {
  const enablePermissiveSsl =
    sslMode === 'true' || (sslMode === 'auto' && shouldEnableAutoSsl(databaseUrl));

  const pool = new Pool({
    connectionString: databaseUrl,
    ...(enablePermissiveSsl ? { ssl: { rejectUnauthorized: false } } : {}),
    max: 10,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 15_000,
  });

  // Prevent unhandled pool errors when serverless Postgres (e.g. Neon) closes idle connections.
  pool.on('error', (err) => {
    console.warn('PostgreSQL idle client error:', err instanceof Error ? err.message : err);
  });

  return pool;
}
