<div align="center">
  <img src="frontend/assets/images/logo.png" alt="FinTrack logo" width="110" />

# FinTrack

### Offline-First Personal Finance & Analytics — Developed by Elvyntra

Manage multi-wallet accounts, transactions, budgets, savings goals, analytics, and reports offline-first with Isar — backed by a custom Node.js + Fastify + PostgreSQL API supporting Google Sign-In, Email/Phone + Password login, Email OTP verification (2.5-minute cooldown via Brevo API / SMTP), receipt vault storage, and batched delta sync.

[![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Node.js](https://img.shields.io/badge/Node.js-22.x-339933?logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Neon_16+-4169E1?logo=postgresql&logoColor=white)](https://neon.tech)
[![Release](https://img.shields.io/badge/Release-v1.0.0+2007-success)](https://github.com/vachaspatimishraa/fintrack/releases/latest)
[![Tests](https://img.shields.io/badge/Tests-366%20Flutter%20%2B%2010%20Backend-brightgreen)](#verification)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](#license)

<br />

[![Download FinTrack APK](https://img.shields.io/badge/Download_APK-Android_Universal-16A34A?style=for-the-badge&logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-universal-release.apk)
&nbsp;
[![All Platform Builds](https://img.shields.io/badge/GitHub-All_Downloads-1F2937?style=for-the-badge&logo=github&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest)

</div>

---

## Download

Download the latest **`FinTrack v1.0.0+2007`** multi-platform builds from the [FinTrack Latest GitHub Release](https://github.com/vachaspatimishraa/fintrack/releases/latest) (automated via [release.yml](.github/workflows/release.yml)):

| Platform | Target Architecture | Format | Size | Download |
| --- | --- | --- | ---: | --- |
| **Android (Recommended)** | 64-bit ARM (`arm64-v8a`) | APK | 32.64 MiB | [![Download arm64-v8a](https://img.shields.io/badge/Download-arm64--v8a-16A34A?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-arm64-v8a-release.apk) |
| **Android (32-bit ARM)** | 32-bit ARM (`armeabi-v7a`) | APK | 30.81 MiB | [![Download armeabi-v7a](https://img.shields.io/badge/Download-armeabi--v7a-2563EB?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-armeabi-v7a-release.apk) |
| **Android (`x86_64`)** | Emulators & x86_64 tablets | APK | 34.36 MiB | [![Download x86_64](https://img.shields.io/badge/Download-x86__64-7C3AED?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-x86_64-release.apk) |
| **Android (Universal)** | `arm64-v8a`, `armeabi-v7a`, `x86_64` | APK | 80.09 MiB | [![Download Universal](https://img.shields.io/badge/Download-Universal_APK-0F766E?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-universal-release.apk) |
| **Android (Play Store)** | All ABIs | AAB | 77.13 MiB | [![Download AAB](https://img.shields.io/badge/Download-App_Bundle-059669?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-release.aab) |
| **Windows** | `x86_64` | `.zip` | 20.49 MiB | [![Download Windows](https://img.shields.io/badge/Download-Windows_x86__64-0078D4?logo=windows&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-windows-x86_64.zip) |
| **Linux** | `x86_64` | `.tar.gz` | 18.06 MiB | [![Download Linux](https://img.shields.io/badge/Download-Linux_x86__64-FCC624?logo=linux&logoColor=black)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-linux-x86_64.tar.gz) |
| **macOS** | Universal (`arm64` + `x86_64`) | `.zip` | 30.18 MiB | [![Download macOS](https://img.shields.io/badge/Download-macOS_Universal-000000?logo=apple&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-macos-universal.zip) |
| **iOS & iPadOS** | `arm64` (unsigned) | `.ipa` | 17.48 MiB | [![Download iOS/iPadOS](https://img.shields.io/badge/Download-iOS_%2F_iPadOS_IPA-0D96F6?logo=apple&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/latest/download/FinTrack-ios-ipados-unsigned.ipa) |

> **Platform Notes:**
> - **Android**: Use `FinTrack-arm64-v8a-release.apk` on modern 64-bit phones/tablets, or `FinTrack-universal-release.apk` if unsure. Includes native Google Sign-In with automatic Chrome OAuth deep-link fallback (`fintrack://auth/callback`).
> - **Windows & Linux**: Extract the archive (`FinTrack-windows-x86_64.zip` or `FinTrack-linux-x86_64.tar.gz`) and launch `fintrack`.
> - **macOS**: Extract `FinTrack-macos-universal.zip` (Apple Silicon + Intel) and move `fintrack.app` to Applications. Includes sandbox network client/server entitlements.
> - **iOS & iPadOS**: `FinTrack-ios-ipados-unsigned.ipa` is built with `--no-codesign` (`TARGETED_DEVICE_FAMILY = "1,2"`) and must be sideloaded or signed with an Apple Developer certificate.
> - **Web (`dart2js`)**: Omitted because Isar 3.x uses 64-bit schema integer literals and native FFI libraries not supported in browser JavaScript.

---

## Overview

**FinTrack** (developed by **Elvyntra**) is an offline-first personal finance, budgeting, goal forecasting, and analytics suite pairing a **Flutter (`frontend/`)** client with a **Node.js + Fastify + PostgreSQL (`backend/`)** cloud service deployed on Render + Neon.

Every core operation completes in local **Isar** first without requiring internet access or an account. When a user signs in or creates an account after using FinTrack offline, all local wallets, custom categories, budgets, savings goals, transactions, and receipt attachments are claimed, backed up in batches, and merged with cloud records — while signing out preserves all data locally on the device.

## Key Features

- **Offline-First Multi-Wallet Accounts**: Create, switch, rename, archive, and track wallet balances locally with zero blocking sync gates.
- **Transactions, Trash & Receipts**: Record **Cash In** / **Cash Out** entries with custom emoji/reordered categories, search, filters, undo/trash restore, and receipt photos stored durably via `receipt-key://` and signed URLs.
- **Budgets & Smart Alerts**: Overall and wallet-scoped category budgets with utilization progress, rollover/carry-forward, thresholds, and coaching insights.
- **Savings Goals (`GoalEngine`)**: Deterministic goal forecasting, milestone tracking, contribution history logs, and local reminder notifications.
- **Analytics & Financial Health**:
  - Income, Expense, Category, Calendar, Cash Flow, and Spending Trend views
  - On-device **Financial Health Score** & **AI Financial Insights**
  - Monthly, Yearly, and Custom Report builders
- **Isolate Exports & Local Backup (`ExportOptimizer`)**:
  - Offload **PDF**, **Excel (`.xlsx`)**, and **CSV** report exports to background Dart isolates (`max 50 MB`)
  - Manual JSON backup export, `sha256` verification, restore, and full data deletion controls
- **Multi-Channel Auth & Multi-Device Sync (`Brevo API` + `SMTP`)**:
  - **Google Sign-In** across all platforms (native Credential Manager on Android/iOS with automatic `fintrack://auth/callback` browser OAuth fallback, and loopback browser OAuth relay on Windows/macOS/Linux)
  - **Email/Phone + Password** sign-in (`scrypt` salted hashes) with simultaneous multi-device sessions and per-device logout isolation
  - **Email OTP** account registration & password reset with a **2.5-minute (150s) resend cooldown** across backend (`429 OTP_COOLDOWN`) and UI (`Resend (2:30)`)
  - Short-lived JWT access tokens + rotating SHA-256 refresh tokens + automatic foreground-resume delta sync
- **Batched Delta Sync & Supabase ETL**:
  - Ordered sync (`accounts` → `categories` → `budgets` → `goals` → `transactions`) via `POST /v1/sync/push` and `GET /v1/sync/pull`
  - Standalone Supabase-to-PostgreSQL data + receipt migration script (`backend/src/scripts/migrate-from-supabase.ts`)
- **Android Home Widgets & App Security**:
  - Native Android wallet summary & Quick-Add transaction widgets (`WalletWidgetProvider`)
  - Biometric / PIN app lock with recovery key (`flutter_secure_storage`), screenshot protection, `allowBackup="false"`, English & Hindi localization, and Material 3 light/dark/AMOLED/dynamic themes

## Architecture & Tech Stack

| Layer | Technologies |
| --- | --- |
| **Frontend Architecture** | Feature-first Clean Architecture (`domain/`, `data/`, `presentation/`) + Riverpod MVC |
| **Frontend Stack** | Flutter 3.47+, Dart 3.13+, `flutter_riverpod`, `go_router`, `http`, `google_sign_in`, `local_auth`, `flutter_secure_storage` |
| **Local Persistence** | Isar (`isar`, `isar_flutter_libs`) + `SharedPreferences` |
| **Backend API** | Node.js 22+, TypeScript 5.7, Fastify 5 (`@fastify/cors`, `@fastify/helmet`, `@fastify/rate-limit`), Zod |
| **Database & Email** | PostgreSQL (`pg`, Neon / Docker) + local JSON dev fallback, Brevo HTTP API (`xkeysib-*`) + Nodemailer SMTP (`2525`/`587` fallback), S3/R2 or local receipt vault |
| **Exports & UI** | `pdf`, `excel`, `share_plus`, Dart isolates, `dynamic_color`, responsive phone/tablet layouts, `Semantics` |
| **CI/CD & Hosting** | GitHub Actions multi-OS release workflow (`.github/workflows/release.yml`), Render Docker Blueprint (`render.yaml`) |

## Project Structure

```text
fintrack/
├── .github/workflows/
│   └── release.yml             # Multi-OS release CI (Android, Linux, macOS, iOS/iPadOS, Windows)
├── DEPLOYMENT.md               # Zero-cost Render + Neon + Brevo + GitHub Releases guide
├── render.yaml                 # Render Docker web service Blueprint
├── frontend/                   # Flutter app
│   ├── lib/
│   │   ├── core/               # Config, API client, Isar DB, JSON helpers, sync engine, router, themes
│   │   ├── features/           # accounts, analytics, auth, budget, goals, home, home_widgets,
│   │   │                       # onboarding, reports, settings, splash, sync, transactions
│   │   ├── shared/             # Adaptive layouts & shared UI widgets
│   │   └── main.dart
│   └── test/                   # 366 Flutter unit & widget tests
└── backend/                    # Node.js + Fastify + PostgreSQL API
    ├── Dockerfile              # Multi-stage Node 22 production container
    ├── sql/001_init.sql        # PostgreSQL schema & auto-migrations
    ├── src/
    │   ├── config/             # Zod-validated env loader
    │   ├── db/                 # PG pool & migration runner
    │   ├── migration/          # Idempotent Supabase Postgres + Storage ETL
    │   ├── routes/             # auth, sync, receipts endpoints
    │   ├── scripts/            # migrate-from-supabase CLI
    │   ├── services/           # Google verifier, Brevo API / SMTP OTP delivery, receipt storage
    │   └── store/              # PostgresFinTrackStore & MemoryFinTrackStore
    └── test/                   # 10 backend integration & ETL tests
```

## Getting Started

### 1. Run the Backend (`backend/`)

```bash
cd backend
cp .env.example .env
npm install
npm run build

# Optional: run PostgreSQL via Docker and apply schema
docker compose up -d postgres
npm run migrate

npm run dev
```

*(When `DATABASE_URL` is unset in local development, data persists in `backend/data/local-store.json` and receipts in `backend/uploads/receipts`.)*

To deploy free to **Render + Neon + Brevo**, follow [DEPLOYMENT.md](DEPLOYMENT.md).

### 2. Run & Build the Frontend (`frontend/`)

Configure `frontend/.env` for local development (or pass production `--dart-define` flags directly):

```env
API_BASE_URL=http://localhost:8080
GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

Run locally:

```bash
cd frontend
flutter pub get
flutter run --dart-define-from-file=.env
```

*(On Linux desktop, `libsecret-1-dev` is required; on USB-connected Android devices talking to `localhost:8080`, run `adb reverse tcp:8080 tcp:8080`.)*

Build production release binaries against your hosted backend:

```bash
cd frontend

# Split-per-ABI Release APKs (arm64-v8a, armeabi-v7a, x86_64)
flutter build apk --release --split-per-abi --no-pub \
  --dart-define=API_BASE_URL=https://fintrack-backend-agez.onrender.com \
  --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com

# Universal APK & Play Store App Bundle
flutter build apk --release --no-pub \
  --dart-define=API_BASE_URL=https://fintrack-backend-agez.onrender.com \
  --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
flutter build appbundle --release --no-pub \
  --dart-define=API_BASE_URL=https://fintrack-backend-agez.onrender.com \
  --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

## Verification

```bash
# Backend TypeScript build & tests (10/10 passing)
cd backend && npm run build && npm test

# Frontend analyzer & full unit/widget test suite (366/366 passing)
cd frontend && flutter analyze --no-pub && flutter test --no-pub
```

## Developer & Credits

Developed by **Elvyntra** — authored by **Vachaspati Mishra**.

- **Portfolio**: [vachaspatimishra.vercel.app](https://vachaspatimishra.vercel.app)
- **GitHub**: [github.com/vachaspatimishraa](https://github.com/vachaspatimishraa)
- **LinkedIn**: [linkedin.com/in/vachaspatimishra](https://www.linkedin.com/in/vachaspatimishra)

## License

This project is licensed under the MIT License.
