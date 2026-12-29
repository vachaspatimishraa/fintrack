import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';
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

interface PersistedSnapshot {
  users: UserRecord[];
  otps: OtpCodeRecord[];
  refreshTokens: RefreshTokenRecord[];
  tables: Record<SyncEntityTable, Record<string, Record<string, unknown>>>;
}

export class MemoryFinTrackStore implements FinTrackStore {
  private readonly users = new Map<string, UserRecord>();
  private readonly otps: OtpCodeRecord[] = [];
  private readonly refreshTokens = new Map<string, RefreshTokenRecord>();
  private readonly tables: Record<SyncEntityTable, Map<string, Record<string, unknown>>> = {
    accounts: new Map(),
    categories: new Map(),
    budgets: new Map(),
    goals: new Map(),
    transactions: new Map(),
  };
  private readonly snapshotPath: string | null;
  private writeChain: Promise<void> = Promise.resolve();
  private deferPersist = false;

  constructor(snapshotPath: string | null = null) {
    this.snapshotPath = snapshotPath ? path.resolve(snapshotPath) : null;
  }

  /** Opens a file-backed local store, hydrating existing snapshot data if present on disk. */
  static async open(snapshotPath: string): Promise<MemoryFinTrackStore> {
    const store = new MemoryFinTrackStore(snapshotPath);
    await store.loadFromDisk();
    return store;
  }

  private async loadFromDisk(): Promise<void> {
    if (!this.snapshotPath) return;
    try {
      const raw = await fs.readFile(this.snapshotPath, 'utf8');
      const data = JSON.parse(raw) as Partial<PersistedSnapshot>;
      for (const user of data.users ?? []) {
        this.users.set(user.id, user);
      }
      for (const otp of data.otps ?? []) {
        this.otps.push(otp);
      }
      for (const token of data.refreshTokens ?? []) {
        this.refreshTokens.set(token.id, token);
      }
      const tableNames: SyncEntityTable[] = [
        'accounts',
        'categories',
        'budgets',
        'goals',
        'transactions',
      ];
      for (const table of tableNames) {
        const entries = data.tables?.[table] ?? {};
        for (const [k, row] of Object.entries(entries)) {
          this.tables[table].set(k, row);
        }
      }
    } catch (err) {
      if ((err as NodeJS.ErrnoException).code !== 'ENOENT') {
        throw err;
      }
    }
  }

  private persist(): Promise<void> {
    if (!this.snapshotPath || this.deferPersist) return Promise.resolve();
    const snapshot: PersistedSnapshot = {
      users: Array.from(this.users.values()),
      otps: this.otps,
      refreshTokens: Array.from(this.refreshTokens.values()),
      tables: {
        accounts: Object.fromEntries(this.tables.accounts),
        categories: Object.fromEntries(this.tables.categories),
        budgets: Object.fromEntries(this.tables.budgets),
        goals: Object.fromEntries(this.tables.goals),
        transactions: Object.fromEntries(this.tables.transactions),
      },
    };
    const serialized = JSON.stringify(snapshot);
    const targetPath = this.snapshotPath;
    const tempPath = `${targetPath}.${process.pid}.tmp`;

    const nextWrite = this.writeChain
      .catch(() => undefined)
      .then(async () => {
        await fs.mkdir(path.dirname(targetPath), { recursive: true });
        await fs.writeFile(tempPath, serialized, 'utf8');
        await fs.rename(tempPath, targetPath);
      });
    this.writeChain = nextWrite;
    return nextWrite;
  }

  async findUserById(id: string): Promise<UserRecord | null> {
    return this.users.get(id) ?? null;
  }

  async findUserByEmail(email: string): Promise<UserRecord | null> {
    for (const u of this.users.values()) {
      if (u.email === email) return u;
    }
    return null;
  }

  async findUserByPhone(phone: string): Promise<UserRecord | null> {
    for (const u of this.users.values()) {
      if (u.phone === phone) return u;
    }
    return null;
  }

  async findUserByGoogleSub(googleSub: string): Promise<UserRecord | null> {
    for (const u of this.users.values()) {
      if (u.googleSub === googleSub) return u;
    }
    return null;
  }

