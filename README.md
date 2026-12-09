<div align="center">
  <img src="frontend/assets/images/logo.png" alt="FinTrack logo" width="110" />

# FinTrack

### Offline-First Personal Finance & Analytics — Developed by Elvyntra

Manage wallets, transactions, budgets, savings goals, analytics, and reports seamlessly offline, with Google Sign-In, Email/Phone + Password accounts, Email OTP verification, and automatic background cloud backup & restore.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Node.js](https://img.shields.io/badge/Node.js-22.x-339933?logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16+-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Release](https://img.shields.io/badge/Release-v1.0.0-success)](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack)
[![Tests](https://img.shields.io/badge/Tests-364%20Flutter%20%2B%209%20Backend-brightgreen)](#verification)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](#license)

<br />

[![Download FinTrack APK](https://img.shields.io/badge/Download_APK-Latest_Release_(Universal)-16A34A?style=for-the-badge&logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-universal-release.apk)
&nbsp;
[![View All Releases](https://img.shields.io/badge/GitHub-All_Downloads-1F2937?style=for-the-badge&logo=github&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack)

</div>

---

## Download

Download the latest builds from the [FinTrack GitHub Release](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack):

| Platform | Target Architecture | Package | Download |
| --- | --- | --- | --- |
| **Android (Recommended)** | 64-bit ARM (`arm64-v8a`) | APK | [![Download arm64-v8a](https://img.shields.io/badge/Download-arm64--v8a-16A34A?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-arm64-v8a-release.apk) |
| **Android (32-bit ARM)** | 32-bit ARM (`armeabi-v7a`) | APK | [![Download armeabi-v7a](https://img.shields.io/badge/Download-armeabi--v7a-2563EB?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-armeabi-v7a-release.apk) |
| **Android (`x86_64`)** | Emulators & x86_64 tablets | APK | [![Download x86_64](https://img.shields.io/badge/Download-x86__64-7C3AED?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-x86_64-release.apk) |
| **Android (Universal)** | `arm64-v8a`, `armeabi-v7a`, `x86_64` | APK | [![Download Universal](https://img.shields.io/badge/Download-Universal_APK-0F766E?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-universal-release.apk) |
| **Android (Play Bundle)** | All ABIs | AAB | [![Download AAB](https://img.shields.io/badge/Download-App_Bundle-059669?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-release.aab) |
| **Linux** | `x86_64` | `.tar.gz` | [![Download Linux](https://img.shields.io/badge/Download-Linux_x86__64-FCC624?logo=linux&logoColor=black)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-linux-x86_64.tar.gz) |
| **Windows** | `x86_64` | `.zip` | [![Download Windows](https://img.shields.io/badge/Download-Windows_x86__64-0078D6?logo=windows&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-windows-x86_64.zip) |
| **macOS** | Universal (`arm64` + `x86_64`) | `.zip` | [![Download macOS](https://img.shields.io/badge/Download-macOS_Universal-000000?logo=apple&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-macos-universal.zip) |
| **iOS & iPadOS** | `arm64` (unsigned) | `.ipa` | [![Download iOS/iPadOS](https://img.shields.io/badge/Download-iOS_%2F_iPadOS_IPA-0D96F6?logo=apple&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-ios-ipados-unsigned.ipa) |

> **Note:** Unsigned iOS/iPadOS `.ipa` builds require sideloading or signing with an Apple Developer certificate. Web builds are currently omitted because Isar 3.x uses 64-bit schema integer literals incompatible with `dart2js`.

---

## Overview

**FinTrack** (developed by **Elvyntra**) is an offline-first personal finance, budgeting, and analytics application with a dedicated Flutter frontend (`frontend/`) and a custom Node.js + Fastify + PostgreSQL backend (`backend/`).

Every feature works locally out of the box without requiring an account. When a user signs in or creates an account after using the app offline, all local wallets, custom categories, budgets, savings goals, transactions, and attached receipt images are claimed, uploaded/backed up in batches, and merged with any existing cloud records—while signing out preserves all data locally on the device.

## Key Features

- **Offline-First Multi-Wallet Accounts**: Create, switch, rename, archive, and track wallet balances locally with zero blocking sync gates.
- **Transactions & Receipts**: Record **Cash In** / **Cash Out** transactions with custom emoji/reordered categories, search, filters, soft-delete trash/undo, and receipt capture/attachment (local + signed cloud storage).
- **Budgets & Smart Coaching**: Overall and wallet-scoped category budgets with utilization progress, alerts, statistics, and on-device recommendations.
- **Savings Goals & Milestones**: Deterministic goal forecasting, milestone progress tracking, contribution logs, and local notification reminders.
- **Analytics & Financial Health**:
  - Income, Expense, Category, Calendar, Cash Flow, and Spending Trend analytics
  - On-device **Financial Health Score** breakdown & **AI Financial Insights**
  - Monthly, Yearly, and Custom Report builders
- **Background Isolate Exports & Local Backup**:
  - Export **PDF**, **Excel (`.xlsx`)**, and **CSV** statements offloaded cleanly to Dart isolates (`ExportOptimizer`)
  - Manual JSON backup creation, `sha256` verification, restore, and in-app **Delete All Financial Data** controls
- **Custom Backend Auth & Seamless Sync**:
  - **Google Sign-In**, **Email/Phone + Password** login, **Email OTP** account registration, and **Email OTP** password reset
  - Short-lived JWT access tokens + rotating SHA-256 refresh tokens
  - Batched delta sync (`POST /v1/sync/push`, `GET /v1/sync/pull`) in parent-before-child order (`accounts` → `categories` → `budgets` → `goals` → `transactions`) plus durable `receipt-key://` storage & signed download hydration
  - Full Supabase-to-PostgreSQL ETL script (`backend/src/scripts/migrate-from-supabase.ts`)
- **Home-Screen Android Widgets**: Native Android wallet summary & Quick-Add transaction widgets (`WalletWidgetProvider`) syncing directly with Isar.
- **Security, Privacy & Themes**: Biometric / PIN app lock with recovery key & `flutter_secure_storage`, screenshot protection, `allowBackup="false"`, English & Hindi localization, and Material 3 light/dark/AMOLED/dynamic themes.

## Architecture & Tech Stack

| Layer / Area | Technology |
| --- | --- |
| **Frontend Architecture** | Feature-first Clean Architecture (`domain/`, `data/`, `presentation/`) + Riverpod MVC |
| **Frontend Framework** | Flutter 3.x, Dart 3.x, `flutter_riverpod`, `go_router`, `http` |
| **Local Database** | Isar (`isar`, `isar_flutter_libs`) |
| **Backend API** | Node.js 22+, TypeScript, Fastify (`@fastify/cors`, `@fastify/helmet`, `@fastify/rate-limit`), Zod |
| **Cloud Database & Storage** | PostgreSQL (`pg`) / file-backed local dev store, S3 / Cloudflare R2 or local signed receipt storage |
| **Auth & Security** | `google_sign_in` + `google-auth-library`, `scrypt` password hashing, JWT + rotating refresh tokens, `local_auth`, `flutter_secure_storage` |
| **Reports & Exports** | `pdf`, `excel`, `share_plus`, Dart isolate offloading |
| **UI & A11y** | Material 3, `dynamic_color`, responsive phone/tablet dual-pane layouts, `Semantics` |

## Project Structure

```text
fintrack/
├── frontend/                   # Flutter app (Android, iOS, Linux, Web, Windows, macOS)
│   ├── lib/
│   │   ├── core/               # Environment, API client, Isar init, sync engine, themes, router
│   │   ├── features/           # accounts, analytics, auth, budget, goals, home, home_widgets,
│   │   │                       # onboarding, reports, settings, splash, sync, transactions
│   │   ├── shared/             # Reusable adaptive layout & wallet pill widgets
│   │   └── main.dart
│   ├── test/                   # 362 Flutter unit & widget tests
│   └── pubspec.yaml
└── backend/                    # Node.js + Fastify + PostgreSQL API
    ├── sql/001_init.sql        # PostgreSQL schema
    ├── src/
    │   ├── config/             # Env loading & validation
    │   ├── db/                 # SQL migration runner
    │   ├── migration/          # Idempotent Supabase Postgres + Storage ETL
    │   ├── routes/             # auth, sync, receipts endpoints
    │   ├── scripts/            # CLI scripts (migrate-from-supabase.ts)
    │   ├── services/           # Google verifier, OTP delivery, receipt storage
    │   └── store/              # PostgresFinTrackStore & persistent MemoryFinTrackStore
    ├── test/                   # Backend integration & ETL tests
    └── package.json
```

## Getting Started

### 1. Run the Backend (`backend/`)

```bash
cd backend
cp .env.example .env
npm install
npm run build

# Optional: start PostgreSQL via Docker and apply schema
docker compose up -d postgres
npm run migrate

npm run dev
```

*(If `DATABASE_URL` is left empty in development, the server automatically persists data locally in `backend/data/local-store.json` and receipts in `backend/uploads/receipts`.)*

### 2. Run the Frontend (`frontend/`)

Create `frontend/.env`:

```env
API_BASE_URL=http://localhost:8080
GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

Then run:

```bash
cd frontend
flutter pub get
flutter run --dart-define-from-file=.env
```

*(On Linux desktop, `libsecret-1-dev` is required; on a USB-connected Android device, run `adb reverse tcp:8080 tcp:8080` so `localhost:8080` reaches your host machine.)*

## Build Commands

```bash
cd frontend

# Universal Release APK
flutter build apk --release --no-pub --dart-define-from-file=.env

# Split-per-ABI Release APKs (arm64-v8a, armeabi-v7a, x86_64)
flutter build apk --release --split-per-abi --no-pub --dart-define-from-file=.env

# Android App Bundle (.aab) for Google Play (requires frontend/android/key.properties)
flutter build appbundle --release --no-pub --dart-define-from-file=.env
```

## Verification

```bash
# Backend build & tests
cd backend && npm run build && npm test

# Frontend static analysis & tests
cd frontend && flutter analyze --no-pub && flutter test --no-pub
```

## Developer & Credits

Developed by **Elvyntra** — authored by **Vachaspati Mishra**.

- **Portfolio**: [vachaspatimishra.vercel.app](https://vachaspatimishra.vercel.app)
- **GitHub**: [github.com/vachaspatimishraa](https://github.com/vachaspatimishraa)
- **LinkedIn**: [linkedin.com/in/vachaspatimishra](https://www.linkedin.com/in/vachaspatimishra)

## License

This project is licensed under the MIT License.
