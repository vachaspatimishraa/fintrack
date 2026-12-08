import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { loadEnv } from '../src/config/env.js';
import {
  HttpSupabaseStorageReader,
  migrateFromSupabase,
  type SqlQueryExecutor,
  type SupabaseReceiptObject,
  type SupabaseStorageReader,
} from '../src/migration/supabase-migrator.js';
import { ReceiptStorageService } from '../src/services/receipt-storage.js';

interface FakeSourceDataset {
  authUsers: Array<Record<string, unknown>>;
  authIdentities: Array<Record<string, unknown>>;
  tables: Record<string, Array<Record<string, unknown>>>;
}

class FakeSourceDb implements SqlQueryExecutor {
  constructor(private readonly data: FakeSourceDataset) {}

  async query<T extends Record<string, unknown>>(
    sql: string,
    params: unknown[] = [],
  ): Promise<{ rows: T[] }> {
    const normalized = sql.replace(/\s+/g, ' ').trim();

    if (normalized.includes('FROM information_schema.columns')) {
      const schema = String(params[0] ?? '');
      const rows: Array<Record<string, unknown>> = [];
      if (schema === 'auth') {
        for (const col of [
          'id',
          'email',
          'phone',
          'encrypted_password',
          'email_confirmed_at',
          'phone_confirmed_at',
          'raw_user_meta_data',
          'raw_app_meta_data',
          'is_anonymous',
          'deleted_at',
          'created_at',
          'updated_at',
        ]) {
          rows.push({ table_name: 'users', column_name: col });
        }
        for (const col of ['user_id', 'provider', 'provider_id', 'identity_data']) {
          rows.push({ table_name: 'identities', column_name: col });
        }
      } else if (schema === 'public') {
        for (const table of Object.keys(this.data.tables)) {
          rows.push({ table_name: table, column_name: 'id' });
          rows.push({ table_name: table, column_name: 'created_at' });
        }
      }
      return { rows: rows as T[] };
    }

    if (normalized.includes('FROM auth.users')) {
      return { rows: this.data.authUsers as T[] };
    }
    if (normalized.includes('FROM auth.identities')) {
      return { rows: this.data.authIdentities as T[] };
    }

    const tableMatch = normalized.match(/FROM public\.([a-z_]+)/);
    if (tableMatch?.[1]) {
      const tableRows = this.data.tables[tableMatch[1]] ?? [];
      return { rows: tableRows as T[] };
    }

    throw new Error(`Unexpected source SQL: ${normalized}`);
  }
}

class FakeTargetDb implements SqlQueryExecutor {
  readonly users = new Map<string, Record<string, unknown>>();
  readonly tables: Record<string, Map<string, Record<string, unknown>>> = {
    accounts: new Map(),
    categories: new Map(),
    budgets: new Map(),
    goals: new Map(),
    transactions: new Map(),
  };

  async query<T extends Record<string, unknown>>(
    sql: string,
    params: unknown[] = [],
  ): Promise<{ rows: T[] }> {
    const normalized = sql.replace(/\s+/g, ' ').trim();

    if (normalized.startsWith('INSERT INTO users')) {
      const id = String(params[0]);
      this.users.set(id, {
        id,
        email: params[1],
        phone: params[2],
        google_sub: params[3],
        display_name: params[4],
        avatar_url: params[5],
        email_verified: params[6],
        phone_verified: params[7],
        created_at: params[8],
        updated_at: params[9],
      });
      return { rows: [] };
    }

    if (normalized.startsWith('INSERT INTO accounts')) {
      this.tables.accounts.set(String(params[0]), {
        id: params[0],
        user_id: params[1],
        name: params[2],
      });
      return { rows: [] };
    }

    if (normalized.startsWith('INSERT INTO categories')) {
      this.tables.categories.set(String(params[0]), {
        id: params[0],
        user_id: params[1],
        name: params[2],
      });
      return { rows: [] };
    }

    if (normalized.startsWith('INSERT INTO budgets')) {
      this.tables.budgets.set(String(params[0]), {
        id: params[0],
        user_id: params[1],
        title: params[2],
      });
      return { rows: [] };
    }

    if (normalized.startsWith('INSERT INTO goals')) {
      this.tables.goals.set(String(params[0]), {
        id: params[0],
        user_id: params[1],
        title: params[2],
      });
      return { rows: [] };
    }

    if (normalized.startsWith('INSERT INTO transactions')) {
      this.tables.transactions.set(String(params[0]), {
        id: params[0],
        user_id: params[1],
        account_id: params[2],
        receipt_url: params[11],
        transaction_date: params[12],
        transaction_time: params[13],
      });
      return { rows: [] };
    }

    if (normalized === 'SELECT id FROM accounts') {
      return { rows: Array.from(this.tables.accounts.values()).map((a) => ({ id: a.id })) as T[] };
    }

    if (normalized === 'SELECT COUNT(*)::int AS count FROM users') {
      return { rows: [{ count: this.users.size } as unknown as T] };
    }

    const countMatch = normalized.match(/^SELECT COUNT\(\*\)::int AS count FROM ([a-z_]+)$/);
    if (countMatch?.[1]) {
      return {
        rows: [{ count: this.tables[countMatch[1]].size } as unknown as T],
      };
    }

    if (normalized.includes('LEFT JOIN users u ON u.id = t.user_id')) {
      let orphans = 0;
      for (const tx of this.tables.transactions.values()) {
        if (!this.users.has(String(tx.user_id))) orphans += 1;
      }
      return { rows: [{ count: orphans } as unknown as T] };
    }

    if (normalized.includes('LEFT JOIN accounts a ON a.id = t.account_id')) {
      let orphans = 0;
      for (const tx of this.tables.transactions.values()) {
        if (!this.tables.accounts.has(String(tx.account_id))) orphans += 1;
      }
      return { rows: [{ count: orphans } as unknown as T] };
    }

    throw new Error(`Unexpected target SQL: ${normalized}`);
  }
}