  async createUser(input: CreateUserInput): Promise<UserRecord> {
    const now = new Date().toISOString();
    const user: UserRecord = {
      id: crypto.randomUUID(),
      email: input.email ?? null,
      phone: input.phone ?? null,
      passwordHash: input.passwordHash ?? null,
      googleSub: input.googleSub ?? null,
      displayName: input.displayName ?? 'FinTrack User',
      avatarUrl: input.avatarUrl ?? null,
      emailVerified: input.emailVerified ?? false,
      phoneVerified: input.phoneVerified ?? false,
      createdAt: now,
      updatedAt: now,
    };
    this.users.set(user.id, user);
    await this.persist();
    return user;
  }

  async updateUser(id: string, patch: UpdateUserInput): Promise<UserRecord | null> {
    const existing = this.users.get(id);
    if (!existing) return null;
    const updated: UserRecord = {
      ...existing,
      email: patch.email !== undefined ? patch.email : existing.email,
      phone: patch.phone !== undefined ? patch.phone : existing.phone,
      passwordHash: patch.passwordHash !== undefined ? patch.passwordHash : existing.passwordHash,
      googleSub: patch.googleSub !== undefined ? patch.googleSub : existing.googleSub,
      displayName: patch.displayName ?? existing.displayName,
      avatarUrl: patch.avatarUrl !== undefined ? patch.avatarUrl : existing.avatarUrl,
      emailVerified: patch.emailVerified ?? existing.emailVerified,
      phoneVerified: patch.phoneVerified ?? existing.phoneVerified,
      updatedAt: new Date().toISOString(),
    };
    this.users.set(id, updated);
    await this.persist();
    return updated;
  }

  async deleteUserCascade(id: string): Promise<void> {
    this.users.delete(id);
    for (const [tid, tok] of this.refreshTokens.entries()) {
      if (tok.userId === id) this.refreshTokens.delete(tid);
    }
    for (const table of Object.values(this.tables)) {
      for (const [rowKey, row] of table.entries()) {
        if (row.user_id === id) table.delete(rowKey);
      }
    }
    await this.persist();
  }

  async createOtp(input: CreateOtpInput): Promise<OtpCodeRecord> {
    const record: OtpCodeRecord = {
      id: crypto.randomUUID(),
      channel: input.channel,
      target: input.target,
      purpose: input.purpose,
      codeHash: input.codeHash,
      expiresAt: input.expiresAt.toISOString(),
      attempts: 0,
      consumedAt: null,
      createdAt: new Date().toISOString(),
    };
    this.otps.push(record);
    await this.persist();
    return record;
  }

  async findLatestActiveOtp(
    channel: OtpChannel,
    target: string,
    purpose: OtpPurpose,
  ): Promise<OtpCodeRecord | null> {
    for (let i = this.otps.length - 1; i >= 0; i--) {
      const otp = this.otps[i];
      if (
        otp.channel === channel &&
        otp.target === target &&
        otp.purpose === purpose &&
        otp.consumedAt === null
      ) {
        return otp;
      }
    }
    return null;
  }

  async incrementOtpAttempts(otpId: string): Promise<number> {
    const found = this.otps.find((o) => o.id === otpId);
    if (!found) return 0;
    found.attempts += 1;
    await this.persist();
    return found.attempts;
  }

  async markOtpConsumed(otpId: string): Promise<void> {
    const found = this.otps.find((o) => o.id === otpId);
    if (found) {
      found.consumedAt = new Date().toISOString();
      await this.persist();
    }
  }

  async createRefreshToken(
    userId: string,
    tokenHash: string,
    expiresAt: Date,
  ): Promise<RefreshTokenRecord> {
    const record: RefreshTokenRecord = {
      id: crypto.randomUUID(),
      userId,
      tokenHash,
      expiresAt: expiresAt.toISOString(),
      revokedAt: null,
      createdAt: new Date().toISOString(),
    };
    this.refreshTokens.set(record.id, record);
    await this.persist();
    return record;
  }

  async findRefreshTokenByHash(tokenHash: string): Promise<RefreshTokenRecord | null> {
    for (const tok of this.refreshTokens.values()) {
      if (tok.tokenHash === tokenHash) return tok;
    }
    return null;
  }

  async revokeRefreshTokenById(id: string): Promise<void> {
    const tok = this.refreshTokens.get(id);
    if (tok) {
      tok.revokedAt = new Date().toISOString();
      await this.persist();
    }
  }

  async deleteRefreshTokenById(id: string): Promise<void> {
    if (this.refreshTokens.delete(id)) {
      await this.persist();
    }
  }

