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

/** Ensures PostgreSQL BIGINT fields (like 32-bit ARGB color integers) serialize as JSON numbers. */
function normalizeSyncRow(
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
  return row;
}

export class PostgresFinTrackStore implements FinTrackStore {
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

  async pushSyncBatch(userId: string, batch: SyncBatchPayload): Promise<void> {
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const order: SyncEntityTable[] = ['accounts', 'categories', 'budgets', 'goals', 'transactions'];
      for (const table of order) {
        for (const row of batch[table] ?? []) {
          await this.upsertWithClient(client, userId, table, row);
        }
      }
      for (const del of batch.deletes ?? []) {
        await this.deleteWithClient(client, userId, del.table, del.id, false);
      }
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
  }

  async pullSyncDelta(userId: string, sinceIso: string | null): Promise<SyncPullResult> {
    const fetchSince = async (table: SyncEntityTable) => {
      if (sinceIso) {
        const res = await this.pool.query(
          `SELECT * FROM ${table} WHERE user_id = $1 AND updated_at > $2 ORDER BY updated_at ASC`,
          [userId, sinceIso],
        );
        return res.rows.map((row) => normalizeSyncRow(table, row));
      }
      const res = await this.pool.query(
        `SELECT * FROM ${table} WHERE user_id = $1 ORDER BY updated_at ASC`,
        [userId],
      );
      return res.rows.map((row) => normalizeSyncRow(table, row));
    };

    const [accounts, categories, budgets, goals, transactions] = await Promise.all([
      fetchSince('accounts'),
      fetchSince('categories'),
      fetchSince('budgets'),
      fetchSince('goals'),
      fetchSince('transactions'),
    ]);

    return {
      serverTime: new Date().toISOString(),
      accounts,
      categories,
      budgets,
      goals,
      transactions,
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
    if (!SYNC_TABLE_SET.has(table)) throw new Error(`Unsupported table: ${table}`);
    const id = String(p.id ?? '');
    if (!id) throw new Error(`Missing id for ${table}`);
    const nowIso = new Date().toISOString();

    if (table === 'accounts') {
      const res = await client.query(
        `INSERT INTO accounts (id, user_id, name, type, balance, icon, color_value, notes, is_archived, is_deleted, is_synced, created_at, updated_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,TRUE,$11,$12)
         ON CONFLICT (id) DO UPDATE SET
           name = EXCLUDED.name,
           type = EXCLUDED.type,
           balance = EXCLUDED.balance,
           icon = EXCLUDED.icon,
           color_value = EXCLUDED.color_value,
           notes = EXCLUDED.notes,
           is_archived = EXCLUDED.is_archived,
           is_deleted = EXCLUDED.is_deleted,
           is_synced = TRUE,
           updated_at = EXCLUDED.updated_at
         WHERE accounts.user_id = $2
         RETURNING *`,
        [
          id,
          userId,
          p.name ?? 'Wallet',
          p.type ?? 'Cash',
          Number(p.balance ?? 0),
          p.icon ?? 'wallet',
          Number(p.color_value ?? 4149685),
          p.notes ?? null,
          Boolean(p.is_archived ?? false),
          Boolean(p.is_deleted ?? false),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      );
      return res.rows[0] ? normalizeSyncRow('accounts', res.rows[0]) : {};
    }

    if (table === 'categories') {
      const res = await client.query(
        `INSERT INTO categories (id, user_id, name, type, icon, color, "order", is_default, is_deleted, is_synced, sync_version, created_at, updated_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,TRUE,$10,$11,$12)
         ON CONFLICT (id) DO UPDATE SET
           name = EXCLUDED.name,
           type = EXCLUDED.type,
           icon = EXCLUDED.icon,
           color = EXCLUDED.color,
           "order" = EXCLUDED."order",
           is_deleted = EXCLUDED.is_deleted,
           is_synced = TRUE,
           sync_version = EXCLUDED.sync_version,
           updated_at = EXCLUDED.updated_at
         WHERE categories.user_id = $2
         RETURNING *`,
        [
          id,
          userId,
          p.name ?? 'Category',
          p.type ?? 'expense',
          p.icon ?? 'category',
          p.color ?? '#9E9E9E',
          Number(p.order ?? 0),
          Boolean(p.is_default ?? false),
          Boolean(p.is_deleted ?? false),
          Number(p.sync_version ?? 1),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      );
      return res.rows[0] ? normalizeSyncRow('categories', res.rows[0]) : {};
    }

    if (table === 'budgets') {
      const res = await client.query(
        `INSERT INTO budgets (
          id, user_id, title, description, budget_type, amount, currency, start_date, end_date,
          category_id, account_id, spent_amount, remaining_amount, progress, status,
          alert_threshold, rollover_enabled, carry_forward, deleted_at, is_deleted, sync_status, version, created_at, updated_at
        )
        VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,'synced',$21,$22,$23)
        ON CONFLICT (id) DO UPDATE SET
          title = EXCLUDED.title,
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
          updated_at = EXCLUDED.updated_at
        WHERE budgets.user_id = $2
        RETURNING *`,
        [
          id,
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
          Number(p.version ?? 1),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      );
      return res.rows[0] ? normalizeSyncRow('budgets', res.rows[0]) : {};
    }

    if (table === 'goals') {
      const res = await client.query(
        `INSERT INTO goals (
          id, user_id, title, description, target_amount, current_amount, currency,
          start_date, deadline, status, priority, category, color, icon,
          is_deleted, sync_status, version, created_at, updated_at
        )
        VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,'synced',$16,$17,$18)
        ON CONFLICT (id) DO UPDATE SET
          title = EXCLUDED.title,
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
          updated_at = EXCLUDED.updated_at
        WHERE goals.user_id = $2
        RETURNING *`,
        [
          id,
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
          Number(p.version ?? 1),
          p.created_at ?? nowIso,
          p.updated_at ?? nowIso,
        ],
      );
      return res.rows[0] ? normalizeSyncRow('goals', res.rows[0]) : {};
    }

    // transactions
    const res = await client.query(
      `INSERT INTO transactions (
        id, user_id, account_id, type, category_id, category, amount, title, description,
        currency, payment_method, receipt_url, transaction_date, transaction_time,
        is_deleted, is_synced, is_recurring, is_system, sync_version, created_at, updated_at
      )
      VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,TRUE,$16,$17,$18,$19,$20)
      ON CONFLICT (id) DO UPDATE SET
        account_id = EXCLUDED.account_id,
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
        updated_at = EXCLUDED.updated_at
      WHERE transactions.user_id = $2
      RETURNING *`,
      [
        id,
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
        Boolean(p.is_recurring ?? false),
        Boolean(p.is_system ?? false),
        Number(p.sync_version ?? 1),
        p.created_at ?? nowIso,
        p.updated_at ?? nowIso,
      ],
    );
    return res.rows[0] ?? {};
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
      await client.query(
        `UPDATE ${table} SET is_deleted = TRUE, updated_at = NOW() WHERE id = $1 AND user_id = $2`,
        [id, userId],
      );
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
    return {
      totalUsers: Number(row.total_users ?? 0),
      verifiedEmails: Number(row.verified_emails ?? 0),
      googleUsers: Number(row.google_users ?? 0),
      totalAccounts: Number(row.total_accounts ?? 0),
      totalTransactions: Number(row.total_transactions ?? 0),
      totalBudgets: Number(row.total_budgets ?? 0),
      totalGoals: Number(row.total_goals ?? 0),
    };
  }
}