class FakeSupabaseStorageReader implements SupabaseStorageReader {
  constructor(private readonly objects: Map<string, SupabaseReceiptObject>) {}

  async listReceiptKeys(): Promise<string[]> {
    return Array.from(this.objects.keys());
  }

  async downloadReceipt(key: string): Promise<SupabaseReceiptObject> {
    const obj = this.objects.get(key);
    if (!obj) throw new Error(`Missing object: ${key}`);
    return obj;
  }
}

test('migrateFromSupabase preserves UUIDs, Google sub, skips anonymous/orphans, avoids date shift, and copies receipts idempotently', async () => {
  const uploadDir = await fs.mkdtemp(path.join(os.tmpdir(), 'fintrack-migrator-'));
  const env = loadEnv({
    NODE_ENV: 'test',
    APP_BASE_URL: 'https://api.fintrack.example',
    JWT_ACCESS_SECRET: 'test-access-secret-value-at-least-32-chars',
    JWT_REFRESH_SECRET: 'test-refresh-secret-value-at-least-32-chars',
    RECEIPT_SIGNING_SECRET: 'test-receipt-secret-value-at-least-32-chars',
    STORAGE_MODE: 'local',
    LOCAL_UPLOAD_DIR: uploadDir,
  });
  const receiptStorage = new ReceiptStorageService(env);

  const googleUserId = '11111111-1111-4111-8111-111111111111';
  const legacyEmailUserId = '22222222-2222-4222-8222-222222222222';
  const anonymousUserId = '33333333-3333-4333-8333-333333333333';
  const accountId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

  const sourceDb = new FakeSourceDb({
    authUsers: [
      {
        id: googleUserId,
        email: 'Alice@Elvyntra.com',
        phone: null,
        encrypted_password: '',
        email_confirmed_at: '2026-11-01T10:00:00Z',
        phone_confirmed_at: null,
        raw_user_meta_data: {
          full_name: 'Alice Dev',
          avatar_url: 'https://lh3.googleusercontent.com/alice.png',
        },
        raw_app_meta_data: { provider: 'google' },
        is_anonymous: false,
        created_at: '2026-11-01T10:00:00Z',
        updated_at: '2026-11-05T10:00:00Z',
      },
      {
        id: legacyEmailUserId,
        email: 'bob@elvyntra.com',
        phone: '+91 98765 00001',
        encrypted_password: '$2a$10$legacybcryptvalue',
        email_confirmed_at: '2026-11-02T10:00:00Z',
        phone_confirmed_at: null,
        raw_user_meta_data: {},
        raw_app_meta_data: { provider: 'email' },
        is_anonymous: false,
        created_at: '2026-11-02T10:00:00Z',
        updated_at: '2026-11-02T10:00:00Z',
      },
      {
        id: anonymousUserId,
        email: null,
        phone: null,
        encrypted_password: null,
        email_confirmed_at: null,
        phone_confirmed_at: null,
        raw_user_meta_data: {},
        raw_app_meta_data: {},
        is_anonymous: true,
        created_at: '2026-11-03T10:00:00Z',
        updated_at: '2026-11-03T10:00:00Z',
      },
    ],
    authIdentities: [
      {
        user_id: googleUserId,
        provider: 'google',
        provider_id: 'google-oauth-sub-999',
        identity_data: { sub: 'google-oauth-sub-999' },
      },
    ],
    tables: {
      // Intentionally omit `categories` to ensure missing optional source tables don't fail ETL
      accounts: [
        {
          id: accountId,
          user_id: googleUserId,
          name: 'Primary Bank',
          type: 'Bank',
          balance: '4250.50',
          created_at: '2026-11-10T09:00:00Z',
          updated_at: '2026-11-10T09:00:00Z',
        },
        {
          id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          user_id: anonymousUserId, // Should be skipped as orphan of skipped anonymous user
          name: 'Orphan Wallet',
        },
      ],
      budgets: [
        {
          id: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
          user_id: googleUserId,
          title: 'Monthly Food',
          amount: 12000,
          start_date: '2026-12-01T00:00:00Z',
          end_date: '2026-12-31T23:59:59Z',
          created_at: '2026-12-01T00:00:00Z',
          updated_at: '2026-12-01T00:00:00Z',
        },
      ],
      goals: [
        {
          id: 'dddddddd-dddd-4ddd-8ddd-dddddddddddd',
          user_id: googleUserId,
          title: 'Emergency Fund',
          target_amount: 100000,
          current_amount: 25000,
          start_date: '2026-11-01T00:00:00Z',
          deadline: '2027-06-01T00:00:00Z',
          created_at: '2026-11-01T00:00:00Z',
          updated_at: '2026-11-01T00:00:00Z',
        },
      ],
      transactions: [
        {
          id: 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',
          user_id: googleUserId,
          account_id: accountId,
          type: 'expense',
          category_id: 'food',
          category: 'Food',
          amount: '350.00',
          title: 'Lunch',
          receipt_url: `https://lvopgqcbzugtwaziockl.supabase.co/storage/v1/object/public/receipts/${googleUserId}/${accountId}/2026/December/eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee.jpg`,
          // Local JS Date representing midnight Dec 8 — must NOT shift backward in +05:30 timezone
          transaction_date: new Date(2026, 11, 8),
          transaction_time: '13:45',
          created_at: '2026-12-08T08:15:00Z',
          updated_at: '2026-12-08T08:15:00Z',
        },
        {
          id: 'ffffffff-ffff-4fff-8fff-ffffffffffff',
          user_id: googleUserId,
          account_id: accountId,
          type: 'expense',
          category_id: 'travel',
          category: 'Travel',
          amount: 150,
          title: 'Cab',
          // Legacy upload key missing user prefix -> ETL should relocate under `<userId>/migrated/...`
          receipt_url:
            'https://lvopgqcbzugtwaziockl.supabase.co/storage/v1/object/sign/receipts/legacy-flat-receipt.png?token=abc',
          transaction_date: '2026-12-07',
          transaction_time: '09:00:00',
          created_at: '2026-12-07T03:30:00Z',
          updated_at: '2026-12-07T03:30:00Z',
        },
      ],
    },
  });

  const userKey = `${googleUserId}/${accountId}/2026/December/eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee.jpg`;
  const flatKey = 'legacy-flat-receipt.png';
  const jpegBytes = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x11, 0x22]);
  const pngBytes = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

  const storageReader = new FakeSupabaseStorageReader(
    new Map<string, SupabaseReceiptObject>([
      [userKey, { key: userKey, contentType: 'image/jpeg', bytes: jpegBytes }],
      [flatKey, { key: flatKey, contentType: 'image/png', bytes: pngBytes }],
    ]),
  );

  const targetDb = new FakeTargetDb();

  // 1. Dry-run verifies counts without touching target DB or disk
  const dryReport = await migrateFromSupabase({
    sourceDb,
    targetDb,
    receiptStorage,
    storageReader,
    dryRun: true,
  });
  assert.equal(dryReport.dryRun, true);
  assert.equal(dryReport.users.sourceCount, 3);
  assert.equal(dryReport.users.migratedCount, 2);
  assert.equal(dryReport.users.skippedAnonymous, 1);
  assert.equal(dryReport.users.legacyPasswordUsersRequiringReset, 1);
  assert.equal(dryReport.users.targetCount, 0);
  assert.equal(dryReport.receipts.objectsListed, 2);
  assert.equal(dryReport.receipts.objectsCopied, 0);
  assert.equal(targetDb.tables.transactions.size, 0);

  // 2. Live migration writes users, ordered financial rows, and receipt binaries
  const liveReport = await migrateFromSupabase({
    sourceDb,
    targetDb,
    receiptStorage,
    storageReader,
    dryRun: false,
  });
  assert.equal(liveReport.dryRun, false);
  assert.equal(liveReport.users.targetCount, 2);
  assert.equal(targetDb.users.get(googleUserId)?.google_sub, 'google-oauth-sub-999');
  assert.equal(targetDb.users.get(googleUserId)?.email, 'alice@elvyntra.com');
  assert.equal(targetDb.tables.accounts.size, 1);
  assert.equal(targetDb.tables.categories.size, 0);
  assert.equal(targetDb.tables.budgets.size, 1);
  assert.equal(targetDb.tables.goals.size, 1);
  assert.equal(targetDb.tables.transactions.size, 2);
  assert.equal(liveReport.receipts.transactionUrlsRewritten, 2);
  assert.equal(liveReport.orphanChecks.transactionsWithoutUser, 0);
  assert.equal(liveReport.orphanChecks.transactionsWithoutAccount, 0);

  const tx1 = targetDb.tables.transactions.get('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee')!;
  assert.equal(tx1.transaction_date, '2026-12-08');
  assert.equal(tx1.transaction_time, '13:45:00');
  assert.equal(tx1.receipt_url, `receipt-key://${userKey}`);

  const tx2 = targetDb.tables.transactions.get('ffffffff-ffff-4fff-8fff-ffffffffffff')!;
  assert.equal(tx2.receipt_url, `receipt-key://${googleUserId}/migrated/${flatKey}`);

  // Stored receipt files are readable using freshly hydrated download URLs
  const hydratedTx1Url = await receiptStorage.hydrateDownloadUrl(tx1.receipt_url, googleUserId);
  assert.ok(hydratedTx1Url);
  const parsedTx1Url = new URL(hydratedTx1Url);
  const readBytes1 = await receiptStorage.readLocalObject(
    parsedTx1Url.searchParams.get('key')!,
    Number(parsedTx1Url.searchParams.get('exp')),
    parsedTx1Url.searchParams.get('sig')!,
  );
  assert.deepEqual(readBytes1, jpegBytes);

  const hydratedTx2Url = await receiptStorage.hydrateDownloadUrl(tx2.receipt_url, googleUserId);
  assert.ok(hydratedTx2Url);
  const parsedTx2Url = new URL(hydratedTx2Url);
  const readBytes2 = await receiptStorage.readLocalObject(
    parsedTx2Url.searchParams.get('key')!,
    Number(parsedTx2Url.searchParams.get('exp')),
    parsedTx2Url.searchParams.get('sig')!,
  );
  assert.deepEqual(readBytes2, pngBytes);

  // 3. Re-running live migration is idempotent
  const rerunReport = await migrateFromSupabase({
    sourceDb,
    targetDb,
    receiptStorage,
    storageReader,
    dryRun: false,
  });
  assert.equal(rerunReport.users.targetCount, 2);
  assert.equal(targetDb.tables.transactions.size, 2);

  await fs.rm(uploadDir, { recursive: true, force: true });
});