  async revokeAllUserRefreshTokens(userId: string): Promise<void> {
    const now = new Date().toISOString();
    let changed = false;
    for (const tok of this.refreshTokens.values()) {
      if (tok.userId === userId && !tok.revokedAt) {
        tok.revokedAt = now;
        changed = true;
      }
    }
    if (changed) await this.persist();
  }

  async purgeExpiredAuthArtifacts(): Promise<{
    deletedOtps: number;
    deletedRefreshTokens: number;
  }> {
    const nowMs = Date.now();
    let deletedOtps = 0;
    for (let i = this.otps.length - 1; i >= 0; i--) {
      const otp = this.otps[i];
      if (Date.parse(otp.expiresAt) <= nowMs || otp.consumedAt !== null) {
        this.otps.splice(i, 1);
        deletedOtps++;
      }
    }
    let deletedRefreshTokens = 0;
    for (const [id, tok] of this.refreshTokens.entries()) {
      if (Date.parse(tok.expiresAt) <= nowMs || tok.revokedAt !== null) {
        this.refreshTokens.delete(id);
        deletedRefreshTokens++;
      }
    }
    if (deletedOtps > 0 || deletedRefreshTokens > 0) {
      await this.persist();
    }
    return { deletedOtps, deletedRefreshTokens };
  }

  async pushSyncBatch(userId: string, batch: SyncBatchPayload): Promise<void> {
    const order: SyncEntityTable[] = ['accounts', 'categories', 'budgets', 'goals', 'transactions'];
    this.deferPersist = true;
    try {
      for (const table of order) {
        for (const row of batch[table] ?? []) {
          await this.upsertTableRow(userId, table, row);
        }
      }
      for (const del of batch.deletes ?? []) {
        await this.deleteTableRow(userId, del.table, del.id, false);
      }
    } finally {
      this.deferPersist = false;
    }
    await this.persist();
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
    const pages = new Map<SyncEntityTable, Array<Record<string, unknown>>>();
    let boundary = Infinity;
    let last = -Infinity;

    const filterRows = (table: SyncEntityTable) => {
      const results: Array<Record<string, unknown>> = [];
      for (const row of this.tables[table].values()) {
        if (row.user_id !== userId) continue;
        if (!sinceIso || Date.parse(String(row.updated_at)) > Date.parse(sinceIso)) {
          results.push(row);
        }
      }
      results.sort((a, b) => Date.parse(String(a.updated_at)) - Date.parse(String(b.updated_at)));
      if (limit && results.length > limit) {
        const end = Date.parse(String(results[limit - 1].updated_at));
        if (Date.parse(String(results[results.length - 1].updated_at)) > end) boundary = Math.min(boundary, end);
      }
      pages.set(table, results);
    };
    for (const table of Object.keys(this.tables) as SyncEntityTable[]) filterRows(table);
    const page = (table: SyncEntityTable) => (pages.get(table) ?? []).filter(row => {
      const time = Date.parse(String(row.updated_at));
      if (time > boundary) return false;
      last = Math.max(last, time);
      return true;
    });
    const accounts = page('accounts');
    const categories = page('categories');
    const budgets = page('budgets');
    const goals = page('goals');
    const transactions = page('transactions');

    return {
      serverTime: new Date().toISOString(),
      accounts,
      categories,
      budgets,
      goals,
      transactions,
      ...(limit ? { hasMore: Number.isFinite(boundary), nextCursor: Number.isFinite(last) ? new Date(last).toISOString() : null } : {}),
    };
  }

  async listTable(userId: string, table: SyncEntityTable): Promise<Array<Record<string, unknown>>> {
    const out: Array<Record<string, unknown>> = [];
    for (const row of this.tables[table].values()) {
      if (row.user_id === userId) out.push(row);
    }
    return out;
  }

  async upsertTableRow(
    userId: string,
    table: SyncEntityTable,
    payload: Record<string, unknown>,
  ): Promise<Record<string, unknown>> {
    const id = String(payload.id ?? '');
    if (!id) throw new Error(`Missing id for ${table}`);
    const key = `${userId}:${id}`;
    const existing = this.tables[table].get(key);
    const incomingUpdated = String(payload.updated_at ?? new Date().toISOString());
    if (existing && String(existing.updated_at ?? '') > incomingUpdated) {
      return existing;
    }
    const stored: Record<string, unknown> = {
      ...payload,
      id,
      user_id: userId,
      updated_at: incomingUpdated,
      ...(table === 'budgets' || table === 'goals'
        ? { sync_status: 'synced' }
        : { is_synced: true }),
    };
    this.tables[table].set(key, stored);
    await this.persist();
    return stored;
  }

