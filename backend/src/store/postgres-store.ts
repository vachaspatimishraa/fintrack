import type { Pool, PoolClient } from 'pg';
import type {
  CreateOtpInput,
  CreateUserInput,
  FinTrackStore,
  UpdateUserInput,
} from './data-store.js';
import type {
  AdminStats,
  AdminUserSummary,
  OtpChannel,
  OtpCodeRecord,
  OtpPurpose,
  RefreshTokenRecord,
  SyncBatchPayload,
  SyncEntityTable,
  SyncPullResult,
  UserRecord,
} from '../types/models.js';

function mapUser(row: Record<string, unknown>): UserRecord {
  return {
    id: String(row.id),
    email: (row.email as string | null) ?? null,
    phone: (row.phone as string | null) ?? null,
    passwordHash: (row.password_hash as string | null) ?? null,
    googleSub: (row.google_sub as string | null) ?? null,
    displayName: String(row.display_name ?? 'FinTrack User'),
    avatarUrl: (row.avatar_url as string | null) ?? null,
    emailVerified: Boolean(row.email_verified),
    phoneVerified: Boolean(row.phone_verified),
    createdAt: new Date(row.created_at as string | Date).toISOString(),
    updatedAt: new Date(row.updated_at as string | Date).toISOString(),
  };
}

function mapOtp(row: Record<string, unknown>): OtpCodeRecord {
  return {
    id: String(row.id),
    channel: row.channel as OtpChannel,
    target: String(row.target),
    purpose: row.purpose as OtpPurpose,
    codeHash: String(row.code_hash),
    expiresAt: new Date(row.expires_at as string | Date).toISOString(),
    attempts: Number(row.attempts ?? 0),
    consumedAt: row.consumed_at ? new Date(row.consumed_at as string | Date).toISOString() : null,
    createdAt: new Date(row.created_at as string | Date).toISOString(),
  };
}

function mapRefreshToken(row: Record<string, unknown>): RefreshTokenRecord {
  return {
    id: String(row.id),
    userId: String(row.user_id),
    tokenHash: String(row.token_hash),
    expiresAt: new Date(row.expires_at as string | Date).toISOString(),
    revokedAt: row.revoked_at ? new Date(row.revoked_at as string | Date).toISOString() : null,
    createdAt: new Date(row.created_at as string | Date).toISOString(),
  };
}

const SYNC_TABLE_SET = new Set<SyncEntityTable>([
  'accounts',
  'categories',
  'budgets',
  'goals',
  'transactions',
]);

