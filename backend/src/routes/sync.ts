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
      accounts: z.array(z.record(z.unknown())).optional(),
      categories: z.array(z.record(z.unknown())).optional(),
      budgets: z.array(z.record(z.unknown())).optional(),
      goals: z.array(z.record(z.unknown())).optional(),
      transactions: z.array(z.record(z.unknown())).optional(),
      deletes: z
        .array(
          z.object({
            table: TABLE_ENUM,
            id: z.string().min(1),
          }),
        )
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

  // Incremental delta pull (?since=<ISO8601>)
  app.get('/v1/sync/pull', { preHandler: requireAuth }, async (request, reply) => {
    const query = request.query as { since?: string };
    const since =
      query.since && !Number.isNaN(Date.parse(query.since)) ? query.since : null;
    const userId = request.authUser!.sub;
    const result = await store.pullSyncDelta(userId, since);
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
    const body = request.body as Record<string, unknown> | undefined;
    if (!body || !body.id) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Payload missing id.' });
    }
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
