import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { AppEnv } from '../config/env.js';
import { createRequireAuth } from '../middleware/auth.js';
import type { ReceiptStorageService } from '../services/receipt-storage.js';

export interface ReceiptRouteDeps {
  env: AppEnv;
  storage: ReceiptStorageService;
}

export async function registerReceiptRoutes(
  app: FastifyInstance,
  deps: ReceiptRouteDeps,
): Promise<void> {
  const { env, storage } = deps;
  const requireAuth = createRequireAuth(env);

  // Accept raw binary uploads for local disk storage mode cleanly
  app.addContentTypeParser(
    ['image/jpeg', 'image/png', 'application/octet-stream'],
    { parseAs: 'buffer' },
    (_req, body, done) => {
      done(null, body);
    },
  );

  app.post('/v1/receipts/presign-upload', { preHandler: requireAuth }, async (request, reply) => {
    const schema = z.object({
      accountId: z.string().min(1),
      year: z.string().min(4),
      month: z.string().min(1),
      transactionUuid: z.string().min(1),
      ext: z.enum(['jpg', 'png']).default('jpg'),
    });
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Invalid receipt metadata.' });
    }

    const userId = request.authUser!.sub;
    const key = storage.buildKey(
      userId,
      parsed.data.accountId,
      parsed.data.year,
      parsed.data.month,
      parsed.data.transactionUuid,
      parsed.data.ext,
    );
    const contentType = parsed.data.ext === 'png' ? 'image/png' : 'image/jpeg';
    const result = await storage.createPresignedUpload(key, contentType);
    return reply.send(result);
  });

  app.put('/v1/receipts/upload', { preHandler: requireAuth }, async (request, reply) => {
    const query = request.query as { key?: string };
    const key = query.key;
    const userId = request.authUser!.sub;
    if (!key || !key.startsWith(`${userId}/`)) {
      return reply.code(403).send({ error: 'FORBIDDEN', message: 'Invalid receipt upload key.' });
    }
    const body = request.body;
    if (!Buffer.isBuffer(body) || body.length === 0) {
      return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Empty image payload.' });
    }
    await storage.writeLocalObject(key, body);
    const downloadUrl = await storage.createSignedDownloadUrl(key);
    return reply.send({ ok: true, key, downloadUrl });
  });

  app.get('/v1/receipts/signed-url', { preHandler: requireAuth }, async (request, reply) => {
    const query = request.query as { key?: string };
    const key = query.key;
    const userId = request.authUser!.sub;
    if (!key || !key.startsWith(`${userId}/`)) {
      return reply.code(403).send({ error: 'FORBIDDEN', message: 'Unauthorized receipt key.' });
    }
    const url = await storage.createSignedDownloadUrl(key);
    return reply.send({ url });
  });

  app.get('/v1/receipts/file', async (request, reply) => {
    const query = request.query as { key?: string; exp?: string; sig?: string };
    if (!query.key || !query.exp || !query.sig) {
      return reply.code(400).send({ error: 'BAD_REQUEST', message: 'Missing signed params.' });
    }
    try {
      const bytes = await storage.readLocalObject(query.key, Number(query.exp), query.sig);
      const isPng = query.key.toLowerCase().endsWith('.png');
      reply.header('Content-Type', isPng ? 'image/png' : 'image/jpeg');
      return reply.send(bytes);
    } catch {
      return reply.code(403).send({ error: 'FORBIDDEN', message: 'Invalid or expired receipt link.' });
    }
  });

  app.delete('/v1/receipts', { preHandler: requireAuth }, async (request, reply) => {
    const query = request.query as { key?: string };
    const userId = request.authUser!.sub;
    if (!query.key || !query.key.startsWith(`${userId}/`)) {
      return reply.code(403).send({ error: 'FORBIDDEN', message: 'Unauthorized receipt key.' });
    }
    await storage.deleteObject(query.key);
    return reply.send({ ok: true });
  });
}
