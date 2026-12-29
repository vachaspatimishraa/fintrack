import crypto from 'node:crypto';
import { promisify } from 'node:util';
import zlib from 'node:zlib';
import Fastify, { type FastifyInstance } from 'fastify';
import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import type { AppEnv } from './config/env.js';
import { registerAdminRoutes } from './routes/admin.js';
import { registerAuthRoutes } from './routes/auth.js';
import { registerReceiptRoutes } from './routes/receipts.js';
import { registerSyncRoutes } from './routes/sync.js';
import { CacheService } from './services/cache.js';
import {
  OAuthGoogleTokenVerifier,
  type GoogleTokenVerifier,
} from './services/google-verifier.js';
import { BackgroundJobQueue } from './services/job-queue.js';
import { OtpDeliveryService } from './services/otp-delivery.js';
import { ReceiptStorageService } from './services/receipt-storage.js';
import type { FinTrackStore } from './store/data-store.js';
import { LatencyMetricsCollector } from './utils/metrics.js';
import {
  formatTraceparent,
  parseOrCreateTraceContext,
  TraceExporter,
  type TraceContext,
} from './utils/tracing.js';

const brotliCompressAsync = promisify(zlib.brotliCompress);
const MIN_COMPRESS_BYTES = 1024;
const COMPRESSIBLE_CT_RE =
  /^(?:application\/json|text\/|application\/javascript|application\/xml|image\/svg\+xml)/i;

const requestStartMap = new WeakMap<object, { hrStart: bigint; unixNano: string; trace: TraceContext }>();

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
  const metrics = new LatencyMetricsCollector();
  const cache = new CacheService(env.REDIS_URL);
  const jobQueue = new BackgroundJobQueue();
  const tracer = new TraceExporter(env.OTEL_EXPORTER_OTLP_ENDPOINT);
  const app = Fastify({
    trustProxy: true,
    genReqId: (req) => {
      const incoming = req.headers['x-request-id'];
      if (typeof incoming === 'string' && incoming.trim() && incoming.length <= 128) {
        return incoming.trim();
      }
      return crypto.randomUUID();
    },
    logger:
      env.NODE_ENV === 'development'
        ? true
        : env.NODE_ENV === 'production'
          ? { level: 'warn' }
          : false,
    bodyLimit: 12 * 1024 * 1024, // 12 MiB for sync batches & receipt uploads
  });

  app.addHook('onRequest', async (request, reply) => {
    const trace = parseOrCreateTraceContext(request.headers['traceparent']);
    const unixNano = (BigInt(Date.now()) * 1_000_000n).toString();
    requestStartMap.set(request, { hrStart: process.hrtime.bigint(), unixNano, trace });
    reply.header('x-request-id', request.id);
    reply.header('x-trace-id', trace.traceId);
    reply.header('traceparent', formatTraceparent(trace));
  });

  app.addHook('onResponse', async (request, reply) => {
    const meta = requestStartMap.get(request);
    if (!meta) return;
    const durationMs = Number(process.hrtime.bigint() - meta.hrStart) / 1e6;
    const endUnixNano = (BigInt(meta.unixNano) + BigInt(Math.round(durationMs * 1_000_000))).toString();
    const routeTemplate = request.routeOptions?.url ?? request.url.split('?')[0];
    const routeKey = `${request.method} ${routeTemplate}`;
    metrics.record(routeKey, durationMs, reply.statusCode);
    tracer.recordSpan({
      traceId: meta.trace.traceId,
      spanId: meta.trace.spanId,
      parentSpanId: meta.trace.parentSpanId,
      name: routeKey,
      startTimeUnixNano: meta.unixNano,
      endTimeUnixNano: endUnixNano,
      statusCode: reply.statusCode >= 500 ? 'ERROR' : 'OK',
      attributes: {
        'http.method': request.method,
        'http.route': routeTemplate,
        'http.status_code': reply.statusCode,
        'http.request_id': request.id,
        'fintrack.duration_ms': Number(durationMs.toFixed(2)),
      },
    });

    if (env.NODE_ENV !== 'test') {
      const level = reply.statusCode >= 500 ? 'ERROR' : reply.statusCode >= 400 ? 'WARN' : 'INFO';
      if (level !== 'INFO' || env.NODE_ENV === 'development') {
        request.log.info({
          event: 'http_request',
          level,
          requestId: request.id,
          traceId: meta.trace.traceId,
          method: request.method,
          route: routeTemplate,
          statusCode: reply.statusCode,
          durationMs: Number(durationMs.toFixed(2)),
        });
      }
    }
  });

  app.addHook('onSend', async (request, reply, payload) => {
    if (reply.getHeader('content-encoding')) return payload;
    const acceptEncoding = String(request.headers['accept-encoding'] ?? '');
    if (!/\bbr\b/i.test(acceptEncoding)) return payload;

    const contentType = String(reply.getHeader('content-type') ?? '');
    if (!COMPRESSIBLE_CT_RE.test(contentType)) return payload;

    if (typeof payload !== 'string' && !Buffer.isBuffer(payload)) return payload;
    const rawBuffer = Buffer.isBuffer(payload) ? payload : Buffer.from(payload, 'utf8');
    if (rawBuffer.byteLength < MIN_COMPRESS_BYTES) return payload;

    const compressed = await brotliCompressAsync(rawBuffer, {
      params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 4 },
    });
    if (compressed.byteLength >= rawBuffer.byteLength) return payload;

    reply.header('Content-Encoding', 'br');
    reply.header('Vary', 'Accept-Encoding');
    reply.header('Content-Length', String(compressed.byteLength));
    return compressed;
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

  app.get('/health/metrics', async () => ({
    ...metrics.snapshot(),
    cache: {
      mode: cache.isRedisEnabled ? 'redis' : 'memory',
      circuitState: cache.circuitState,
    },
    jobs: (() => {
      const s = jobQueue.summary();
      return {
        pending: s.pending,
        running: s.running,
        completed: s.completed,
        failed: s.failed,
      };
    })(),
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
  await registerSyncRoutes(app, { env, store, receiptStorage, cache, jobQueue });
  await registerReceiptRoutes(app, { env, storage: receiptStorage });
  await registerAdminRoutes(app, { env, store, receiptStorage, jobQueue });

  return app;
}
