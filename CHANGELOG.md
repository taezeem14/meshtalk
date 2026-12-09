# Changelog

All notable changes to MeshTalk will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Phase 6 security hardening, localization & accessibility:**
  - Biometric / device PIN App Lock (`local_auth`, `FlutterFragmentActivity`, `AppLockService`, `AppLockScreen`) with automatic background lock.
  - Encrypted identity backup restore UI inside `SecurityScreen` (Base64 `MTBK` blob + passphrase).
  - Expanded 10,000+ input deterministic fuzz suite covering all 5 untrusted parsers (`Envelope`, `InnerPlaintext`, `SyncFrame`, `QrContactPayload`, and `MTBK` backup blobs).
  - Mid-sync process-kill & safe-resume integration test (`test/core/sim/mid_sync_resume_test.dart`).
  - Expanded `en`, `ur` (RTL), `hi`, and `ar` (RTL) localizations wired into core screens with 200% font-scale, RTL, and `>= 48dp` accessibility tests.
- **Phase 5 multi-hop routing & battery hardening:**
  - Binary Spray-and-Wait engine (`SprayAndWaitPolicy`) with persistent `copiesLeft` binary splitting and privacy-preserving Wait-phase direct delivery (`hopsLeft = 1`).
  - Opt-in local `ContactHistoryRouter` heuristic preserving strict 3-tier transmission priority (`ownUndelivered > receipt > relay`) without leaking contact lists in `HELLO`.
  - `AdaptivePowerPolicy` wired to `WidgetsBindingObserver` lifecycle and pending outgoing queue for automatic foreground boost and background battery saving.
  - `PeerStatsRepository` misbehavior and anonymous traffic persistence wired into `MeshRouter`, plus Settings toggles and Mesh Status routing/boost badges.
  - 50-node mobility benchmark tests proving Spray-and-Wait reduces third-party relay storage while preserving >= 90% delivery.
- **Phase 4 persistence & full product UI:**
  - 9-table Drift SQLite database (`lib/data/db/mesh_database.dart`) with WAL mode, foreign-key enforcement, indexes, and transactional wipe.
  - `Drift*Repository` implementations, `UserDataExportService` (excluding relay blobs and private keys), `FullWipeService`, and lock-screen-redacted `LocalNotificationService`.
  - Riverpod `MeshAppController`, `GoRouter` 4-tab navigation shell, and 14 screens covering onboarding, permissions, identity creation, QR pairing & 60-digit safety number verification, E2EE chat, live mesh status, OEM battery guide, developer log viewer, encrypted backup, and confirmed Panic Wipe.
  - End-to-end 2-phone widget integration test (`test/features/app_flow_test.dart`) and live Drift SQLite tests.
- **Phase 3 Android Nearby Connections transport:**
  - Kotlin `NearbyBridge`, `MeshForegroundService` (`connectedDevice` type), `PermissionHelper` (Android 8–16), `MeshBootReceiver`, and `MainActivity` Method/EventChannel wiring.
  - Dart `AndroidNearbyTransport`, `AndroidPermissionBridge`, `TransportFake`, and `AlternativeTransportStub` with platform-channel and parity tests.
- **Phase 2 production libsodium cryptography:**
  - `SodiumCryptoService` (`X25519`, `XChaCha20-Poly1305-IETF`, `Ed25519`, `BLAKE2b-256`, `Argon2id`), `EnvelopeCrypto` (AAD-bound seal/open + `MTBK` encrypted backup), `QrContactPayload`, `FlutterSecureKeyStore`, and native `libsodium` RFC 7748/8032 KAT tests.
- **Phase 1 pure-Dart mesh core & simulator:**
  - Binary wire codecs (`docs/PROTOCOL.md`) + fuzz tests, dedup store, Bloom filter, peer rate limiter, relay store, `SyncSession`, `MeshRouter`, and deterministic N-node `FakeMeshNetwork` simulator.
- **Phase 0 project scaffold:**
  - Flutter `3.41.3` / Dart `^3.11.0` project setup (`meshtalk`, application ID `dev.taezeem14.meshtalk`, Android `minSdk 26`, `targetSdk 36`, `compileSdk 36`, JDK 17).
  - Strict static analysis via `very_good_analysis` (`strict-casts`, `strict-inference`, `strict-raw-types`).
  - Hard security manifest baseline: no `android.permission.INTERNET`, `allowBackup="false"`, `fullBackupContent="false"`, and `supportsRtl="true"`.
  - Localization scaffolding (`l10n.yaml` + ARB templates for English, Urdu, Hindi, and Arabic).
  - Complete Phase 0 architecture, security, protocol, routing, testing, decision log, and status documentation (`docs/`).
  - Community governance files (`README.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `LICENSE`).
  - Original SVG banner placeholder (`docs/screenshots/banner-placeholder.svg`) and screenshots directory structure.
  - Roadmap issues `#1`–`#9` tracking Phases 0 through 7 and v1.1 ideas.