  async deleteTableRow(
    userId: string,
    table: SyncEntityTable,
    id: string,
    soft: boolean,
  ): Promise<void> {
    const key = `${userId}:${id}`;
    const existing = this.tables[table].get(key);
    if (!existing) return;
    if (soft) {
      const nowIso = new Date().toISOString();
      this.tables[table].set(key, {
        ...existing,
        is_deleted: true,
        updated_at: nowIso,
      });
      if (table === 'accounts') {
        for (const [txKey, tx] of this.tables.transactions.entries()) {
          if (tx.user_id === userId && tx.account_id === id && tx.is_deleted !== true) {
            this.tables.transactions.set(txKey, {
              ...tx,
              is_deleted: true,
              updated_at: nowIso,
            });
          }
        }
      }
    } else {
      this.tables[table].delete(key);
      if (table === 'accounts') {
        for (const [txKey, tx] of this.tables.transactions.entries()) {
          if (tx.user_id === userId && tx.account_id === id) {
            this.tables.transactions.delete(txKey);
          }
        }
      }
    }
    await this.persist();
  }

  private countTableRowsForUser(userId: string, table: SyncEntityTable): number {
    let count = 0;
    for (const row of this.tables[table].values()) {
      if (row.user_id === userId && row.is_deleted !== true) count++;
    }
    return count;
  }

  async listUsersForAdmin(options?: {
    search?: string;
    limit?: number;
    offset?: number;
  }): Promise<{ users: AdminUserSummary[]; total: number }> {
    const search = options?.search?.trim().toLowerCase() ?? '';
    const limit = Math.min(Math.max(options?.limit ?? 50, 1), 200);
    const offset = Math.max(options?.offset ?? 0, 0);

    const nowMs = Date.now();
    const filtered = Array.from(this.users.values())
      .filter((u) => {
        if (!search) return true;
        return (
          u.id.toLowerCase().includes(search) ||
          (u.email?.toLowerCase().includes(search) ?? false) ||
          (u.phone?.toLowerCase().includes(search) ?? false) ||
          u.displayName.toLowerCase().includes(search)
        );
      })
      .sort((a, b) => Date.parse(b.createdAt) - Date.parse(a.createdAt));

    const slice = filtered.slice(offset, offset + limit).map((u) => {
      let activeSessionsCount = 0;
      for (const token of this.refreshTokens.values()) {
        if (token.userId === u.id && !token.revokedAt && Date.parse(token.expiresAt) > nowMs) {
          activeSessionsCount++;
        }
      }
      return {
        id: u.id,
        email: u.email,
        phone: u.phone,
        displayName: u.displayName,
        avatarUrl: u.avatarUrl,
        emailVerified: u.emailVerified,
        phoneVerified: u.phoneVerified,
        hasPassword: Boolean(u.passwordHash),
        hasGoogle: Boolean(u.googleSub),
        createdAt: u.createdAt,
        updatedAt: u.updatedAt,
        accountsCount: this.countTableRowsForUser(u.id, 'accounts'),
        transactionsCount: this.countTableRowsForUser(u.id, 'transactions'),
        budgetsCount: this.countTableRowsForUser(u.id, 'budgets'),
        goalsCount: this.countTableRowsForUser(u.id, 'goals'),
        activeSessionsCount,
      };
    });

    return { users: slice, total: filtered.length };
  }

  async getAdminStats(): Promise<AdminStats> {
    let verifiedEmails = 0;
    let googleUsers = 0;
    for (const u of this.users.values()) {
      if (u.emailVerified) verifiedEmails++;
      if (u.googleSub) googleUsers++;
    }
    const countNonDeleted = (table: SyncEntityTable) => {
      let n = 0;
      for (const row of this.tables[table].values()) {
        if (row.is_deleted !== true) n++;
      }
      return n;
    };
    return {
      totalUsers: this.users.size,
      verifiedEmails,
      googleUsers,
      totalAccounts: countNonDeleted('accounts'),
      totalTransactions: countNonDeleted('transactions'),
      totalBudgets: countNonDeleted('budgets'),
      totalGoals: countNonDeleted('goals'),
    };
  }
}
