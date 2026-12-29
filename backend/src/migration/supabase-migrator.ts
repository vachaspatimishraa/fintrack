import type { ReceiptStorageService } from '../services/receipt-storage.js';
import { RECEIPT_KEY_SCHEME } from '../services/receipt-storage.js';
import type { SyncEntityTable } from '../types/models.js';
import { normalizeEmail, normalizePhone } from '../utils/crypto.js';

export interface SqlQueryExecutor {
  query<T extends Record<string, unknown> = Record<string, unknown>>(
    sql: string,
    params?: unknown[],
  ): Promise<{ rows: T[] }>;
}

export interface SupabaseReceiptObject {
  key: string;
  contentType: string;
  bytes: Buffer;
}

export interface SupabaseStorageReader {
  listReceiptKeys(): Promise<string[]>;
  downloadReceipt(key: string): Promise<SupabaseReceiptObject>;
}

export interface TableMigrationStats {
  table: SyncEntityTable;
  presentInSource: boolean;
  sourceCount: number;
  migratedCount: number;
  skippedOrphans: number;
  targetCount: number;
}

export interface MigrationReport {
  dryRun: boolean;
  users: {
    sourceCount: number;
    migratedCount: number;
    skippedAnonymous: number;
    legacyPasswordUsersRequiringReset: number;
    targetCount: number;
  };
  tables: TableMigrationStats[];
  receipts: {
    objectsListed: number;
    objectsCopied: number;
    transactionUrlsRewritten: number;
    missingOrFailedKeys: string[];
  };
  orphanChecks: {
    transactionsWithoutUser: number;
    transactionsWithoutAccount: number;
  };
}

interface MigratedUserRow {
  id: string;
  email: string | null;
  phone: string | null;
  googleSub: string | null;
  displayName: string;
  avatarUrl: string | null;
  emailVerified: boolean;
  phoneVerified: boolean;
  createdAt: string;
  updatedAt: string;
}

const SYNC_TABLES_ORDERED: SyncEntityTable[] = [
  'accounts',
  'categories',
  'budgets',
  'goals',
  'transactions',
];