/** Ensures PostgreSQL BIGINT fields serialize as JSON numbers and DATE/TIME columns serialize as plain strings. */
export function formatPgDateOnly(value: unknown): string | unknown {
  if (value instanceof Date) {
    const y = String(value.getFullYear()).padStart(4, '0');
    const m = String(value.getMonth() + 1).padStart(2, '0');
    const d = String(value.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }
  if (typeof value === 'string') {
    const trimmed = value.trim();
    const match = /^(\d{4}-\d{2}-\d{2})/.exec(trimmed);
    return match ? match[1] : trimmed;
  }
  return value;
}

export function formatPgTimeOnly(value: unknown): string | unknown {
  if (typeof value === 'string') {
    const trimmed = value.trim();
    const match = /^(\d{2}:\d{2}:\d{2})/.exec(trimmed);
    return match ? match[1] : trimmed;
  }
  return value;
}

export function normalizeSyncRow(
  table: SyncEntityTable,
  row: Record<string, unknown>,
): Record<string, unknown> {
  if (table === 'accounts') {
    return {
      ...row,
      balance: Number(row.balance ?? 0),
      color_value: Number(row.color_value ?? 4149685),
    };
  }
  if (table === 'transactions') {
    return {
      ...row,
      amount: Number(row.amount ?? 0),
      transaction_date: formatPgDateOnly(row.transaction_date),
      transaction_time: formatPgTimeOnly(row.transaction_time ?? '00:00:00'),
    };
  }
  return row;
}

export class PostgresFinTrackStore implements FinTrackStore {
  private adminStatsCache: { stats: AdminStats; expiresAtMs: number } | null = null;

  constructor(private readonly pool: Pool) {}

  async findUserById(id: string): Promise<UserRecord | null> {
    const res = await this.pool.query('SELECT * FROM users WHERE id = $1 LIMIT 1', [id]);
    return res.rows[0] ? mapUser(res.rows[0]) : null;
  }

  async findUserByEmail(email: string): Promise<UserRecord | null> {
    const res = await this.pool.query('SELECT * FROM users WHERE email = $1 LIMIT 1', [email]);
    return res.rows[0] ? mapUser(res.rows[0]) : null;
  }

  async findUserByPhone(phone: string): Promise<UserRecord | null> {
    const res = await this.pool.query('SELECT * FROM users WHERE phone = $1 LIMIT 1', [phone]);
    return res.rows[0] ? mapUser(res.rows[0]) : null;
  }

  async findUserByGoogleSub(googleSub: string): Promise<UserRecord | null> {
    const res = await this.pool.query('SELECT * FROM users WHERE google_sub = $1 LIMIT 1', [googleSub]);
    return res.rows[0] ? mapUser(res.rows[0]) : null;
  }

  async createUser(input: CreateUserInput): Promise<UserRecord> {
    const res = await this.pool.query(
      `INSERT INTO users (email, phone, password_hash, google_sub, display_name, avatar_url, email_verified, phone_verified)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
       RETURNING *`,
      [
        input.email ?? null,
        input.phone ?? null,
        input.passwordHash ?? null,
        input.googleSub ?? null,
        input.displayName ?? 'FinTrack User',
        input.avatarUrl ?? null,
        input.emailVerified ?? false,
        input.phoneVerified ?? false,
      ],
    );
    return mapUser(res.rows[0]);
  }

  async updateUser(id: string, patch: UpdateUserInput): Promise<UserRecord | null> {
    const existing = await this.findUserById(id);
    if (!existing) return null;
    const res = await this.pool.query(
      `UPDATE users
       SET email = $2,
           phone = $3,
           password_hash = $4,
           google_sub = $5,
           display_name = $6,
           avatar_url = $7,
           email_verified = $8,
           phone_verified = $9,
           updated_at = NOW()
       WHERE id = $1
       RETURNING *`,
      [
        id,
        patch.email !== undefined ? patch.email : existing.email,
        patch.phone !== undefined ? patch.phone : existing.phone,
        patch.passwordHash !== undefined ? patch.passwordHash : existing.passwordHash,
        patch.googleSub !== undefined ? patch.googleSub : existing.googleSub,
        patch.displayName ?? existing.displayName,
        patch.avatarUrl !== undefined ? patch.avatarUrl : existing.avatarUrl,
        patch.emailVerified ?? existing.emailVerified,
        patch.phoneVerified ?? existing.phoneVerified,
      ],
    );
    return res.rows[0] ? mapUser(res.rows[0]) : null;
  }

  async deleteUserCascade(id: string): Promise<void> {
    await this.pool.query('DELETE FROM users WHERE id = $1', [id]);
  }

  async createOtp(input: CreateOtpInput): Promise<OtpCodeRecord> {
    const res = await this.pool.query(
      `INSERT INTO otp_codes (channel, target, purpose, code_hash, expires_at)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING *`,
      [input.channel, input.target, input.purpose, input.codeHash, input.expiresAt.toISOString()],
    );
    return mapOtp(res.rows[0]);
  }

  async findLatestActiveOtp(
    channel: OtpChannel,
    target: string,
    purpose: OtpPurpose,
  ): Promise<OtpCodeRecord | null> {
    const res = await this.pool.query(
      `SELECT * FROM otp_codes
       WHERE channel = $1 AND target = $2 AND purpose = $3 AND consumed_at IS NULL
       ORDER BY created_at DESC
       LIMIT 1`,
      [channel, target, purpose],
    );
    return res.rows[0] ? mapOtp(res.rows[0]) : null;
  }

  async incrementOtpAttempts(otpId: string): Promise<number> {
    const res = await this.pool.query(
      'UPDATE otp_codes SET attempts = attempts + 1 WHERE id = $1 RETURNING attempts',
      [otpId],
    );
    return Number(res.rows[0]?.attempts ?? 0);
  }

  async markOtpConsumed(otpId: string): Promise<void> {
    await this.pool.query('UPDATE otp_codes SET consumed_at = NOW() WHERE id = $1', [otpId]);
  }

  async createRefreshToken(
    userId: string,
    tokenHash: string,
    expiresAt: Date,
  ): Promise<RefreshTokenRecord> {
    const res = await this.pool.query(
      `INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
       VALUES ($1, $2, $3)
       RETURNING *`,
      [userId, tokenHash, expiresAt.toISOString()],
    );
    return mapRefreshToken(res.rows[0]);
  }

  async findRefreshTokenByHash(tokenHash: string): Promise<RefreshTokenRecord | null> {
    const res = await this.pool.query('SELECT * FROM refresh_tokens WHERE token_hash = $1 LIMIT 1', [
      tokenHash,
    ]);
    return res.rows[0] ? mapRefreshToken(res.rows[0]) : null;
  }

  async revokeRefreshTokenById(id: string): Promise<void> {
    await this.pool.query('UPDATE refresh_tokens SET revoked_at = NOW() WHERE id = $1', [id]);
  }

  async deleteRefreshTokenById(id: string): Promise<void> {
    await this.pool.query('DELETE FROM refresh_tokens WHERE id = $1', [id]);
  }

  async revokeAllUserRefreshTokens(userId: string): Promise<void> {
    await this.pool.query(
      'UPDATE refresh_tokens SET revoked_at = NOW() WHERE user_id = $1 AND revoked_at IS NULL',
      [userId],
    );
  }

  async purgeExpiredAuthArtifacts(): Promise<{
    deletedOtps: number;
    deletedRefreshTokens: number;
  }> {
    const otpRes = await this.pool.query(
      `DELETE FROM otp_codes
       WHERE expires_at <= NOW()
          OR (consumed_at IS NOT NULL AND consumed_at <= NOW() - INTERVAL '1 day')`,
    );
    const tokRes = await this.pool.query(
      `DELETE FROM refresh_tokens
       WHERE expires_at <= NOW()
          OR (revoked_at IS NOT NULL AND revoked_at <= NOW() - INTERVAL '1 day')`,
    );
    return {
      deletedOtps: otpRes.rowCount ?? 0,
      deletedRefreshTokens: tokRes.rowCount ?? 0,
    };
  }

  async pushSyncBatch(userId: string, batch: SyncBatchPayload): Promise<void> {
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const order: SyncEntityTable[] = ['accounts', 'categories', 'budgets', 'goals', 'transactions'];
      for (const table of order) {
        const rows = batch[table];
        if (rows && rows.length > 0) {
          await this.upsertBatchWithClient(client, userId, table, rows);
        }
      }
      if (batch.deletes && batch.deletes.length > 0) {
        const groupedDeletes = new Map<SyncEntityTable, Set<string>>();
        for (const del of batch.deletes) {
          if (!SYNC_TABLE_SET.has(del.table)) throw new Error(`Unsupported table: ${del.table}`);
          let set = groupedDeletes.get(del.table);
          if (!set) {
            set = new Set<string>();
            groupedDeletes.set(del.table, set);
          }
          set.add(del.id);
        }
        for (const [table, ids] of groupedDeletes.entries()) {
          await client.query(
            `DELETE FROM ${table} WHERE user_id = $1 AND id = ANY($2::uuid[])`,
            [userId, Array.from(ids)],
          );
        }
      }
      await client.query('COMMIT');
      this.adminStatsCache = null;
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
  }

  async pullSyncDelta(
    userId: string,
    sinceIso: string | null,
    options?: { limit?: number },
  ): Promise<SyncPullResult> {
    const limit =
      typeof options?.limit === 'number' && Number.isFinite(options.limit) && options.limit > 0
        ? Math.min(Math.floor(options.limit), 5000)
        : null;
    // pg decodes timestamptz as a millisecond Date. Keep an exact sortable
    // cursor separately so sub-millisecond updates also make forward progress.
    const fetchSince = async (table: SyncEntityTable) => {
      const cursorColumn = limit
        ? `, to_char(updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') AS sync_cursor`
        : '';
      const ordered = `SELECT *${cursorColumn} FROM ${table} WHERE user_id = $1
        ${sinceIso ? 'AND updated_at > $2' : ''} ORDER BY updated_at ASC`;
      const res = await this.pool.query(
        limit ? `WITH page AS (${ordered} FETCH FIRST ${limit} ROWS WITH TIES)
          SELECT page.*, EXISTS (SELECT 1 FROM ${table} WHERE user_id = $1
            AND updated_at > (SELECT MAX(updated_at) FROM page)) AS more_rows
          FROM page ORDER BY updated_at` : ordered,
        sinceIso ? [userId, sinceIso] : [userId],
      );
      return res.rows;
    };

    const tables = Array.from(SYNC_TABLE_SET);
    const pages = await Promise.all(tables.map(fetchSince));
    const boundaries = limit
      ? pages.filter(rows => rows[0]?.more_rows).map(rows => String(rows[limit - 1].sync_cursor))
      : [];
    const boundary = boundaries.sort()[0];
    const hasMore = boundaries.length > 0;
    let maxUpdatedAt: string | null = null;
    const resultRows = (table: SyncEntityTable) => {
      const out = [];
      for (const row of pages[tables.indexOf(table)]) {
        if (!limit) {
          out.push(normalizeSyncRow(table, row));
          continue;
        }
        const { sync_cursor: cursor, more_rows: _more, ...data } = row;
        if (boundary && cursor > boundary) break;
        if (!maxUpdatedAt || cursor > maxUpdatedAt) maxUpdatedAt = cursor;
        out.push(normalizeSyncRow(table, data));
      }
      return out;
    };

    return {
      serverTime: new Date().toISOString(),
      accounts: resultRows('accounts'),
      categories: resultRows('categories'),
      budgets: resultRows('budgets'),
      goals: resultRows('goals'),
      transactions: resultRows('transactions'),
      ...(limit ? { hasMore, nextCursor: (maxUpdatedAt as string | null)?.replace(/(\.\d{3})000Z$/, '$1Z') ?? null } : {}),
    };
  }

  async listTable(userId: string, table: SyncEntityTable): Promise<Array<Record<string, unknown>>> {
    if (!SYNC_TABLE_SET.has(table)) throw new Error(`Unsupported table: ${table}`);
    const res = await this.pool.query(`SELECT * FROM ${table} WHERE user_id = $1`, [userId]);
    return res.rows.map((row) => normalizeSyncRow(table, row));
  }

  async upsertTableRow(
    userId: string,
    table: SyncEntityTable,
    payload: Record<string, unknown>,
  ): Promise<Record<string, unknown>> {
    const client = await this.pool.connect();
    try {
      return await this.upsertWithClient(client, userId, table, payload);
    } finally {
      client.release();
    }
  }

  async deleteTableRow(
    userId: string,
    table: SyncEntityTable,
    id: string,
    soft: boolean,
  ): Promise<void> {
    const client = await this.pool.connect();
    try {
      await this.deleteWithClient(client, userId, table, id, soft);
    } finally {
      client.release();
    }
  }

  private async upsertWithClient(
    client: PoolClient,
    userId: string,
    table: SyncEntityTable,
    p: Record<string, unknown>,
  ): Promise<Record<string, unknown>> {
    const rows = await this.upsertBatchWithClient(client, userId, table, [p]);
    return rows[0] ?? {};
  }

  private async upsertBatchWithClient(
    client: PoolClient,
    userId: string,
    table: SyncEntityTable,
    rawRows: Array<Record<string, unknown>>,
  ): Promise<Array<Record<string, unknown>>> {
    if (!SYNC_TABLE_SET.has(table)) throw new Error(`Unsupported table: ${table}`);
    if (rawRows.length === 0) return [];

    // Deduplicate by id within a batch so PostgreSQL ON CONFLICT DO UPDATE never hits the same row twice.
    const deduped = new Map<string, Record<string, unknown>>();
    for (const row of rawRows) {
      const id = String(row.id ?? '');
      if (!id) throw new Error(`Missing id for ${table}`);
      deduped.set(id, row);
    }

    const rows = Array.from(deduped.values());
    const nowIso = new Date().toISOString();
    const spec = getTableUpsertSpec(table);
    const chunkSize = 100;
    const out: Array<Record<string, unknown>> = [];

    for (let i = 0; i < rows.length; i += chunkSize) {
      const chunk = rows.slice(i, i + chunkSize);
      const params: unknown[] = [];
      const valueTuples: string[] = [];

      for (const row of chunk) {
        const values = spec.extractValues(userId, row, nowIso);
        const placeholders: string[] = [];
        for (const val of values) {
          if (val === SQL_LITERAL_TRUE) {
            placeholders.push('TRUE');
          } else if (val === SQL_LITERAL_SYNCED) {
            placeholders.push("'synced'");
          } else {
            params.push(val);
            placeholders.push(`$${params.length}`);
          }
        }
        valueTuples.push(`(${placeholders.join(',')})`);
      }

      const sql = `INSERT INTO ${table} (${spec.columns})
        VALUES ${valueTuples.join(',')}
        ON CONFLICT (id) DO UPDATE SET
          ${spec.updateSet}
        WHERE ${table}.user_id = EXCLUDED.user_id
        RETURNING *`;
      const res = await client.query(sql, params);
      for (const dbRow of res.rows) {
        out.push(normalizeSyncRow(table, dbRow));
      }
    }

    return out;
  }

  private async deleteWithClient(
    client: PoolClient,
    userId: string,
    table: SyncEntityTable,
    id: string,
    soft: boolean,
  ): Promise<void> {
    if (!SYNC_TABLE_SET.has(table)) throw new Error(`Unsupported table: ${table}`);
    if (soft) {
      await client.query('BEGIN');
      try {
        await client.query(
          `UPDATE ${table} SET is_deleted = TRUE, updated_at = NOW() WHERE id = $1 AND user_id = $2`,
          [id, userId],
        );
        if (table === 'accounts') {
          await client.query(
            `UPDATE transactions SET is_deleted = TRUE, updated_at = NOW() WHERE account_id = $1 AND user_id = $2`,
            [id, userId],
          );
        }
        await client.query('COMMIT');
      } catch (err) {
        await client.query('ROLLBACK');
        throw err;
      }
    } else {
      await client.query(`DELETE FROM ${table} WHERE id = $1 AND user_id = $2`, [id, userId]);
    }
  }

  async listUsersForAdmin(options?: {
    search?: string;
    limit?: number;
    offset?: number;
  }): Promise<{ users: AdminUserSummary[]; total: number }> {
    const search = options?.search?.trim() ?? '';
    const limit = Math.min(Math.max(options?.limit ?? 50, 1), 200);
    const offset = Math.max(options?.offset ?? 0, 0);

    const hasSearch = search.length > 0;
    const like = `%${search}%`;

    const countRes = await this.pool.query(
      hasSearch
        ? `SELECT COUNT(*)::int AS total FROM users
           WHERE id::text ILIKE $1 OR COALESCE(email, '') ILIKE $1 OR COALESCE(phone, '') ILIKE $1 OR display_name ILIKE $1`
        : `SELECT COUNT(*)::int AS total FROM users`,
      hasSearch ? [like] : [],
    );
    const total = Number(countRes.rows[0]?.total ?? 0);

    const params: unknown[] = hasSearch ? [like, limit, offset] : [limit, offset];
    const whereClause = hasSearch
      ? `WHERE u.id::text ILIKE $1 OR COALESCE(u.email, '') ILIKE $1 OR COALESCE(u.phone, '') ILIKE $1 OR u.display_name ILIKE $1`
      : '';
    const limitIdx = hasSearch ? '$2' : '$1';
    const offsetIdx = hasSearch ? '$3' : '$2';

    const res = await this.pool.query(
      `SELECT u.id, u.email, u.phone, u.display_name, u.avatar_url,
              u.email_verified, u.phone_verified,
              (u.password_hash IS NOT NULL) AS has_password,
              (u.google_sub IS NOT NULL) AS has_google,
              u.created_at, u.updated_at,
              (SELECT COUNT(*)::int FROM accounts a WHERE a.user_id = u.id AND a.is_deleted = FALSE) AS accounts_count,
              (SELECT COUNT(*)::int FROM transactions t WHERE t.user_id = u.id AND t.is_deleted = FALSE) AS transactions_count,
              (SELECT COUNT(*)::int FROM budgets b WHERE b.user_id = u.id AND b.is_deleted = FALSE) AS budgets_count,
              (SELECT COUNT(*)::int FROM goals g WHERE g.user_id = u.id AND g.is_deleted = FALSE) AS goals_count,
              (SELECT COUNT(*)::int FROM refresh_tokens r WHERE r.user_id = u.id AND r.revoked_at IS NULL AND r.expires_at > NOW()) AS active_sessions_count
       FROM users u
       ${whereClause}
       ORDER BY u.created_at DESC
       LIMIT ${limitIdx} OFFSET ${offsetIdx}`,
      params,
    );

    const users: AdminUserSummary[] = res.rows.map((row) => ({
      id: String(row.id),
      email: (row.email as string | null) ?? null,
      phone: (row.phone as string | null) ?? null,
      displayName: String(row.display_name ?? 'FinTrack User'),
      avatarUrl: (row.avatar_url as string | null) ?? null,
      emailVerified: Boolean(row.email_verified),
      phoneVerified: Boolean(row.phone_verified),
      hasPassword: Boolean(row.has_password),
      hasGoogle: Boolean(row.has_google),
      createdAt: new Date(row.created_at as string | Date).toISOString(),
      updatedAt: new Date(row.updated_at as string | Date).toISOString(),
      accountsCount: Number(row.accounts_count ?? 0),
      transactionsCount: Number(row.transactions_count ?? 0),
      budgetsCount: Number(row.budgets_count ?? 0),
      goalsCount: Number(row.goals_count ?? 0),
      activeSessionsCount: Number(row.active_sessions_count ?? 0),
    }));

    return { users, total };
  }

  async getAdminStats(): Promise<AdminStats> {
    if (this.adminStatsCache && this.adminStatsCache.expiresAtMs > Date.now()) {
      return this.adminStatsCache.stats;
    }

    // Use pg_class.reltuples to detect large scale (>= 50k users) and avoid expensive full-table scans.
    const approxRes = await this.pool.query(
      `SELECT relname, GREATEST(reltuples, 0)::bigint AS approx_rows
       FROM pg_class
       WHERE relname IN ('users', 'accounts', 'transactions', 'budgets', 'goals')
         AND relnamespace = 'public'::regnamespace`,
    );
    const approxMap = new Map<string, number>();
    for (const r of approxRes.rows) {
      approxMap.set(String(r.relname), Number(r.approx_rows ?? 0));
    }
    const approxUsers = approxMap.get('users') ?? 0;

    let stats: AdminStats;
    if (approxUsers >= 50_000) {
      stats = {
        totalUsers: approxUsers,
        verifiedEmails: approxUsers,
        googleUsers: 0,
        totalAccounts: approxMap.get('accounts') ?? 0,
        totalTransactions: approxMap.get('transactions') ?? 0,
        totalBudgets: approxMap.get('budgets') ?? 0,
        totalGoals: approxMap.get('goals') ?? 0,
      };
    } else {
      const res = await this.pool.query(`
        SELECT
          (SELECT COUNT(*)::int FROM users) AS total_users,
          (SELECT COUNT(*)::int FROM users WHERE email_verified = TRUE) AS verified_emails,
          (SELECT COUNT(*)::int FROM users WHERE google_sub IS NOT NULL) AS google_users,
          (SELECT COUNT(*)::int FROM accounts WHERE is_deleted = FALSE) AS total_accounts,
          (SELECT COUNT(*)::int FROM transactions WHERE is_deleted = FALSE) AS total_transactions,
          (SELECT COUNT(*)::int FROM budgets WHERE is_deleted = FALSE) AS total_budgets,
          (SELECT COUNT(*)::int FROM goals WHERE is_deleted = FALSE) AS total_goals
      `);
      const row = res.rows[0] ?? {};
      stats = {
        totalUsers: Number(row.total_users ?? 0),
        verifiedEmails: Number(row.verified_emails ?? 0),
        googleUsers: Number(row.google_users ?? 0),
        totalAccounts: Number(row.total_accounts ?? 0),
        totalTransactions: Number(row.total_transactions ?? 0),
        totalBudgets: Number(row.total_budgets ?? 0),
        totalGoals: Number(row.total_goals ?? 0),
      };
    }

    if (stats.totalUsers >= 1000) {
      this.adminStatsCache = { stats, expiresAtMs: Date.now() + 15_000 };
    }
    return stats;
  }
}

const SQL_LITERAL_TRUE = Symbol('SQL_LITERAL_TRUE');
const SQL_LITERAL_SYNCED = Symbol('SQL_LITERAL_SYNCED');

interface TableUpsertSpec {
  columns: string;
  updateSet: string;
  extractValues: (userId: string, p: Record<string, unknown>, nowIso: string) => unknown[];
}

function getTableUpsertSpec(table: SyncEntityTable): TableUpsertSpec {
  switch (table) {
    case 'accounts':
      return {
        columns:
          'id, user_id, name, type, balance, icon, color_value, notes, is_archived, is_deleted, is_synced, created_at, updated_at',
        updateSet: `name = EXCLUDED.name,
          type = EXCLUDED.type,
          balance = EXCLUDED.balance,
          icon = EXCLUDED.icon,
          color_value = EXCLUDED.color_value,
          notes = EXCLUDED.notes,
          is_archived = EXCLUDED.is_archived,
          is_deleted = EXCLUDED.is_deleted,
          is_synced = TRUE,
          updated_at = EXCLUDED.updated_at`,
        extractValues: (userId, p, nowIso) => [
          String(p.id),
          userId,
          p.name ?? 'Wallet',
          p.type ?? 'Cash',
          Number(p.balance ?? 0),
          p.icon ?? 'wallet',
          Number(p.color_value ?? 4149685),
          p.notes ?? null,
          Boolean(p.is_archived ?? false),
          Boolean(p.is_deleted ?? false),
          SQL_LITERAL_TRUE,
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      };
    case 'categories':
      return {
        columns:
          'id, user_id, name, type, icon, color, "order", is_default, is_deleted, is_synced, sync_version, created_at, updated_at',
        updateSet: `name = EXCLUDED.name,
          type = EXCLUDED.type,
          icon = EXCLUDED.icon,
          color = EXCLUDED.color,
          "order" = EXCLUDED."order",
          is_deleted = EXCLUDED.is_deleted,
          is_synced = TRUE,
          sync_version = EXCLUDED.sync_version,
          updated_at = EXCLUDED.updated_at`,
        extractValues: (userId, p, nowIso) => [
          String(p.id),
          userId,
          p.name ?? 'Category',
          p.type ?? 'expense',
          p.icon ?? 'category',
          p.color ?? '#9E9E9E',
          Number(p.order ?? 0),
          Boolean(p.is_default ?? false),
          Boolean(p.is_deleted ?? false),
          SQL_LITERAL_TRUE,
          Number(p.sync_version ?? 1),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      };
    case 'budgets':
      return {
        columns: `id, user_id, title, description, budget_type, amount, currency, start_date, end_date,
          category_id, account_id, spent_amount, remaining_amount, progress, status,
          alert_threshold, rollover_enabled, carry_forward, deleted_at, is_deleted, sync_status, version, created_at, updated_at`,
        updateSet: `title = EXCLUDED.title,
          description = EXCLUDED.description,
          budget_type = EXCLUDED.budget_type,
          amount = EXCLUDED.amount,
          currency = EXCLUDED.currency,
          start_date = EXCLUDED.start_date,
          end_date = EXCLUDED.end_date,
          category_id = EXCLUDED.category_id,
          account_id = EXCLUDED.account_id,
          spent_amount = EXCLUDED.spent_amount,
          remaining_amount = EXCLUDED.remaining_amount,
          progress = EXCLUDED.progress,
          status = EXCLUDED.status,
          alert_threshold = EXCLUDED.alert_threshold,
          rollover_enabled = EXCLUDED.rollover_enabled,
          carry_forward = EXCLUDED.carry_forward,
          deleted_at = EXCLUDED.deleted_at,
          is_deleted = EXCLUDED.is_deleted,
          sync_status = 'synced',
          version = EXCLUDED.version,
          updated_at = EXCLUDED.updated_at`,
        extractValues: (userId, p, nowIso) => [
          String(p.id),
          userId,
          p.title ?? 'Budget',
          p.description ?? null,
          p.budget_type ?? 'overall',
          Number(p.amount ?? 0),
          p.currency ?? 'INR',
          p.start_date ?? nowIso,
          p.end_date ?? nowIso,
          p.category_id ?? null,
          p.account_id ?? null,
          Number(p.spent_amount ?? 0),
          Number(p.remaining_amount ?? 0),
          Number(p.progress ?? 0),
          p.status ?? 'active',
          Number(p.alert_threshold ?? 80),
          Boolean(p.rollover_enabled ?? false),
          Number(p.carry_forward ?? 0),
          p.deleted_at ?? null,
          Boolean(p.is_deleted ?? false),
          SQL_LITERAL_SYNCED,
          Number(p.version ?? 1),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      };
    case 'goals':
      return {
        columns: `id, user_id, title, description, target_amount, current_amount, currency,
          start_date, deadline, status, priority, category, color, icon,
          is_deleted, sync_status, version, created_at, updated_at`,
        updateSet: `title = EXCLUDED.title,
          description = EXCLUDED.description,
          target_amount = EXCLUDED.target_amount,
          current_amount = EXCLUDED.current_amount,
          currency = EXCLUDED.currency,
          start_date = EXCLUDED.start_date,
          deadline = EXCLUDED.deadline,
          status = EXCLUDED.status,
          priority = EXCLUDED.priority,
          category = EXCLUDED.category,
          color = EXCLUDED.color,
          icon = EXCLUDED.icon,
          is_deleted = EXCLUDED.is_deleted,
          sync_status = 'synced',
          version = EXCLUDED.version,
          updated_at = EXCLUDED.updated_at`,
        extractValues: (userId, p, nowIso) => [
          String(p.id),
          userId,
          p.title ?? 'Goal',
          p.description ?? null,
          Number(p.target_amount ?? 0),
          Number(p.current_amount ?? 0),
          p.currency ?? 'INR',
          p.start_date ?? nowIso,
          p.deadline ?? nowIso,
          p.status ?? 'active',
          Number(p.priority ?? 3),
          p.category ?? '',
          p.color ?? null,
          p.icon ?? null,
          Boolean(p.is_deleted ?? false),
          SQL_LITERAL_SYNCED,
          Number(p.version ?? 1),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      };
    case 'transactions':
      return {
        columns: `id, user_id, account_id, type, category_id, category, amount, title, description,
          currency, payment_method, receipt_url, transaction_date, transaction_time,
          is_deleted, is_synced, is_recurring, is_system, sync_version, created_at, updated_at`,
        updateSet: `account_id = EXCLUDED.account_id,
          type = EXCLUDED.type,
          category_id = EXCLUDED.category_id,
          category = EXCLUDED.category,
          amount = EXCLUDED.amount,
          title = EXCLUDED.title,
          description = EXCLUDED.description,
          currency = EXCLUDED.currency,
          payment_method = EXCLUDED.payment_method,
          receipt_url = EXCLUDED.receipt_url,
          transaction_date = EXCLUDED.transaction_date,
          transaction_time = EXCLUDED.transaction_time,
          is_deleted = EXCLUDED.is_deleted,
          is_synced = TRUE,
          is_recurring = EXCLUDED.is_recurring,
          is_system = EXCLUDED.is_system,
          sync_version = EXCLUDED.sync_version,
          updated_at = EXCLUDED.updated_at`,
        extractValues: (userId, p, nowIso) => [
          String(p.id),
          userId,
          p.account_id,
          p.type ?? 'expense',
          p.category_id ?? '',
          p.category ?? '',
          Number(p.amount ?? 0),
          p.title ?? '',
          p.description ?? '',
          p.currency ?? 'INR',
          p.payment_method ?? 'Cash',
          p.receipt_url ?? null,
          p.transaction_date,
          p.transaction_time ?? '00:00:00',
          Boolean(p.is_deleted ?? false),
          SQL_LITERAL_TRUE,
          Boolean(p.is_recurring ?? false),
          Boolean(p.is_system ?? false),
          Number(p.sync_version ?? 1),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      };
  }
}
