# Changelog

All notable changes to MeshTalk will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/ki/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

- Post-v1.0.0 roadmap tracked in [Issue #9](https://github.com/taezeem14/meshtalk/issues/9) (de-Googled BLE/Wi-Fi Direct transport, SQLCipher DB encryption, group channels, emergency broadcasts, media chunking).

## [1.0.0] - 2026-12-13

### Fixed (Mesh Node Detection & Link Reliability)
- **Eliminated simultaneous `requestConnection` collisions (`NearbyBridge.kt`):** Added a deterministic lexical tie-breaker with a `2.2s` asymmetric fallback so two discovering phones no longer race and collide with `STATUS_ENDPOINT_IO_ERROR` (`8012`).
- **Fixed `PeerLost` tearing down live links (`MeshRouter`):** `PeerLost` now only clears the advertising beacon cache (`discoveredPeers`) and never removes a live connected peer or aborts an active `SyncSession` during Wi-Fi Direct upgrades or discovery refreshes.
- **Fixed radio duty-cycle desynchronization (`NearbyBridge.kt`):** Kept BLE advertising continuous in `Balanced` and `Max` modes, added random jitter (`±2s`) to discovery windows, and added a periodic 45s stale-scan refresh to defeat OEM BLE scan throttling.
- **Added automatic per-peer jittered reconnect retry & 12s stuck-pending watchdog** so transient handshake errors recover automatically without blocking connection slots.
- **Added live `BluetoothAdapter.ACTION_STATE_CHANGED` BroadcastReceiver** so turning Bluetooth back ON automatically resumes mesh advertising and discovery.
- **Added `forceRediscover()` & radio auto-restart on `Scan` / app resume** (`MainActivity.kt`, `AndroidNearbyTransport`, `MeshAppController`), plus Android 8–12 Location-enabled status reporting in `PermissionHelper.kt`.

### Changed (Full Monochrome Tactile UI Redesign)
- **Pure-monochrome hardware-minimalist Design System** (guided by Stitch MCP & tactile industrial hardware motifs): obsidian `#0A0A0A` / matte charcoal `#141414` / pure white `#FFFFFF` in dark mode, warm gray `#EBEBEB` / pure white / jet black `#111111` in light mode, hairline `1px` borders, stadium-pill buttons/switches/segmented controls, and monochrome adaptive launcher icon.
- **36-dot Hardware Radar Dial (`MeshVisualizer`)** with animated scanning sweep, solid linked node orbits, and hollow connecting-node indicators.
- **Redesigned `MeshStatusScreen`, `ConversationsScreen` (with pill search & live node telemetry), `ChatScreen` (high-contrast inverted monochrome outgoing bubbles & quick-scan banner), `ContactsScreen`, and monochrome bottom navigation dock.**

## [0.1.0] - 2026-12-09

### Added
- **Phase 7 release engineering & packaging (`#8`):**
  - Enabled Android core library desugaring (`desugar_jdk_libs:2.1.4`) for `flutter_local_notifications` release APK/AAB builds.
  - Hardened `android/app/proguard-rules.pro` for R8 minification & resource shrinking across Nearby Connections, `local_auth`, `mobile_scanner`, `flutter_local_notifications`, and `flutter_secure_storage`/Tink.
  - Enabled `libsqlite3-dev` alongside `libsodium-dev` in `build-apk.yml` test gate and updated `README.md`, `CHANGELOG.md`, and `docs/STATUS.md` for `v0.1.0`.
- **Phase 6 security hardening, localization & accessibility (`#7`):**
  - Biometric / device PIN App Lock (`local_auth`, `FlutterFragmentActivity`, `AppLockService`, `AppLockScreen`) with automatic background lock.
  - Encrypted identity backup restore UI inside `SecurityScreen` (Base64 `MTBK` blob + passphrase).
  - Expanded 10,000+ input deterministic fuzz suite covering all 5 untrusted parsers (`Envelope`, `InnerPlaintext`, `SyncFrame`, `QrContactPayload`, and `MTBK` backup blobs).
  - Mid-sync process-kill & safe-resume integration test (`test/core/sim/mid_sync_resume_test.dart`).
  - Expanded `en`, `ur` (RTL), `hi`, and `ar` (RTL) localizations wired into core screens with 200% font-scale, RTL, and `>= 48dp` accessibility tests.
- **Phase 5 multi-hop routing & battery hardening (`#6`):**
  - Binary Spray-and-Wait engine (`SprayAndWaitPolicy`) with persistent `copiesLeft` binary splitting and privacy-preserving Wait-phase direct delivery (`hopsLeft = 1`).
  - Opt-in local `ContactHistoryRouter` heuristic preserving strict 3-tier transmission priority (`ownUndelivered > receipt > relay`) without leaking contact lists in `HELLO`.
  - `AdaptivePowerPolicy` wired to `WidgetsBindingObserver` lifecycle and pending outgoing queue for automatic foreground boost and background battery saving.
  - `PeerStatsRepository` misbehavior and anonymous traffic persistence wired into `MeshRouter`, plus Settings toggles and Mesh Status routing/boost badges.
  - 50-node mobility benchmark tests proving Spray-and-Wait reduces third-party relay storage while preserving >= 90% delivery.
- **Phase 4 persistence & full product UI (`#5`):**
  - 9-table Drift SQLite database (`lib/data/db/mesh_database.dart`) with WAL mode, foreign-key enforcement, indexes, and transactional wipe.
  - `Drift*Repository` implementations, `UserDataExportService` (excluding relay blobs and private keys), `FullWipeService`, and lock-screen-redacted `LocalNotificationService`.
  - Riverpod `MeshAppController`, `GoRouter` 4-tab navigation shell, and 14 screens covering onboarding, permissions, identity creation, QR pairing & 60-digit safety number verification, E2EE chat, live mesh status, OEM battery guide, developer log viewer, encrypted backup, and confirmed Panic Wipe.
  - End-to-end 2-phone widget integration test (`test/features/app_flow_test.dart`) and live Drift SQLite tests.
- **Phase 3 Android Nearby Connections transport (`#4`):**
  - Kotlin `NearbyBridge`, `MeshForegroundService` (`connectedDevice` type), `PermissionHelper` (Android 8–16), `MeshBootReceiver`, and `MainActivity` Method/EventChannel wiring.
  - Dart `AndroidNearbyTransport`, `AndroidPermissionBridge`, `TransportFake`, and `AlternativeTransportStub` with platform-channel and parity tests.
- **Phase 2 production libsodium cryptography (`#3`):**
  - `SodiumCryptoService` (`X25519`, `XChaCha20-Poly1305-IETF`, `Ed25519`, `BLAKE2b-256`, `Argon2id`), `EnvelopeCrypto` (AAD-bound seal/open + `MTBK` encrypted backup), `QrContactPayload`, `FlutterSecureKeyStore`, and native `libsodium` RFC 7748/8032 KAT tests.
- **Phase 1 pure-Dart mesh core & simulator (`#2`):**
  - Binary wire codecs (`docs/PROTOCOL.md`) + fuzz tests, dedup store, Bloom filter, peer rate limiter, relay store, `SyncSession`, `MeshRouter`, and deterministic N-node `FakeMeshNetwork` simulator.
- **Phase 0 project scaffold (`#1`):**
  - Flutter `3.41.3` / Dart `^3.11.0` project setup (`meshtalk`, application ID `dev.taezeem14.meshtalk`, Android `minSdk 26`, `targetSdk 36`, `compileSdk 36`, JDK 17).
  - Strict static analysis via `very_good_analysis`, zero-`INTERNET` manifest baseline, original adaptive vector icon, localization templates, full documentation suite (`docs/`), CI/CD workflows, and governance files.
