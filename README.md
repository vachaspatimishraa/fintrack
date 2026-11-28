<div align="center">
  <img src="assets/images/logo.png" alt="FinTrack logo" width="110" />

# FinTrack

### Offline-First Personal Finance & Analytics for Android — Developed by Elvyntra

Manage wallets, transactions, budgets, savings goals, analytics, and reports seamlessly offline, with optional Google Sign-In and background cloud backup.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Release](https://img.shields.io/badge/Release-v1.0.0-success)](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack)
[![Tests](https://img.shields.io/badge/Tests-356%20passing-brightgreen)](#verification)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](#license)

<br />

[![Download FinTrack APK](https://img.shields.io/badge/Download_APK-Latest_Release_(Universal)-16A34A?style=for-the-badge&logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-universal-release.apk)
&nbsp;
[![View All Releases](https://img.shields.io/badge/GitHub-All_Downloads-1F2937?style=for-the-badge&logo=github&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack)

</div>

---

## Download

Choose either the universal APK (works on all supported Android devices) or a smaller architecture-specific APK from the [FinTrack GitHub Release](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack):

| Build Variant | Target Architecture | Download |
| --- | --- | --- |
| **ARM64 (Recommended)** | Modern 64-bit Android phones & tablets (`arm64-v8a`) | [![Download arm64-v8a](https://img.shields.io/badge/Download-arm64--v8a-16A34A?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-arm64-v8a-release.apk) |
| **ARM 32-bit** | Legacy 32-bit Android devices (`armeabi-v7a`) | [![Download armeabi-v7a](https://img.shields.io/badge/Download-armeabi--v7a-2563EB?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-armeabi-v7a-release.apk) |
| **x86_64** | Emulators & x86_64 tablets (`x86_64`) | [![Download x86_64](https://img.shields.io/badge/Download-x86__64-7C3AED?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-x86_64-release.apk) |
| **Universal APK** | All ABIs bundled (`arm64-v8a`, `armeabi-v7a`, `x86_64`) | [![Download Universal](https://img.shields.io/badge/Download-Universal_APK-0F766E?logo=android&logoColor=white)](https://github.com/vachaspatimishraa/fintrack/releases/download/FinTrack/FinTrack-universal-release.apk) |

---

## Overview

**FinTrack** (developed by **Elvyntra**) is an offline-first personal finance, budgeting, and analytics application built with Flutter, Clean Architecture, and Isar. Every feature works locally out of the box without requiring an account. Signing in with Google claims local data seamlessly and runs non-blocking background backup and cloud restoration with Supabase—while signing out keeps all data safely preserved on your device.

## Key Features

- **Offline-First Multi-Wallet Accounts**: Create, switch, rename, archive, and track wallet balances locally with zero blocking sync gates.
- **Transactions & Receipts**: Record **Cash In** / **Cash Out** transactions with custom emoji/reordered categories, search, filters, soft-delete trash/undo, and receipt capture/attachment.
- **Budgets & Smart Coaching**: Overall and wallet-scoped category budgets with utilization progress, alerts, statistics, and on-device recommendations.
- **Savings Goals & Milestones**: Deterministic goal forecasting, milestone progress tracking, contribution logs, and local notification reminders.
- **Analytics & Financial Health**:
  - Income, Expense, Category, Calendar, Cash Flow, and Spending Trend analytics
  - On-device **Financial Health Score** breakdown & **AI Financial Insights**
  - Monthly, Yearly, and Custom Report builders
- **Background Isolate Exports & Local Backup**:
  - Export **PDF**, **Excel (`.xlsx`)**, and **CSV** statements offloaded cleanly to Dart isolates (`ExportOptimizer`)
  - Manual JSON backup creation, `sha256` verification, restore, and in-app **Delete All Financial Data** controls
- **Cloud Sync & Seamless Auth**: Optional Google Sign-In via Credential Manager + Supabase with background push/pull reconciliation (`account` → `category` → `budget` → `goal` → `transaction`).
- **Home-Screen Android Widgets**: Native Android wallet summary & Quick-Add transaction widgets (`WalletWidgetProvider`) syncing directly with Isar.
- **Security, Privacy & Themes**: Biometric / PIN app lock with recovery key & `flutter_secure_storage`, screenshot protection, `allowBackup="false"`, English & Hindi localization, and Material 3 light/dark/AMOLED/dynamic themes.

## Architecture & Tech Stack

| Layer / Area | Technology |
| --- | --- |
| **Architecture** | Feature-first Clean Architecture (`domain/`, `data/`, `presentation/`) + Riverpod MVC |
| **Framework & Language** | Flutter 3.x, Dart 3.x |
| **State Management** | `flutter_riverpod` |
| **Navigation** | `go_router` |
| **Local Database** | Isar (`isar`, `isar_flutter_libs`) |
| **Cloud & Auth** | Supabase (`supabase_flutter`), Google Sign-In (`google_sign_in`) |
| **Security & Storage** | `local_auth`, `flutter_secure_storage`, `crypto` |
| **Reports & Exports** | `pdf`, `excel`, `share_plus`, Dart isolate offloading |
| **UI & A11y** | Material 3, `dynamic_color`, responsive phone/tablet dual-pane layouts, `Semantics` |

## Project Structure

```text
lib/
├── core/               # Environment, Supabase config, Isar init, sync engine, themes, router
├── features/
│   ├── accounts/       # Multi-wallet CRUD, switching, search/sort/filter
│   ├── analytics/      # Dashboards, income/expense/category insights, health, reports
│   ├── auth/           # Google Sign-In, guest session lifecycle, offline-first handoff
│   ├── budget/         # Overall & category budgets, alerts, recommendations
│   ├── goals/          # Savings targets, milestones, contributions, reminders
│   ├── home/           # Adaptive dashboard, drawer, navigation
│   ├── home_widgets/   # Android home-screen widget data ingestion & entrypoint
│   ├── onboarding/     # First-run onboarding flow
│   ├── reports/        # Isolate-offloaded PDF/Excel/CSV exporters & archive history
│   ├── settings/       # Appearance, localization, app lock, backup/restore, About Elvyntra
│   ├── splash/         # Non-blocking startup & auth/wallet resolution
│   ├── sync/           # Sync status provider & queue monitoring
│   └── transactions/   # Transactions ledger, categories, receipt picker, trash
├── shared/             # Reusable adaptive layout & wallet pill widgets
└── main.dart
```

## Getting Started

### Requirements

- Flutter SDK `3.x` & Dart `^3.11.5`
- Android Studio / Android SDK (`compileSdk 36`)
- Optional `.env` file at the project root for cloud sync & Google Sign-In:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-supabase-anon-key
GOOGLE_WEB_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

### Run Locally

```bash
git clone https://github.com/vachaspatimishraa/fintrack.git
cd fintrack
flutter pub get
flutter run --dart-define-from-file=.env
```

## Build Commands

```bash
# Universal Release APK
flutter build apk --release --no-pub --dart-define-from-file=.env

# Split-per-ABI Release APKs (arm64-v8a, armeabi-v7a, x86_64)
flutter build apk --release --split-per-abi --no-pub --dart-define-from-file=.env

# Android App Bundle (.aab) for Google Play (requires android/key.properties upload keystore)
flutter build appbundle --release --no-pub --dart-define-from-file=.env
```

## Verification

```bash
flutter analyze --no-pub
flutter test --no-pub
```

## Developer & Credits

Developed by **Elvyntra** — authored by **Vachaspati Mishra**.

- **Portfolio**: [vachaspatimishra.vercel.app](https://vachaspatimishra.vercel.app)
- **GitHub**: [github.com/vachaspatimishraa](https://github.com/vachaspatimishraa)
- **LinkedIn**: [linkedin.com/in/vachaspatimishra](https://www.linkedin.com/in/vachaspatimishra)

## License

This project is licensed under the MIT License.
