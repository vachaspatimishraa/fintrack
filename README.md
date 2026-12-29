<div align="center">
  <img src="frontend/assets/images/logo.png" alt="FinTrack logo" width="100" />

# FinTrack

### Offline-First Personal Finance & Analytics — Developed by Elvyntra

Track multi-wallet balances, Cash In / Cash Out transactions, budgets, savings goals, receipts, and analytics offline-first with **Isar**, backed by a **Node.js + Fastify + PostgreSQL** API and paired with standalone **Admin Web & Android Console** apps.

[![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Node.js](https://img.shields.io/badge/Node.js-22+-339933?logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16+-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](#license)

</div>

---

## Repository Layout

```text
fintrack/
├── frontend/      # FinTrack user app (Flutter — Android, desktop, iOS)
├── admin_app/     # FinTrack Admin mobile app (Flutter — Android APK)
├── admin/         # FinTrack Admin web console (zero-dependency HTML/CSS/JS)
├── backend/       # REST API (Node.js, Fastify, PostgreSQL, Redis fallback cache)
└── render.yaml    # Infrastructure blueprint (API + Admin static site)
```

---

## Key Features

### FinTrack App (`frontend/`)
- **Offline-First Multi-Wallet Ledger:** Manage wallets, Cash In / Cash Out entries, custom categories, receipts, search (debounced with stale-request protection), filters, and analytics locally in Isar.
- **Date Preservation & Cascade Deletes:** Editing past transactions preserves their original transaction date and time across local storage and cloud sync. Deleting a wallet or transaction cascades linked transactions and cleans up stored receipts across both local and backend databases.
- **Budgets, Goals & Reports:** Category/overall budgets, savings goal forecasting, financial health insights, PDF/Excel/CSV exports, and responsive light/dark/AMOLED themes.
- **Authentication & Sync:** Google Sign-In, Email/Phone + Password login, Email OTP verification, rotating refresh tokens, and ordered batched delta sync (`POST /v1/sync/push`, `GET /v1/sync/pull`).
- **Device Security & Widgets:** Biometric/PIN lock, secure token storage, Android home screen Quick-Add widget, and English/Hindi localization.

### FinTrack Admin (`admin/` & `admin_app/`)
- **Admin Login:** Sign in with administrator credentials against any configured backend URL (no live URLs or credentials committed to source).
- **User Management:** View system stats, search users (debounced), paginate, create/edit users, revoke active sessions, and permanently delete users with full cascade cleanup.
- **System Health & Observability:** Inspect `/health`, `/health/ready`, rolling `p50`/`p95`/`p99` route latencies from `/health/metrics`, cache circuit-breaker status, and background jobs (`/v1/admin/jobs`).

### Backend API (`backend/`)
- **Security:** Native **Argon2id** password hashing (with legacy `scrypt` verification), strict Zod validation, parameterized PostgreSQL queries, rate limiting, CORS allowlist, login lockout guard, and receipt magic-byte validation.
- **Performance & Reliability:** Optional **Redis** caching with circuit-breaker fallback, Brotli response compression, `Idempotency-Key` support on sync pushes, W3C `traceparent` / `x-request-id` tracing (optional OTLP export), background job queue with retries, pagination, automated backup script (`npm run backup`), and horizontal scaling configs (`docker-compose.scale.yml`, `nginx.conf`).

---

## Getting Started

### 1. Backend (`backend/`)

```bash
cd backend
cp .env.example .env
npm install
npm run build
npm run dev
```

*(Configure `DATABASE_URL`, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `RECEIPT_SIGNING_SECRET`, `ADMIN_EMAIL`, `ADMIN_PASSWORD`, `ALLOWED_ORIGINS`, and optional `REDIS_URL`, `OTEL_EXPORTER_OTLP_ENDPOINT`, and S3 variables in `.env`.)*

### 2. FinTrack User App (`frontend/`)

```bash
cd frontend
flutter pub get
flutter build apk --release \
  --dart-define=API_BASE_URL=https://api.example.com \
  --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

### 3. FinTrack Admin Web Console (`admin/`)

```bash
cd admin
API_BASE_URL=https://api.example.com npm start
```

### 4. FinTrack Admin Android APK (`admin_app/`)

```bash
cd admin_app
flutter pub get
flutter build apk --release \
  --dart-define=ADMIN_API_BASE_URL=https://api.example.com
```

*(The Backend API URL can also be entered or changed directly on the Admin sign-in screen.)*

---

## Verification

```bash
# Backend build & tests
cd backend && npm run build && npm test

# Admin web syntax & config build
cd admin && npm run check && npm run build

# Flutter apps
cd frontend && flutter analyze --no-pub && flutter test --no-pub
cd admin_app && flutter analyze --no-pub
```

## CI/CD Secrets

`.github/workflows/release.yml` reads environment configuration strictly from repository secrets or variables:
- `API_BASE_URL`
- `GOOGLE_WEB_CLIENT_ID`
- Optional Android signing: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`

## Developer

Developed by **Elvyntra** — authored by **Vachaspati Mishra**.

## License

Licensed under the MIT License.
