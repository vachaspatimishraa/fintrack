import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { AppEnv } from '../config/env.js';
import { createRequireAuth } from '../middleware/auth.js';
import { ReceiptStorageService } from '../services/receipt-storage.js';
import type { FinTrackStore } from '../store/data-store.js';
import type { SyncEntityTable } from '../types/models.js';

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
    transaction_date: z.string().regex(/^\d{4}-\d{2}-\d{2}/, 'Invalid transaction_date format.'),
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
}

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
  const { env, store } = deps;
  const receiptStorage = deps.receiptStorage ?? new ReceiptStorageService(env);
  const requireAuth = createRequireAuth(env);

  // Batch delta push (parents before children in one transaction)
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
    const batch = {
      ...parsed.data,
      transactions: parsed.data.transactions?.map((tx) =>
        normalizeTransactionForWrite(receiptStorage, userId, tx),
      ),
    };

    await store.pushSyncBatch(userId, batch);
    return reply.send({ ok: true, syncedAt: new Date().toISOString() });
  });

  // Incremental delta pull (?since=<ISO8601>&limit=<1..5000>)
  app.get('/v1/sync/pull', { preHandler: requireAuth }, async (request, reply) => {
    const query = request.query as { since?: string; limit?: string };
    const since =
      query.since && !Number.isNaN(Date.parse(query.since)) ? query.since : null;
    const rawLimit = query.limit ? Number.parseInt(query.limit, 10) : NaN;
    const limit =
      Number.isFinite(rawLimit) && rawLimit > 0 ? Math.min(rawLimit, 5000) : undefined;
    const userId = request.authUser!.sub;
    const result = await store.pullSyncDelta(userId, since, limit ? { limit } : undefined);
    const transactions = await Promise.all(
      result.transactions.map((tx) => hydrateTransactionForRead(receiptStorage, userId, tx)),
    );
    return reply.send({ ...result, transactions });
  });

  // Direct REST CRUD helpers per table
  app.get('/v1/data/:table', { preHandler: requireAuth }, async (request, reply) => {
    const tableParsed = TABLE_ENUM.safeParse((request.params as { table?: string }).table);
    if (!tableParsed.success) {
      return reply.code(404).send({ error: 'NOT_FOUND', message: 'Unknown table.' });
    }
    const userId = request.authUser!.sub;
    const rawItems = await store.listTable(
      userId,
      tableParsed.data as SyncEntityTable,
    );
    const items =
      tableParsed.data === 'transactions'
        ? await Promise.all(
            rawItems.map((tx) => hydrateTransactionForRead(receiptStorage, userId, tx)),
          )
        : rawItems;
    return reply.send({ items });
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
    const soft = (request.query as { soft?: string }).soft === 'true';
    await store.deleteTableRow(
      request.authUser!.sub,
      tableParsed.data as SyncEntityTable,
      params.id,
      soft,
    );
    return reply.send({ ok: true });
  });
}
