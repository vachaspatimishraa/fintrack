import Fastify, { type FastifyInstance } from 'fastify';
import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import type { AppEnv } from './config/env.js';
import { registerAdminRoutes } from './routes/admin.js';
import { registerAuthRoutes } from './routes/auth.js';
import { registerReceiptRoutes } from './routes/receipts.js';
import { registerSyncRoutes } from './routes/sync.js';
import {
  OAuthGoogleTokenVerifier,
  type GoogleTokenVerifier,
} from './services/google-verifier.js';
import { OtpDeliveryService } from './services/otp-delivery.js';
import { ReceiptStorageService } from './services/receipt-storage.js';
import type { FinTrackStore } from './store/data-store.js';

export interface BuildAppOptions {
  env: AppEnv;
  store: FinTrackStore;
  googleVerifier?: GoogleTokenVerifier;
  otpDelivery?: OtpDeliveryService;
  receiptStorage?: ReceiptStorageService;
  checkReady?: () => Promise<boolean>;
}

export async function buildApp(options: BuildAppOptions): Promise<FastifyInstance> {
  const { env, store } = options;
  const app = Fastify({
    trustProxy: true,
    logger:
      env.NODE_ENV === 'development'
        ? true
        : env.NODE_ENV === 'production'
          ? { level: 'warn' }
          : false,
    bodyLimit: 12 * 1024 * 1024, // 12 MiB for sync batches & receipt uploads
  });

  const allowedOrigins = new Set<string>();
  try {
    allowedOrigins.add(new URL(env.APP_BASE_URL).origin);
  } catch {
    // Ignore malformed APP_BASE_URL; Zod already enforces valid URL.
  }
  for (const rawOrigin of env.ALLOWED_ORIGINS.split(',')) {
    const trimmed = rawOrigin.trim();
    if (trimmed) {
      try {
        allowedOrigins.add(new URL(trimmed).origin);
      } catch {
        // Ignore invalid origin entries.
      }
    }
  }

  await app.register(cors, {
    credentials: false,
    origin: (origin, cb) => {
      // Allow non-browser / same-origin requests with no Origin header.
      if (!origin) {
        cb(null, true);
        return;
      }
      if (allowedOrigins.has(origin)) {
        cb(null, true);
        return;
      }
      if (env.NODE_ENV !== 'production') {
        try {
          const parsed = new URL(origin);
          if (parsed.hostname === 'localhost' || parsed.hostname === '127.0.0.1') {
            cb(null, true);
            return;
          }
        } catch {
          // Reject malformed Origin.
        }
      }
      cb(null, false);
    },
  });
  await app.register(helmet);
  if (env.NODE_ENV !== 'test') {
    await app.register(rateLimit, {
      max: 120,
      timeWindow: '1 minute',
    });
  }

  app.get('/health', async () => ({
    status: 'ok',
    service: 'fintrack-backend',
    timestamp: new Date().toISOString(),
  }));

  app.get('/health/ready', async (_request, reply) => {
    if (!options.checkReady) {
      return reply.send({
        status: 'ready',
        storage: env.STORAGE_MODE,
        timestamp: new Date().toISOString(),
      });
    }
    try {
      const ok = await options.checkReady();
      if (!ok) {
        return reply.code(503).send({ status: 'degraded' });
      }
      return reply.send({
        status: 'ready',
        storage: env.STORAGE_MODE,
        timestamp: new Date().toISOString(),
      });
    } catch {
      return reply.code(503).send({ status: 'degraded' });
    }
  });

  const googleVerifier =
    options.googleVerifier ?? new OAuthGoogleTokenVerifier(env.GOOGLE_WEB_CLIENT_ID);
  const otpDelivery = options.otpDelivery ?? new OtpDeliveryService(env);
  const receiptStorage = options.receiptStorage ?? new ReceiptStorageService(env);

  await registerAuthRoutes(app, {
    env,
    store,
    googleVerifier,
    otpDelivery,
    receiptStorage,
  });
  await registerSyncRoutes(app, { env, store, receiptStorage });
  await registerReceiptRoutes(app, { env, storage: receiptStorage });
  await registerAdminRoutes(app, { env, store, receiptStorage });

  return app;
}