test('HttpSupabaseStorageReader lists nested folders cleanly and downloads binary objects', async () => {
  const originalFetch = globalThis.fetch;
  const sampleBytes = Uint8Array.from([0xff, 0xd8, 0xff, 0xd9]);

  globalThis.fetch = (async (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    const headers = (init?.headers ?? {}) as Record<string, string>;
    assert.equal(headers.Authorization, 'Bearer service-role-secret');
    assert.equal(headers.apikey, 'service-role-secret');

    if (url.endsWith('/storage/v1/object/list/receipts')) {
      const body = JSON.parse(String(init?.body ?? '{}')) as { prefix?: string };
      if (body.prefix === '') {
        return new Response(
          JSON.stringify([
            { name: '.emptyFolderPlaceholder', id: '0' },
            { name: 'user-1', id: null },
            { name: 'root.png', id: 'file-1' },
          ]),
          { status: 200, headers: { 'content-type': 'application/json' } },
        );
      }
      if (body.prefix === 'user-1/') {
        return new Response(
          JSON.stringify([{ name: 'tx-1.jpg', id: 'file-2' }]),
          { status: 200, headers: { 'content-type': 'application/json' } },
        );
      }
      return new Response(JSON.stringify([]), {
        status: 200,
        headers: { 'content-type': 'application/json' },
      });
    }

    if (url.endsWith('/storage/v1/object/authenticated/receipts/user-1/tx-1.jpg')) {
      return new Response(sampleBytes, {
        status: 200,
        headers: { 'content-type': 'image/jpeg' },
      });
    }

    return new Response('Not found', { status: 404 });
  }) as typeof fetch;

  try {
    const reader = new HttpSupabaseStorageReader(
      'https://demo.supabase.co/',
      'service-role-secret',
    );
    const keys = await reader.listReceiptKeys();
    assert.deepEqual(keys, ['user-1/tx-1.jpg', 'root.png']);

    const downloaded = await reader.downloadReceipt('user-1/tx-1.jpg');
    assert.equal(downloaded.contentType, 'image/jpeg');
    assert.deepEqual(downloaded.bytes, Buffer.from(sampleBytes));
  } finally {
    globalThis.fetch = originalFetch;
  }
});