function asTrimmedOrNull(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function asIsoString(value: unknown, fallbackIso: string): string {
  if (value instanceof Date && !Number.isNaN(value.getTime())) {
    return value.toISOString();
  }
  if (typeof value === 'string' && value.trim() && !Number.isNaN(Date.parse(value))) {
    return new Date(value).toISOString();
  }
  return fallbackIso;
}

function asNullableIsoString(value: unknown): string | null {
  if (value === null || value === undefined) return null;
  if (value instanceof Date && !Number.isNaN(value.getTime())) {
    return value.toISOString();
  }
  if (typeof value === 'string' && value.trim() && !Number.isNaN(Date.parse(value))) {
    return new Date(value).toISOString();
  }
  return null;
}

function asDateOnly(value: unknown, fallbackIso: string): string {
  if (typeof value === 'string' && /^\d{4}-\d{2}-\d{2}/.test(value.trim())) {
    return value.trim().slice(0, 10);
  }
  if (value instanceof Date && !Number.isNaN(value.getTime())) {
    const year = value.getFullYear();
    const month = String(value.getMonth() + 1).padStart(2, '0');
    const day = String(value.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
  }
  return asIsoString(value, fallbackIso).slice(0, 10);
}

function asTimeOnly(value: unknown): string {
  if (typeof value === 'string' && /^\d{2}:\d{2}(:\d{2})?/.test(value.trim())) {
    const trimmed = value.trim();
    return trimmed.length === 5 ? `${trimmed}:00` : trimmed.slice(0, 8);
  }
  return '00:00:00';
}

function normalizeNullablePhone(raw: unknown): string | null {
  const str = asTrimmedOrNull(raw);
  if (!str) return null;
  try {
    return normalizePhone(str);
  } catch {
    return null;
  }
}

function parseMeta(raw: unknown): Record<string, unknown> {
  if (raw && typeof raw === 'object' && !Array.isArray(raw)) {
    return raw as Record<string, unknown>;
  }
  if (typeof raw === 'string') {
    try {
      const parsed = JSON.parse(raw);
      if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
        return parsed as Record<string, unknown>;
      }
    } catch {
      return {};
    }
  }
  return {};
}

interface StorageListItem {
  name?: string;
  id?: string | null;
}

/** Reads objects from Supabase Storage's `receipts` bucket using the service-role key. */
export class HttpSupabaseStorageReader implements SupabaseStorageReader {
  private readonly baseUrl: string;
  private readonly serviceRoleKey: string;
  private readonly bucket: string;

  constructor(supabaseUrl: string, serviceRoleKey: string, bucket = 'receipts') {
    this.baseUrl = supabaseUrl.replace(/\/+$/, '');
    this.serviceRoleKey = serviceRoleKey;
    this.bucket = bucket;
  }

  async listReceiptKeys(): Promise<string[]> {
    const keys: string[] = [];
    await this.collectPrefix('', keys);
    return keys;
  }

  private async collectPrefix(prefix: string, out: string[]): Promise<void> {
    let offset = 0;
    const limit = 100;

    while (true) {
      const response = await fetch(
        `${this.baseUrl}/storage/v1/object/list/${encodeURIComponent(this.bucket)}`,
        {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${this.serviceRoleKey}`,
            apikey: this.serviceRoleKey,
          },
          body: JSON.stringify({
            prefix,
            limit,
            offset,
            sortBy: { column: 'name', order: 'asc' },
          }),
        },
      );

      if (!response.ok) {
        if (response.status === 404) return;
        throw new Error(`Supabase storage list failed (${response.status}).`);
      }

      const items = (await response.json()) as StorageListItem[];
      if (!Array.isArray(items) || items.length === 0) break;

      for (const item of items) {
        const name = item.name?.trim();
        if (!name || name === '.emptyFolderPlaceholder') continue;
        const fullPath = prefix ? `${prefix}${name}` : name;
        if (item.id === null || item.id === undefined) {
          await this.collectPrefix(`${fullPath}/`, out);
        } else {
          out.push(fullPath);
        }
      }

      if (items.length < limit) break;
      offset += limit;
    }
  }

  async downloadReceipt(key: string): Promise<SupabaseReceiptObject> {
    const encodedPath = key
      .split('/')
      .map((seg) => encodeURIComponent(seg))
      .join('/');
    const response = await fetch(
      `${this.baseUrl}/storage/v1/object/authenticated/${encodeURIComponent(this.bucket)}/${encodedPath}`,
      {
        headers: {
          Authorization: `Bearer ${this.serviceRoleKey}`,
          apikey: this.serviceRoleKey,
        },
      },
    );

    if (!response.ok) {
      throw new Error(`Supabase storage download failed for object (${response.status}).`);
    }

    const arrayBuffer = await response.arrayBuffer();
    const contentType =
      response.headers.get('content-type') ||
      (key.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');

    return {
      key,
      contentType,
      bytes: Buffer.from(arrayBuffer),
    };
  }
}

async function getSchemaColumns(
  db: SqlQueryExecutor,
  schema: string,
): Promise<Map<string, Set<string>>> {
  const res = await db.query<{ table_name: string; column_name: string }>(
    `SELECT table_name, column_name
     FROM information_schema.columns
     WHERE table_schema = $1`,
    [schema],
  );
  const map = new Map<string, Set<string>>();
  for (const row of res.rows) {
    const table = String(row.table_name);
    let cols = map.get(table);
    if (!cols) {
      cols = new Set<string>();
      map.set(table, cols);
    }
    cols.add(String(row.column_name));
  }
  return map;
}

async function loadSourceUsers(
  source: SqlQueryExecutor,
  authColumns: Map<string, Set<string>>,
): Promise<{
  users: MigratedUserRow[];
  sourceCount: number;
  skippedAnonymous: number;
  legacyPasswordUsersRequiringReset: number;
}> {
  const userCols = authColumns.get('users');
  if (!userCols) {
    return { users: [], sourceCount: 0, skippedAnonymous: 0, legacyPasswordUsersRequiringReset: 0 };
  }

  const selectCols = [
    'id',
    'email',
    'phone',
    userCols.has('encrypted_password') ? 'encrypted_password' : 'NULL::text AS encrypted_password',
    userCols.has('email_confirmed_at') ? 'email_confirmed_at' : 'NULL::timestamptz AS email_confirmed_at',
    userCols.has('phone_confirmed_at') ? 'phone_confirmed_at' : 'NULL::timestamptz AS phone_confirmed_at',
    userCols.has('raw_user_meta_data') ? 'raw_user_meta_data' : 'NULL::jsonb AS raw_user_meta_data',
    userCols.has('raw_app_meta_data') ? 'raw_app_meta_data' : 'NULL::jsonb AS raw_app_meta_data',
    userCols.has('is_anonymous') ? 'is_anonymous' : 'FALSE AS is_anonymous',
    'created_at',
    userCols.has('updated_at') ? 'updated_at' : 'created_at AS updated_at',
  ];
  const whereDeleted = userCols.has('deleted_at') ? 'WHERE deleted_at IS NULL' : '';
  const userRes = await source.query<Record<string, unknown>>(
    `SELECT ${selectCols.join(', ')} FROM auth.users ${whereDeleted} ORDER BY created_at ASC`,
  );

  const googleSubByUser = new Map<string, string>();
  if (authColumns.has('identities')) {
    const idRes = await source.query<Record<string, unknown>>(
      `SELECT user_id, provider_id, identity_data
       FROM auth.identities
       WHERE provider = 'google'`,
    );
    for (const row of idRes.rows) {
      const userId = String(row.user_id);
      const idData = parseMeta(row.identity_data);
      const sub = asTrimmedOrNull(idData.sub) ?? asTrimmedOrNull(row.provider_id);
      if (sub) googleSubByUser.set(userId, sub);
    }
  }

  const nowIso = new Date().toISOString();
  const seenEmails = new Set<string>();
  const seenPhones = new Set<string>();
  const seenSubs = new Set<string>();
  const migrated: MigratedUserRow[] = [];
  let skippedAnonymous = 0;
  let legacyPasswordUsersRequiringReset = 0;

  for (const row of userRes.rows) {
    const id = String(row.id);
    const meta = parseMeta(row.raw_user_meta_data);
    const appMeta = parseMeta(row.raw_app_meta_data);

    const rawEmail = asTrimmedOrNull(row.email);
    const emailCandidate = rawEmail ? normalizeEmail(rawEmail) : null;
    const phoneCandidate = normalizeNullablePhone(row.phone);

    let googleSub = googleSubByUser.get(id) ?? null;
    if (!googleSub && appMeta.provider === 'google') {
      googleSub = asTrimmedOrNull(meta.provider_id) ?? asTrimmedOrNull(meta.sub);
    }

    const email = emailCandidate && !seenEmails.has(emailCandidate) ? emailCandidate : null;
    const phone = phoneCandidate && !seenPhones.has(phoneCandidate) ? phoneCandidate : null;
    const uniqueSub = googleSub && !seenSubs.has(googleSub) ? googleSub : null;

    if (!email && !phone && !uniqueSub) {
      skippedAnonymous += 1;
      continue;
    }

    if (email) seenEmails.add(email);
    if (phone) seenPhones.add(phone);
    if (uniqueSub) seenSubs.add(uniqueSub);

    const hasLegacyPassword = Boolean(asTrimmedOrNull(row.encrypted_password));
    if (hasLegacyPassword && !uniqueSub) {
      legacyPasswordUsersRequiringReset += 1;
    }

    const displayName =
      asTrimmedOrNull(meta.full_name) ??
      asTrimmedOrNull(meta.name) ??
      asTrimmedOrNull(meta.display_name) ??
      (email ? email.split('@')[0] : 'FinTrack User');

    const avatarUrl =
      asTrimmedOrNull(meta.avatar_url) ?? asTrimmedOrNull(meta.picture) ?? null;

    migrated.push({
      id,
      email,
      phone,
      googleSub: uniqueSub,
      displayName,
      avatarUrl,
      emailVerified: Boolean(row.email_confirmed_at),
      phoneVerified: Boolean(row.phone_confirmed_at),
      createdAt: asIsoString(row.created_at, nowIso),
      updatedAt: asIsoString(row.updated_at, nowIso),
    });
  }

  return {
    users: migrated,
    sourceCount: userRes.rows.length,
    skippedAnonymous,
    legacyPasswordUsersRequiringReset,
  };
}

async function upsertMigratedUsers(target: SqlQueryExecutor, users: MigratedUserRow[]): Promise<void> {
  for (const user of users) {
    await target.query(
      `INSERT INTO users (
         id, email, phone, google_sub, display_name, avatar_url,
         email_verified, phone_verified, created_at, updated_at
       )
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
       ON CONFLICT (id) DO UPDATE SET
         email = COALESCE(users.email, EXCLUDED.email),
         phone = COALESCE(users.phone, EXCLUDED.phone),
         google_sub = COALESCE(users.google_sub, EXCLUDED.google_sub),
         display_name = COALESCE(NULLIF(users.display_name, 'FinTrack User'), EXCLUDED.display_name),
         avatar_url = COALESCE(users.avatar_url, EXCLUDED.avatar_url),
         email_verified = users.email_verified OR EXCLUDED.email_verified,
         phone_verified = users.phone_verified OR EXCLUDED.phone_verified,
         updated_at = GREATEST(users.updated_at, EXCLUDED.updated_at)`,
      [
        user.id,
        user.email,
        user.phone,
        user.googleSub,
        user.displayName,
        user.avatarUrl,
        user.emailVerified,
        user.phoneVerified,
        user.createdAt,
        user.updatedAt,
      ],
    );
  }
}

async function upsertFinancialRow(
  target: SqlQueryExecutor,
  table: SyncEntityTable,
  row: Record<string, unknown>,
  userId: string,
  rewrittenReceiptUrl: string | null,
): Promise<void> {
  const id = String(row.id);
  const nowIso = new Date().toISOString();
  const createdAt = asIsoString(row.created_at, nowIso);
  const updatedAt = asIsoString(row.updated_at, createdAt);

  if (table === 'accounts') {
    await target.query(
      `INSERT INTO accounts (
         id, user_id, name, type, balance, icon, color_value, notes,
         is_archived, is_deleted, is_synced, created_at, updated_at
       )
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
       WHERE accounts.user_id = $2 AND accounts.updated_at <= EXCLUDED.updated_at`,
      [
        id,
        userId,
        asTrimmedOrNull(row.name) ?? 'Wallet',
        asTrimmedOrNull(row.type) ?? 'Cash',
        Number(row.balance ?? 0),
        asTrimmedOrNull(row.icon) ?? 'wallet',
        Number(row.color_value ?? 4149685),
        asTrimmedOrNull(row.notes),
        Boolean(row.is_archived ?? false),
        Boolean(row.is_deleted ?? false),
        createdAt,
        updatedAt,
      ],
    );
    return;
  }

  if (table === 'categories') {
    await target.query(
      `INSERT INTO categories (
         id, user_id, name, type, icon, color, "order",
         is_default, is_deleted, is_synced, sync_version, created_at, updated_at
       )
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,TRUE,$10,$11,$12)
       ON CONFLICT (id) DO UPDATE SET
         name = EXCLUDED.name,
         type = EXCLUDED.type,
         icon = EXCLUDED.icon,
         color = EXCLUDED.color,
         "order" = EXCLUDED."order",
         is_default = EXCLUDED.is_default,
         is_deleted = EXCLUDED.is_deleted,
         is_synced = TRUE,
         sync_version = EXCLUDED.sync_version,
         updated_at = EXCLUDED.updated_at
       WHERE categories.user_id = $2 AND categories.updated_at <= EXCLUDED.updated_at`,
      [
        id,
        userId,
        asTrimmedOrNull(row.name) ?? 'Category',
        asTrimmedOrNull(row.type) ?? 'expense',
        asTrimmedOrNull(row.icon) ?? 'category',
        asTrimmedOrNull(row.color) ?? '#9E9E9E',
        Number(row.order ?? 0),
        Boolean(row.is_default ?? false),
        Boolean(row.is_deleted ?? false),
        Number(row.sync_version ?? 1),
        createdAt,
        updatedAt,
      ],
    );
    return;
  }

  if (table === 'budgets') {
    await target.query(
      `INSERT INTO budgets (
         id, user_id, title, description, budget_type, amount, currency, start_date, end_date,
         category_id, account_id, spent_amount, remaining_amount, progress, status,
         alert_threshold, rollover_enabled, carry_forward, deleted_at, is_deleted,
         sync_status, version, created_at, updated_at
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
       WHERE budgets.user_id = $2 AND budgets.updated_at <= EXCLUDED.updated_at`,
      [
        id,
        userId,
        asTrimmedOrNull(row.title) ?? 'Budget',
        asTrimmedOrNull(row.description),
        asTrimmedOrNull(row.budget_type) ?? 'overall',
        Number(row.amount ?? 0),
        asTrimmedOrNull(row.currency) ?? 'INR',
        asIsoString(row.start_date, createdAt),
        asIsoString(row.end_date, createdAt),
        asTrimmedOrNull(row.category_id),
        asTrimmedOrNull(row.account_id),
        Number(row.spent_amount ?? 0),
        Number(row.remaining_amount ?? 0),
        Number(row.progress ?? 0),
        asTrimmedOrNull(row.status) ?? 'active',
        Number(row.alert_threshold ?? 80),
        Boolean(row.rollover_enabled ?? false),
        Number(row.carry_forward ?? 0),
        asNullableIsoString(row.deleted_at),
        Boolean(row.is_deleted ?? false),
        Number(row.version ?? 1),
        createdAt,
        updatedAt,
      ],
    );
    return;
  }

  if (table === 'goals') {
    await target.query(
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
       WHERE goals.user_id = $2 AND goals.updated_at <= EXCLUDED.updated_at`,
      [
        id,
        userId,
        asTrimmedOrNull(row.title) ?? 'Goal',
        asTrimmedOrNull(row.description),
        Number(row.target_amount ?? 0),
        Number(row.current_amount ?? 0),
        asTrimmedOrNull(row.currency) ?? 'INR',
        asIsoString(row.start_date, createdAt),
        asIsoString(row.deadline, createdAt),
        asTrimmedOrNull(row.status) ?? 'active',
        Number(row.priority ?? 3),
        String(row.category ?? ''),
        asTrimmedOrNull(row.color),
        asTrimmedOrNull(row.icon),
        Boolean(row.is_deleted ?? false),
        Number(row.version ?? 1),
        createdAt,
        updatedAt,
      ],
    );
    return;
  }

  await target.query(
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
     WHERE transactions.user_id = $2 AND transactions.updated_at <= EXCLUDED.updated_at`,
    [
      id,
      userId,
      String(row.account_id),
      asTrimmedOrNull(row.type) ?? 'expense',
      String(row.category_id ?? ''),
      String(row.category ?? ''),
      Number(row.amount ?? 0),
      String(row.title ?? ''),
      String(row.description ?? ''),
      asTrimmedOrNull(row.currency) ?? 'INR',
      asTrimmedOrNull(row.payment_method) ?? 'Cash',
      rewrittenReceiptUrl,
      asDateOnly(row.transaction_date, createdAt),
      asTimeOnly(row.transaction_time),
      Boolean(row.is_deleted ?? false),
      Boolean(row.is_recurring ?? false),
      Boolean(row.is_system ?? false),
      Number(row.sync_version ?? 1),
      createdAt,
      updatedAt,
    ],
  );
}

/**
 * Resolves a Supabase receipt reference for a migrated transaction so ownership
 * matches `<cleanUserId>/...` and rewrites it to a canonical `receipt-key://` URI.
 */
function resolveTargetReceiptKey(
  storage: ReceiptStorageService,
  userId: string,
  rawKey: string,
): string {
  const userPrefix = `${storage.cleanSegment(userId)}/`;
  if (rawKey.startsWith(userPrefix)) {
    return rawKey;
  }
  const cleanKey = rawKey.replace(/^\/+/, '');
  return `${userPrefix}migrated/${cleanKey}`;
}

export async function migrateFromSupabase(params: {
  sourceDb: SqlQueryExecutor;
  targetDb: SqlQueryExecutor;
  receiptStorage: ReceiptStorageService;
  storageReader?: SupabaseStorageReader | null;
  dryRun?: boolean;
}): Promise<MigrationReport> {
  const { sourceDb, targetDb, receiptStorage, storageReader = null, dryRun = false } = params;

  const [authSchema, publicSchema] = await Promise.all([
    getSchemaColumns(sourceDb, 'auth'),
    getSchemaColumns(sourceDb, 'public'),
  ]);

  const userExtract = await loadSourceUsers(sourceDb, authSchema);
  const migratedUserIds = new Set(userExtract.users.map((u) => u.id));

  if (!dryRun && userExtract.users.length > 0) {
    await upsertMigratedUsers(targetDb, userExtract.users);
  }

  // Copy objects from Supabase Storage `receipts` bucket first if available.
  const listedKeys = storageReader ? await storageReader.listReceiptKeys() : [];
  const copiedKeySet = new Set<string>();
  const missingOrFailedKeys: string[] = [];
  const copiedBytesCache = new Map<string, SupabaseReceiptObject>();

  if (!dryRun && storageReader) {
    for (const sourceKey of listedKeys) {
      try {
        const obj = await storageReader.downloadReceipt(sourceKey);
        copiedBytesCache.set(sourceKey, obj);
        await receiptStorage.writeObject(sourceKey, obj.bytes, obj.contentType);
        copiedKeySet.add(sourceKey);
      } catch {
        missingOrFailedKeys.push(sourceKey);
      }
    }
  }

  const migratedAccountIds = new Set<string>();
  if (!dryRun) {
    const existingAccounts = await targetDb.query<{ id: string }>('SELECT id FROM accounts');
    for (const row of existingAccounts.rows) {
      migratedAccountIds.add(String(row.id));
    }
  }

  const tableStats: TableMigrationStats[] = [];
  let transactionUrlsRewritten = 0;

  for (const table of SYNC_TABLES_ORDERED) {
    const presentInSource = publicSchema.has(table);
    if (!presentInSource) {
      const targetCountRes = await targetDb.query<{ count: string | number }>(
        `SELECT COUNT(*)::int AS count FROM ${table}`,
      );
      tableStats.push({
        table,
        presentInSource: false,
        sourceCount: 0,
        migratedCount: 0,
        skippedOrphans: 0,
        targetCount: Number(targetCountRes.rows[0]?.count ?? 0),
      });
      continue;
    }

    const cols = publicSchema.get(table)!;
    const orderClause = cols.has('created_at')
      ? 'ORDER BY created_at ASC'
      : cols.has('id')
        ? 'ORDER BY id ASC'
        : '';
    const srcRes = await sourceDb.query<Record<string, unknown>>(
      `SELECT * FROM public.${table} ${orderClause}`,
    );

    let migratedCount = 0;
    let skippedOrphans = 0;

    for (const row of srcRes.rows) {
      const ownerId = asTrimmedOrNull(row.user_id) ?? asTrimmedOrNull(row.owner_id);
      if (!ownerId || !migratedUserIds.has(ownerId)) {
        skippedOrphans += 1;
        continue;
      }

      if (table === 'accounts') {
        migratedAccountIds.add(String(row.id));
      } else if (table === 'transactions') {
        const accountId = asTrimmedOrNull(row.account_id);
        if (!accountId || !migratedAccountIds.has(accountId)) {
          skippedOrphans += 1;
          continue;
        }
      }

      let rewrittenReceiptUrl = asTrimmedOrNull(row.receipt_url);
      if (table === 'transactions' && rewrittenReceiptUrl) {
        const extractedKey = receiptStorage.extractKey(rewrittenReceiptUrl);
        if (extractedKey) {
          const targetKey = resolveTargetReceiptKey(receiptStorage, ownerId, extractedKey);
          const canRewrite =
            dryRun ||
            copiedKeySet.has(extractedKey) ||
            copiedKeySet.has(targetKey);

          if (!dryRun && targetKey !== extractedKey) {
            const cached = copiedBytesCache.get(extractedKey);
            if (cached) {
              await receiptStorage.writeObject(targetKey, cached.bytes, cached.contentType);
              copiedKeySet.add(targetKey);
            }
          }

          if (canRewrite) {
            rewrittenReceiptUrl = `${RECEIPT_KEY_SCHEME}${targetKey}`;
            transactionUrlsRewritten += 1;
          }
        }
      }

      if (!dryRun) {
        await upsertFinancialRow(targetDb, table, row, ownerId, rewrittenReceiptUrl);
      }
      migratedCount += 1;
    }

    const targetCountRes = await targetDb.query<{ count: string | number }>(
      `SELECT COUNT(*)::int AS count FROM ${table}`,
    );

    tableStats.push({
      table,
      presentInSource: true,
      sourceCount: srcRes.rows.length,
      migratedCount,
      skippedOrphans,
      targetCount: Number(targetCountRes.rows[0]?.count ?? 0),
    });
  }

  const [targetUsersRes, orphanTxUserRes, orphanTxAccRes] = await Promise.all([
    targetDb.query<{ count: string | number }>('SELECT COUNT(*)::int AS count FROM users'),
    targetDb.query<{ count: string | number }>(
      `SELECT COUNT(*)::int AS count FROM transactions t
       LEFT JOIN users u ON u.id = t.user_id
       WHERE u.id IS NULL`,
    ),
    targetDb.query<{ count: string | number }>(
      `SELECT COUNT(*)::int AS count FROM transactions t
       LEFT JOIN accounts a ON a.id = t.account_id
       WHERE a.id IS NULL`,
    ),
  ]);

  return {
    dryRun,
    users: {
      sourceCount: userExtract.sourceCount,
      migratedCount: dryRun ? userExtract.users.length : userExtract.users.length,
      skippedAnonymous: userExtract.skippedAnonymous,
      legacyPasswordUsersRequiringReset: userExtract.legacyPasswordUsersRequiringReset,
      targetCount: Number(targetUsersRes.rows[0]?.count ?? 0),
    },
    tables: tableStats,
    receipts: {
      objectsListed: listedKeys.length,
      objectsCopied: copiedKeySet.size,
      transactionUrlsRewritten,
      missingOrFailedKeys,
    },
    orphanChecks: {
      transactionsWithoutUser: Number(orphanTxUserRes.rows[0]?.count ?? 0),
      transactionsWithoutAccount: Number(orphanTxAccRes.rows[0]?.count ?? 0),
    },
  };
}
