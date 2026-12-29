import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { z } from 'zod';

const envSchema = z.object({
  PORT: z.coerce.number().int().positive().default(8080),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  APP_BASE_URL: z.string().url().default('http://localhost:8080'),
  DATABASE_URL: z.string().default(''),
  DATABASE_SSL: z.enum(['auto', 'true', 'false', 'no-verify']).default('auto'),
  JWT_ACCESS_SECRET: z.string().min(16),
  JWT_REFRESH_SECRET: z.string().min(16),
  RECEIPT_SIGNING_SECRET: z.string().min(16),
  ACCESS_TOKEN_TTL_SECONDS: z.coerce.number().int().positive().default(900),
  REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().positive().default(3650),
  PG_POOL_MAX: z.coerce.number().int().min(1).max(200).default(20),
  PG_STATEMENT_TIMEOUT_MS: z.coerce.number().int().min(1000).max(120000).default(30000),
  AUTH_CLEANUP_INTERVAL_MS: z.coerce.number().int().min(60000).default(3600000),
  REDIS_URL: z.string().default(''),
  OTEL_EXPORTER_OTLP_ENDPOINT: z.string().default(''),
  GOOGLE_WEB_CLIENT_ID: z.string().default(''),
  SMTP_HOST: z.string().default(''),
  SMTP_PORT: z.coerce.number().int().positive().default(587),
  SMTP_SECURE: z
    .string()
    .optional()
    .transform((v) => v === 'true'),
  SMTP_USER: z.string().default(''),
  SMTP_PASS: z.string().default(''),
  SMTP_FROM: z.string().default('FinTrack <no-reply@example.com>'),
  BREVO_API_KEY: z.string().default(''),
  TWILIO_ACCOUNT_SID: z.string().default(''),
  TWILIO_AUTH_TOKEN: z.string().default(''),
  TWILIO_FROM_NUMBER: z.string().default(''),
  STORAGE_MODE: z.enum(['local', 's3']).default('local'),
  LOCAL_UPLOAD_DIR: z.string().default('./uploads/receipts'),
  LOCAL_STORE_FILE: z.string().default('./data/local-store.json'),
  S3_BUCKET: z.string().default(''),
  S3_REGION: z.string().default('auto'),
  S3_ENDPOINT: z.string().default(''),
  S3_ACCESS_KEY_ID: z.string().default(''),
  S3_SECRET_ACCESS_KEY: z.string().default(''),
  ALLOW_DEV_OTP_ECHO: z
    .string()
    .optional()
    .transform((v) => v === 'true'),
  ADMIN_EMAIL: z.string().default(''),
  ADMIN_PASSWORD: z.string().default(''),
  ADMIN_JWT_SECRET: z.string().default(''),
  ALLOWED_ORIGINS: z.string().default(''),
});

export type AppEnv = z.infer<typeof envSchema>;

/** Loads KEY=VALUE pairs from an env file without overriding already-set variables. */
export function loadEnvFileSync(filePath: string): void {
  if (!fs.existsSync(filePath)) return;
  const raw = fs.readFileSync(filePath, 'utf8');
  for (const rawLine of raw.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eqIdx = line.indexOf('=');
    if (eqIdx <= 0) continue;
    const key = line.slice(0, eqIdx).trim();
    let value = line.slice(eqIdx + 1).trim();
    if (
      (value.startsWith('"') && value.endsWith('"')) ||
      (value.startsWith("'") && value.endsWith("'"))
    ) {
      value = value.slice(1, -1);
    }
    if (!(key in process.env) || !process.env[key]) {
      process.env[key] = value;
    }
  }
}

/** Loads backend/.env, frontend/.env, then workspace root .env if present. */
export function loadDefaultBackendEnvFiles(): void {
  const dir = path.dirname(fileURLToPath(import.meta.url));
  const backendRoot = path.resolve(dir, '../..');
  const repoRoot = path.resolve(backendRoot, '..');
  loadEnvFileSync(path.join(backendRoot, '.env'));
  loadEnvFileSync(path.join(repoRoot, 'frontend', '.env'));
  loadEnvFileSync(path.join(repoRoot, '.env'));
}

export function loadEnv(source: Record<string, string | undefined> = process.env): AppEnv {
  const effectiveSource =
    source.NODE_ENV === 'test'
      ? {
          ...source,
          JWT_ACCESS_SECRET: source.JWT_ACCESS_SECRET || crypto.randomBytes(32).toString('hex'),
          JWT_REFRESH_SECRET: source.JWT_REFRESH_SECRET || crypto.randomBytes(32).toString('hex'),
          RECEIPT_SIGNING_SECRET:
            source.RECEIPT_SIGNING_SECRET || crypto.randomBytes(32).toString('hex'),
        }
      : source;
  const parsed = envSchema.parse(effectiveSource);
  if (parsed.NODE_ENV === 'production') {
    if (!parsed.DATABASE_URL) {
      throw new Error('DATABASE_URL is required in production.');
    }
    if (parsed.ALLOW_DEV_OTP_ECHO) {
      throw new Error('ALLOW_DEV_OTP_ECHO cannot be enabled in production.');
    }
  }
  return parsed;
}
