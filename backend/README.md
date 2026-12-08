# FinTrack Backend (Node.js + Fastify + PostgreSQL)

Custom REST API for FinTrack (developed by **Elvyntra**) supporting:

- **Google Sign-In** (ID token verification via Google Web Client ID)
- **Email / Phone + Password Login** (`scrypt` hashed passwords)
- **Account Creation with Phone & Email OTP** (`POST /v1/auth/otp/request`, `POST /v1/auth/register`, `POST /v1/auth/otp/verify`)
- **Forgot & Reset Password via OTP** (`POST /v1/auth/password/forgot`, `POST /v1/auth/password/reset`)
- **Rotating Refresh Tokens & Account Erasure** (`DELETE /v1/account`)
- **Delta Batch Sync** (`POST /v1/sync/push`, `GET /v1/sync/pull?since=`)
- **Private Receipt Storage** (local signed URLs or S3 / Cloudflare R2 presigned URLs)

## Quick Start

```bash
cp .env.example .env
docker compose up -d postgres
npm install
npm run migrate
npm run dev
```

Or run the full stack via Docker:

```bash
docker compose up --build
```

## Verify Tests & Build

```bash
npm run build
npm test
```

## One-Time Migration from Supabase

After provisioning PostgreSQL (via `docker compose up -d postgres` or `sudo apt install postgresql`) and setting `DATABASE_URL`, `SUPABASE_URL`, `SUPABASE_DB_URL`, and `SUPABASE_SERVICE_ROLE_KEY` in `backend/.env`:

```bash
# 1. Inspect source row counts, schemas, and receipt bucket size without writing
npm run migrate:supabase -- --dry-run

# 2. Run idempotent live migration (users, financial tables, receipt files, URL rewrite)
npm run migrate:supabase
```
