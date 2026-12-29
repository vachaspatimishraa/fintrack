import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { AppEnv } from '../config/env.js';
import { createRequireAuth } from '../middleware/auth.js';
import type { ReceiptStorageService } from '../services/receipt-storage.js';

export interface ReceiptRouteDeps {
  env: AppEnv;
  storage: ReceiptStorageService;
}

const MAX_RECEIPT_BYTES = 5 * 1024 * 1024; // 5 MiB

function detectImageType(bytes: Buffer): 'jpg' | 'png' | null {
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return 'jpg';
  }
  if (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  ) {
    return 'png';
  }
  return null;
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
    if (body.length > MAX_RECEIPT_BYTES) {
      return reply.code(413).send({
        error: 'PAYLOAD_TOO_LARGE',
        message: 'Receipt image exceeds the 5 MiB size limit.',
      });
    }
    const detectedType = detectImageType(body);
    if (!detectedType) {
      return reply.code(400).send({
        error: 'INVALID_IMAGE',
        message: 'Receipt file must be a valid JPEG or PNG image.',
      });
    }
    const expectedExt = key.toLowerCase().endsWith('.png')
      ? 'png'
      : key.toLowerCase().endsWith('.jpg') || key.toLowerCase().endsWith('.jpeg')
        ? 'jpg'
        : null;
    if (expectedExt !== detectedType) {
      return reply.code(400).send({
        error: 'IMAGE_EXTENSION_MISMATCH',
        message: 'Uploaded image bytes do not match the requested receipt file type.',
      });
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
