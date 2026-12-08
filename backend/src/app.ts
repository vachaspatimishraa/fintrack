import Fastify, { type FastifyInstance } from 'fastify';
import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import type { AppEnv } from './config/env.js';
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
}

export async function buildApp(options: BuildAppOptions): Promise<FastifyInstance> {
  const { env, store } = options;
  const app = Fastify({
    logger: env.NODE_ENV === 'development',
    bodyLimit: 12 * 1024 * 1024, // 12 MiB for sync batches & receipt uploads
  });

  await app.register(cors, { origin: true });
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

  return app;
}
