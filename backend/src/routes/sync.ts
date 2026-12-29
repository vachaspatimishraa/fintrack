import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { AppEnv } from '../config/env.js';
import { createRequireAuth } from '../middleware/auth.js';
import type { CacheService } from '../services/cache.js';
import type { BackgroundJobQueue } from '../services/job-queue.js';
import { ReceiptStorageService } from '../services/receipt-storage.js';
import type { FinTrackStore } from '../store/data-store.js';
import type { SyncEntityTable } from '../types/models.js';
import { hashPayloadSha256 } from '../utils/crypto.js';

const TABLE_ENUM = z.enum([
  'accounts',
  'categories',
  'budgets',
  'goals',
  'transactions',
]);

const idString = z.string().trim().min(1).max(128);
const optionalShortText = z.string().max(120).nullable().optional();
const optionalMediumText = z.string().max(1000).nullable().optional();
const optionalIsoString = z.string().max(64).nullable().optional();
const finiteNumber = z.number().finite();

const accountRowSchema = z
  .object({
    id: idString,
    name: z.string().trim().min(1).max(120).optional(),
    type: z.string().trim().min(1).max(40).optional(),
    balance: finiteNumber.optional(),
    icon: z.string().max(80).optional(),
    color_value: finiteNumber.optional(),
    notes: optionalMediumText,
    is_archived: z.boolean().optional(),
    is_deleted: z.boolean().optional(),
    created_at: optionalIsoString,
    updated_at: optionalIsoString,
  })
  .passthrough();

const categoryRowSchema = z
  .object({
    id: idString,
    name: z.string().trim().min(1).max(120).optional(),
    type: z.string().trim().min(1).max(40).optional(),
    icon: z.string().max(80).optional(),
    color: z.string().max(40).optional(),
    order: finiteNumber.optional(),
    is_default: z.boolean().optional(),
    is_deleted: z.boolean().optional(),
    sync_version: finiteNumber.optional(),
    created_at: optionalIsoString,
    updated_at: optionalIsoString,
  })
  .passthrough();

const budgetRowSchema = z
  .object({
    id: idString,
    title: z.string().trim().min(1).max(120).optional(),
    description: optionalMediumText,
    budget_type: z.string().max(40).optional(),
    amount: finiteNumber.min(0).optional(),
    currency: z.string().max(12).optional(),
    start_date: optionalIsoString,
    end_date: optionalIsoString,
    category_id: optionalShortText,
    account_id: optionalShortText,
    spent_amount: finiteNumber.optional(),
    remaining_amount: finiteNumber.optional(),
    progress: finiteNumber.optional(),
    status: z.string().max(40).optional(),
    alert_threshold: finiteNumber.optional(),
    rollover_enabled: z.boolean().optional(),
    carry_forward: finiteNumber.optional(),
    deleted_at: optionalIsoString,
    is_deleted: z.boolean().optional(),
    version: finiteNumber.optional(),
    created_at: optionalIsoString,
    updated_at: optionalIsoString,
  })
  .passthrough();

const goalRowSchema = z
  .object({
    id: idString,
    title: z.string().trim().min(1).max(120).optional(),
    description: optionalMediumText,
    target_amount: finiteNumber.min(0).optional(),
    current_amount: finiteNumber.min(0).optional(),
    currency: z.string().max(12).optional(),
    start_date: optionalIsoString,
    deadline: optionalIsoString,
    status: z.string().max(40).optional(),
    priority: z.number().int().min(1).max(10).optional(),
    category: z.string().max(120).optional(),
    color: optionalShortText,
    icon: optionalShortText,
    is_deleted: z.boolean().optional(),
    version: finiteNumber.optional(),
    created_at: optionalIsoString,
    updated_at: optionalIsoString,
  })
  .passthrough();

