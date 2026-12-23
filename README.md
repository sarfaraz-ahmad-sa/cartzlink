<div align="center">

<img src="assets/logo.png" alt="CARTZ Link logo" width="140" />

# CARTZ Link — ERP Mobile App

**Flutter · Embedded WebView · Android & iOS**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS-3DDC84?style=for-the-badge&logo=android&logoColor=white)](#)
[![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

</div>

---

## Overview

**CARTZ Link** is a cross-platform Flutter application that gives teams mobile access to the **CARTZ Link ERP admin**. Users enter an approved ERP host, and the app opens the ERP workspace in an embedded, session-aware WebView.

The app preserves the behaviour of the shipped CARTZ Link runtime: host-based onboarding, persistent last-used host/session preferences, approved-domain verification, Android passkey support and a clean login → home flow.

## Highlights

- **Host-based onboarding** — enter an ERP hostname; the app normalizes it, remembers recent hosts and opens the ERP workspace.
- **Approved-domain verification** — domains are fetched from the CARTZ Link CRM endpoint and checked before navigation; unapproved hosts are rejected with a clear message.
- **Persistent session experience** — stores the active ERP base URL, last URL and session metadata so users return quickly to their workspace.
- **Passkey-ready WebView** — Android WebAuthentication support is enabled for associated ERP domains (Digital Asset Links required).
- **Reliability built in** — connectivity awareness, page progress/error states, reload, logout and `Open in Browser` fallback.
- **Native navigation** — Android/system back follows WebView history before exiting.
- **Cross-platform** — Android and iOS project setup included.

## How it works

```mermaid
flowchart LR
    A[Launch app] --> B[Load cached approved domains]
    B --> C[Refresh domain whitelist from CRM]
    C --> D{Approved host?}
    D -- No --> E[Show clear error / retry]
    D -- Yes --> F[Save host + session preferences]
    F --> G[Open ERP workspace in WebView]
    G --> H[Reload · Switch domain · Logout]
```

1. The login screen restores the last ERP host and recent approved domains.
2. The approved-domain list is refreshed from the CARTZ Link CRM and verified for the current session.
3. After a valid host is entered, the app stores the ERP base URL, last URL and session preferences.
4. The home screen loads the ERP page in an embedded WebView with reload, logout and recent-domain controls.
5. Navigation stays on the active origin; same-origin URLs update the saved last URL while cross-origin jumps require an approved domain.

## Tech stack

| Layer | Technology |
| :-- | :-- |
| Framework | Flutter / Dart |
| WebView | `webview_flutter`, `webview_flutter_android` |
| Storage | `shared_preferences` |
| Networking | `http`, `connectivity_plus` |
| External links | `url_launcher` |
| Platforms | Android, iOS |

## Project structure

```text
lib/
├── main.dart
├── models/app_session.dart
├── screens/
│   ├── login_screen.dart      # Host entry, approved domains, session setup
│   ├── home_screen.dart       # Embedded ERP WebView, reload, logout
│   └── profile_screen.dart    # Profile shell and session controls
└── services/
    ├── domain_service.dart    # Approved-domain API + cache
    ├── storage_service.dart   # Persistent preferences/session keys
    └── runtime_helpers.dart   # Host normalization, origin helpers
```

## Getting started

**Requirements:** Flutter SDK (Dart 3.12+), Android Studio/Xcode for device or simulator builds.

```bash
flutter pub get
flutter run
```

To run against the approved-domain API, pass the build-time secret (never commit it):

```bash
flutter run \
  --dart-define=CARTZ_DOMAIN_API_URL=https://your-crm.example/admin/?r=api/fetchMobileDomainList \
  --dart-define=CARTZ_DOMAIN_API_SECRET=YOUR_TOKEN
```

> **Security:** the domain API secret is read from `CARTZ_DOMAIN_API_SECRET` at build time. A previously committed token has been removed from source and should be rotated on the CRM side and in CI secrets.

> Android network permissions (`INTERNET`, `ACCESS_NETWORK_STATE`) are declared in the main `AndroidManifest.xml`. See [ANDROID_ERR_CACHE_MISS_FIX.md](ANDROID_ERR_CACHE_MISS_FIX.md).

## Configuration & security notes

- **Domain whitelist:** follow [DOMAIN_WHITELIST_SETUP.md](DOMAIN_WHITELIST_SETUP.md) to configure the CRM endpoint and response format.
- **Passkeys on Android:** publish `/.well-known/assetlinks.json` for each ERP domain; see [PASSKEY_ANDROID_SETUP.md](PASSKEY_ANDROID_SETUP.md).
- **Origin safety:** stored last URLs are rejected when they belong to another origin; domain switches are validated against the approved list.
- **ERP authentication:** user login is handled by the ERP website inside the WebView; the mobile shell manages host/session preferences only.

## Documentation

- [Runtime audit](RUNTIME_AUDIT.md) — behaviour verified against the shipped app bundle
- [Domain whitelist setup](DOMAIN_WHITELIST_SETUP.md)
- [Android passkey setup](PASSKEY_ANDROID_SETUP.md)
- [Android `ERR_CACHE_MISS` fix](ANDROID_ERR_CACHE_MISS_FIX.md)
- [Change notes](CHANGES_2026-09-09.md)

## Status

Active development. Built and maintained by [Sarfaraz Ahmad](https://github.com/sarfaraz-ahmad-sa).

## License

[MIT](LICENSE) © Sarfaraz Ahmad
