<div align="center">
  <img src="assets/images/logo.png" alt="FinTrack logo" width="110" />

# FinTrack

### Personal finance management built with Flutter

Track income, expenses, wallets, and financial activity through a clean Material 3 experience.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Release](https://img.shields.io/badge/Release-v1.0.0-success)](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](#license)

[Download the current release](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack)

</div>

## Overview

FinTrack is a Flutter personal finance app designed to make everyday money management simple. Users can organize money into purpose-based wallets, record cash in and cash out, review transactions, and generate financial reports.

The app is currently being prepared for publication on the Google Play Store.

## Features

- Multiple wallets for budgets, trips, savings, business, education, and personal spending
- Income and expense tracking
- Monthly dashboard with balance and transaction summaries
- Transaction history with search and filters
- Image attachments for transactions
- PDF financial reports
- Google Sign-In and optional guest access
- Supabase cloud synchronization
- Isar local database
- Biometric app lock and secure storage
- English and Hindi language support
- Multi-currency support
- Material 3 interface with light and dark themes

## How FinTrack Works

1. Create a wallet for a goal or purpose.
2. Record money received with **Cash In**.
3. Record spending with **Cash Out**.
4. Review balances and transaction summaries from the dashboard.
5. Export a PDF report when you need to share or archive your finances.

## Tech Stack

| Area | Technology |
| --- | --- |
| Framework | Flutter, Dart |
| State management | Riverpod |
| Navigation | GoRouter |
| Local data | Isar |
| Cloud | Supabase |
| Authentication | Google Sign-In |
| Security | local_auth, flutter_secure_storage |
| Reports | pdf, excel |
| UI | Material 3, dynamic color |

## Project Structure

```text
lib/
├── core/
├── features/
│   ├── accounts/
│   ├── analytics/
│   ├── auth/
│   ├── budget/
│   ├── goals/
│   ├── home/
│   ├── onboarding/
│   ├── reports/
│   ├── settings/
│   ├── sync/
│   └── transactions/
├── shared/
└── main.dart
```

## Getting Started

### Requirements

- Flutter SDK 3.x
- Dart SDK 3.x
- Android Studio or VS Code
- A configured Supabase project for cloud features

### Installation

```bash
git clone https://github.com/vachaspatimishraa/fintrack.git
cd fintrack
flutter pub get
flutter run
```

## Build

### Android APK

```bash
flutter build apk --release
```

### Split APKs

```bash
flutter build apk --release --split-per-abi
```

### Google Play bundle

```bash
flutter build appbundle --release
```

## Release

The current Android release is available on the [FinTrack release page](https://github.com/vachaspatimishraa/fintrack/releases/tag/FinTrack).

## Roadmap

- Budget planning enhancements
- Savings goals
- Recurring transactions
- Category analytics
- Backup and restore
- CSV import and export
- Home-screen widgets
- Google Play Store release

## Contributing

Contributions and feedback are welcome. Fork the repository, create a focused branch, and open a pull request with a clear description of your change.

## Author

**Vachaspati Mishra** — Flutter Developer

- [Portfolio](https://vachaspatimishra.vercel.app)
- [LinkedIn](https://www.linkedin.com/in/vachaspatimishra/)
- [GitHub](https://github.com/vachaspatimishraa)

## License

This project is licensed under the MIT License.