const ISO_DATE_OR_TIMESTAMP_RE =
  /^(\d{4})-(\d{2})-(\d{2})(?:T\d{2}:\d{2}:\d{2}(?:\.\d{1,6})?(?:Z|[+-]\d{2}:\d{2})?)?$/;

function isValidCalendarDate(raw: string): boolean {
  const match = ISO_DATE_OR_TIMESTAMP_RE.exec(raw.trim());
  if (!match) return false;
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  if (month < 1 || month > 12 || day < 1 || day > 31) return false;
  const d = new Date(Date.UTC(year, month - 1, day));
  if (d.getUTCFullYear() !== year || d.getUTCMonth() !== month - 1 || d.getUTCDate() !== day) {
    return false;
  }
  return !Number.isNaN(Date.parse(raw.trim()));
}

const transactionRowSchema = z
  .object({
    id: idString,
    account_id: idString,
    type: z.string().trim().min(1).max(40).optional(),
    category_id: z.string().max(120).optional(),
    category: z.string().max(120).optional(),
    amount: finiteNumber.min(0).optional(),
    title: z.string().max(200).optional(),
    description: z.string().max(1000).optional(),
    currency: z.string().max(12).optional(),
    payment_method: z.string().max(60).optional(),
    receipt_url: z.string().max(2048).nullable().optional(),
    transaction_date: z
      .string()
      .refine(isValidCalendarDate, 'Invalid transaction_date format or calendar date.'),
    transaction_time: z.string().max(32).optional(),
    is_deleted: z.boolean().optional(),
    is_recurring: z.boolean().optional(),
    is_system: z.boolean().optional(),
    sync_version: finiteNumber.optional(),
    created_at: optionalIsoString,
    updated_at: optionalIsoString,
  })
  .passthrough();

const TABLE_SCHEMAS: Record<SyncEntityTable, z.ZodType<Record<string, unknown>>> = {
  accounts: accountRowSchema,
  categories: categoryRowSchema,
  budgets: budgetRowSchema,
  goals: goalRowSchema,
  transactions: transactionRowSchema,
};

export interface SyncRouteDeps {
  env: AppEnv;
  store: FinTrackStore;
  receiptStorage?: ReceiptStorageService;
  cache?: CacheService;
  jobQueue?: BackgroundJobQueue;
}

interface IdempotencyEntry {
  payloadHash: string;
  response: { ok: true; syncedAt: string };
  expiresAtMs: number;
}

const IDEMPOTENCY_TTL_MS = 10 * 60 * 1000;
const MAX_IDEMPOTENCY_ENTRIES = 1000;

function normalizeTransactionForWrite(
  storage: ReceiptStorageService,
  userId: string,
  row: Record<string, unknown>,
): Record<string, unknown> {
  if (!('receipt_url' in row)) return row;
  return {
    ...row,
    receipt_url: storage.normalizeForStorage(userId, row.receipt_url),
  };
}

async function hydrateTransactionForRead(
  storage: ReceiptStorageService,
  userId: string,
  row: Record<string, unknown>,
): Promise<Record<string, unknown>> {
  if (!row.receipt_url) return row;
  const hydrated = await storage.hydrateDownloadUrl(row.receipt_url, userId);
  return {
    ...row,
    receipt_url: hydrated,
  };
}

export async function registerSyncRoutes(
  app: FastifyInstance,
  deps: SyncRouteDeps,
): Promise<void> {
  const { env, store, cache, jobQueue } = deps;
  const receiptStorage = deps.receiptStorage ?? new ReceiptStorageService(env);
  const requireAuth = createRequireAuth(env);
  const idempotencyStore = new Map<string, IdempotencyEntry>();

  const invalidateUserTableCache = async (userId: string) => {
    if (!cache) return;
    await Promise.all([
      cache.del(`data:${userId}:accounts`),
      cache.del(`data:${userId}:categories`),
      cache.del(`data:${userId}:budgets`),
      cache.del(`data:${userId}:goals`),
      cache.del(`data:${userId}:transactions`),
    ]);
  };

  // Batch delta push (parents before children in one transaction; supports optional Idempotency-Key)
  app.post('/v1/sync/push', { preHandler: requireAuth }, async (request, reply) => {
    const schema = z.object({
      accounts: z.array(accountRowSchema).max(500).optional(),
      categories: z.array(categoryRowSchema).max(500).optional(),
      budgets: z.array(budgetRowSchema).max(500).optional(),
      goals: z.array(goalRowSchema).max(500).optional(),
      transactions: z.array(transactionRowSchema).max(1000).optional(),
      deletes: z
        .array(
          z.object({
            table: TABLE_ENUM,
            id: idString,
          }),
        )
        .max(1000)
        .optional(),
    });

    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Invalid sync payload.' });
    }

    const userId = request.authUser!.sub;
    const rawIdempotencyKey = request.headers['idempotency-key'];
    const idempotencyKey =
      typeof rawIdempotencyKey === 'string' && rawIdempotencyKey.trim().length > 0 && rawIdempotencyKey.trim().length <= 128
        ? rawIdempotencyKey.trim()
        : null;
    const scopedIdempotencyKey = idempotencyKey ? `${userId}:${idempotencyKey}` : null;
    const payloadHash = scopedIdempotencyKey ? hashPayloadSha256(parsed.data) : null;

    if (scopedIdempotencyKey && payloadHash) {
      const existingEntry = idempotencyStore.get(scopedIdempotencyKey);
      if (existingEntry) {
        if (Date.now() <= existingEntry.expiresAtMs) {
          if (existingEntry.payloadHash !== payloadHash) {
            return reply.code(409).send({
              error: 'IDEMPOTENCY_CONFLICT',
              message: 'Idempotency-Key was already used with a different sync payload.',
            });
          }
          reply.header('x-idempotent-replay', 'true');
          return reply.send(existingEntry.response);
        }
        idempotencyStore.delete(scopedIdempotencyKey);
      }
    }

    const batch = {
      ...parsed.data,
      transactions: parsed.data.transactions?.map((tx) =>
        normalizeTransactionForWrite(receiptStorage, userId, tx),
      ),
    };

    // Best-effort receipt cleanup for deleted accounts and transactions before rows are removed.
    const deleteItems = batch.deletes ?? [];
    if (deleteItems.length > 0) {
      const deletedTxIds = new Set(
        deleteItems.filter((d) => d.table === 'transactions').map((d) => d.id),
      );
      const deletedAccountIds = new Set(
        deleteItems.filter((d) => d.table === 'accounts').map((d) => d.id),
      );
      if (deletedTxIds.size > 0 || deletedAccountIds.size > 0) {
        try {
          const allTxs = await store.listTable(userId, 'transactions');
          const keysToDelete: string[] = [];
          for (const tx of allTxs) {
            const txId = String(tx.id ?? '');
            const accId = String(tx.account_id ?? '');
            if (deletedTxIds.has(txId) || deletedAccountIds.has(accId)) {
              const key =
                typeof tx.receipt_url === 'string'
                  ? receiptStorage.extractKey(tx.receipt_url)
                  : null;
              if (key && key.startsWith(`${receiptStorage.cleanSegment(userId)}/`)) {
                keysToDelete.push(key);
              }
            }
          }
          const runCleanup = async () => {
            for (const key of keysToDelete) {
              await receiptStorage.deleteObject(key);
            }
            for (const accountId of deletedAccountIds) {
              await receiptStorage.deleteAllForAccount(userId, accountId);
            }
          };
          if (jobQueue) {
            jobQueue.enqueue('cleanup_deleted_receipts', runCleanup);
          } else {
            await runCleanup().catch(() => {});
          }
        } catch {
          // Receipt cleanup is best-effort and must not block DB deletes.
        }
      }
    }

    await store.pushSyncBatch(userId, batch);
    await invalidateUserTableCache(userId);
    const responseBody = { ok: true as const, syncedAt: new Date().toISOString() };
    if (scopedIdempotencyKey && payloadHash) {
      if (idempotencyStore.size >= MAX_IDEMPOTENCY_ENTRIES) {
        const oldestKey = idempotencyStore.keys().next().value;
        if (oldestKey !== undefined) idempotencyStore.delete(oldestKey);
      }
      idempotencyStore.set(scopedIdempotencyKey, {
        payloadHash,
        response: responseBody,
        expiresAtMs: Date.now() + IDEMPOTENCY_TTL_MS,
      });
    }
    return reply.send(responseBody);
  });

  // Incremental delta pull (?since=<ISO8601>&limit=<1..5000>)
  app.get('/v1/sync/pull', { preHandler: requireAuth }, async (request, reply) => {
    const query = request.query as { since?: string; limit?: string };
    let since: string | null = null;
    if (query.since !== undefined) {
      const trimmedSince = query.since.trim();
      if (!trimmedSince || Number.isNaN(Date.parse(trimmedSince))) {
        return reply.code(400).send({
          error: 'VALIDATION_ERROR',
          message: 'Invalid since timestamp. Provide a valid ISO-8601 date or timestamp.',
        });
      }
      since = trimmedSince;
    }

    let limit: number | undefined;
    if (query.limit !== undefined) {
      const trimmedLimit = query.limit.trim();
      if (!/^\d+$/.test(trimmedLimit)) {
        return reply.code(400).send({
          error: 'VALIDATION_ERROR',
          message: 'Invalid limit. Provide an integer between 1 and 5000.',
        });
      }
      const parsedLimit = Number(trimmedLimit);
      if (!Number.isSafeInteger(parsedLimit) || parsedLimit < 1 || parsedLimit > 5000) {
        return reply.code(400).send({
          error: 'VALIDATION_ERROR',
          message: 'Invalid limit. Provide an integer between 1 and 5000.',
        });
      }
      limit = parsedLimit;
    }

    const userId = request.authUser!.sub;
    const result = await store.pullSyncDelta(userId, since, limit ? { limit } : undefined);
    const transactions = await Promise.all(
      result.transactions.map((tx) => hydrateTransactionForRead(receiptStorage, userId, tx)),
    );
    return reply.send({ ...result, transactions });
  });

  // Direct REST CRUD helpers per table (supports optional ?limit=1..500&offset=0..)
  app.get('/v1/data/:table', { preHandler: requireAuth }, async (request, reply) => {
    const tableParsed = TABLE_ENUM.safeParse((request.params as { table?: string }).table);
    if (!tableParsed.success) {
      return reply.code(404).send({ error: 'NOT_FOUND', message: 'Unknown table.' });
    }
    const query = request.query as { limit?: string; offset?: string };
    let limit: number | null = null;
    let offset = 0;

    if (query.limit !== undefined) {
      const trimmed = query.limit.trim();
      if (!/^\d+$/.test(trimmed)) {
        return reply.code(400).send({
          error: 'VALIDATION_ERROR',
          message: 'Invalid limit. Provide an integer between 1 and 500.',
        });
      }
      const parsedLimit = Number(trimmed);
      if (!Number.isSafeInteger(parsedLimit) || parsedLimit < 1 || parsedLimit > 500) {
        return reply.code(400).send({
          error: 'VALIDATION_ERROR',
          message: 'Invalid limit. Provide an integer between 1 and 500.',
        });
      }
      limit = parsedLimit;
    }

    if (query.offset !== undefined) {
      const trimmed = query.offset.trim();
      if (!/^\d+$/.test(trimmed)) {
        return reply.code(400).send({
          error: 'VALIDATION_ERROR',
          message: 'Invalid offset. Provide a non-negative integer.',
        });
      }
      const parsedOffset = Number(trimmed);
      if (!Number.isSafeInteger(parsedOffset) || parsedOffset < 0) {
        return reply.code(400).send({
          error: 'VALIDATION_ERROR',
          message: 'Invalid offset. Provide a non-negative integer.',
        });
      }
      offset = parsedOffset;
    }

    const userId = request.authUser!.sub;
    const cacheKey = `data:${userId}:${tableParsed.data}`;
    let rawItems = cache
      ? await cache.getJson<Array<Record<string, unknown>>>(cacheKey)
      : null;
    if (!rawItems) {
      rawItems = await store.listTable(
        userId,
        tableParsed.data as SyncEntityTable,
      );
      if (cache) {
        await cache.setJson(cacheKey, rawItems, 30);
      }
    }
    const total = rawItems.length;
    const sliced = limit !== null ? rawItems.slice(offset, offset + limit) : rawItems;
    const items =
      tableParsed.data === 'transactions'
        ? await Promise.all(
            sliced.map((tx) => hydrateTransactionForRead(receiptStorage, userId, tx)),
          )
        : sliced;
    return reply.send(
      limit !== null
        ? { items, total, limit, offset, hasMore: offset + items.length < total }
        : { items },
    );
  });

  app.put('/v1/data/:table', { preHandler: requireAuth }, async (request, reply) => {
    const tableParsed = TABLE_ENUM.safeParse((request.params as { table?: string }).table);
    if (!tableParsed.success) {
      return reply.code(404).send({ error: 'NOT_FOUND', message: 'Unknown table.' });
    }
    const rowParsed = TABLE_SCHEMAS[tableParsed.data].safeParse(request.body);
    if (!rowParsed.success) {
      return reply.code(400).send({
        error: 'VALIDATION_ERROR',
        message: rowParsed.error.issues[0]?.message ?? 'Invalid entity payload.',
      });
    }
    const body = rowParsed.data;
    const userId = request.authUser!.sub;
    const payload =
      tableParsed.data === 'transactions'
        ? normalizeTransactionForWrite(receiptStorage, userId, body)
        : body;
    const stored = await store.upsertTableRow(
      userId,
      tableParsed.data as SyncEntityTable,
      payload,
    );
    await invalidateUserTableCache(userId);
    const item =
      tableParsed.data === 'transactions'
        ? await hydrateTransactionForRead(receiptStorage, userId, stored)
        : stored;
    return reply.send({ item });
  });

  app.delete('/v1/data/:table/:id', { preHandler: requireAuth }, async (request, reply) => {
    const params = request.params as { table?: string; id?: string };
    const tableParsed = TABLE_ENUM.safeParse(params.table);
    if (!tableParsed.success || !params.id) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Invalid table or id.' });
    }
    const userId = request.authUser!.sub;
    const soft = (request.query as { soft?: string }).soft === 'true';

    // Best-effort cleanup of stored receipts when hard-deleting a transaction or wallet.
    if (!soft && (tableParsed.data === 'transactions' || tableParsed.data === 'accounts')) {
      try {
        if (tableParsed.data === 'accounts') {
          await receiptStorage.deleteAllForAccount(userId, params.id).catch(() => {});
        } else {
          const allTxs = await store.listTable(userId, 'transactions');
          const match = allTxs.find((t) => String(t.id ?? '') === params.id);
          const key =
            match && typeof match.receipt_url === 'string'
              ? receiptStorage.extractKey(match.receipt_url)
              : null;
          if (key && key.startsWith(`${receiptStorage.cleanSegment(userId)}/`)) {
            await receiptStorage.deleteObject(key).catch(() => {});
          }
        }
      } catch {
        // Ignore storage cleanup errors so database deletion always succeeds.
      }
    }

    await store.deleteTableRow(
      userId,
      tableParsed.data as SyncEntityTable,
      params.id,
      soft,
    );
    await invalidateUserTableCache(userId);
    return reply.send({ ok: true });
  });
}
