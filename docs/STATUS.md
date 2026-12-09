# MeshTalk Project Status

**Current Milestone:** Phase 6 Complete — Biometric/PIN App Lock, Encrypted Backup Restore UI, 10,000+ Fuzz Campaign, 4-Language L10n & A11y Pass (Issue `#7`)  
**Repository:** `https://github.com/taezeem14/meshtalk`  
**Audit Status:** **UNAUDITED** (pre-1.0 experimental software)

---

## 1. Phase Completion Matrix

### Completed
- **Phase 0 (PR #10, merged):** Flutter `3.41.3` / Dart `^3.11.0` scaffold (`dev.taezeem14.meshtalk`, `minSdk 26`, `targetSdk 36`), strict `very_good_analysis` lints, zero-`INTERNET` release manifest + CI verification, original adaptive vector launcher icon, full docs suite, CI/CD workflows (`ci.yml`, `build-apk.yml`, `nightly.yml`), GitHub issues `#1`–`#9`, repository topics, core interfaces, and dark-first Material 3 Design System + LTR/RTL/Light/Dark tests.
- **Phase 1 (PR #20, merged):** Pure-Dart models, compact binary wire codecs (`docs/PROTOCOL.md`) + 2,500+ fuzz inputs, `InMemoryDedupStore`, `MeshBloomFilter`, `PeerRateLimiter`, `InMemoryRelayStore`, `SyncSession`, `MeshRouter`, and `FakeMeshNetwork` passing all 7 Section 11 scenarios.
- **Phase 2 (PR #21, merged):** Production `SodiumCryptoService` (`sodium 3.4.6` / `sodium_libs 3.4.6+4`), `EnvelopeCrypto` (AAD-bound seal/open + Argon2id `MTBK` encrypted backup), `QrContactPayload`, `FlutterSecureKeyStore` (Android Keystore), and native `libsodium` RFC 7748/8032/BLAKE2b/AEAD/Argon2id CI tests.
- **Phase 3 (PR #22, merged):** Android Kotlin transport wrapping Google Nearby Connections (`play-services-nearby:19.3.0`, `Strategy.P2P_CLUSTER`, service ID `dev.taezeem14.meshtalk.v1`): `NearbyBridge.kt`, `MeshForegroundService.kt`, `PermissionHelper.kt`, `MeshBootReceiver.kt`, `MainActivity.kt`, explicit `<uses-permission android:name="android.permission.INTERNET" tools:node="remove" />`, Dart `AndroidNearbyTransport`, `AndroidPermissionBridge`, `TransportFake`, `AlternativeTransportStub`, and 12 platform-channel + parity tests.
- **Phase 4 (PR #23, merged):** 9-table Drift SQLite database (`lib/data/db/mesh_database.dart`), `Drift*Repository` + `InMemory*Repository`, `UserDataExportService`, `FullWipeService`, lock-screen-redacted `LocalNotificationService`, Riverpod `MeshAppController`, `GoRouter` 4-tab shell, all 14 product screens, live Drift SQLite CI tests (`libsqlite3-dev`), and end-to-end 2-phone widget flow test.
- **Phase 5 (PR #24, merged):** `SprayAndWaitPolicy` (binary copy split + privacy-preserving Wait-phase `hopsLeft = 1` direct delivery), opt-in local `ContactHistoryRouter`, `AdaptivePowerPolicy` wired to `WidgetsBindingObserver`, `PeerStatsRepository` misbehavior/traffic persistence in `MeshRouter`, Settings/Mesh Status UI controls, and 50-node mobility benchmark tests.
- **Phase 6 (Issue `#7`, in PR):**
  - Biometric / Device-PIN App Lock (`local_auth`, `FlutterFragmentActivity` in `MainActivity.kt`, `AppLockService` + `AppLockScreen`) locking automatically on backgrounding when enabled.
  - Full Argon2id + XChaCha20-Poly1305 encrypted identity backup **export & restore** UI in `SecurityScreen`.
  - Expanded deterministic fuzz campaign (`test/core/protocol/fuzz_test.dart`): **10,000+ inputs** across all 5 untrusted parsers (`Envelope`, `InnerPlaintext`, `SyncFrame`, `QrContactPayload`, and `MTBK` backup blobs) with zero unhandled exceptions.
  - Section 12 mid-sync abrupt-kill & safe-resume integration test (`test/core/sim/mid_sync_resume_test.dart`) verifying zero lost or duplicate messages across router restart.
  - Expanded 4-language localization (`en`, `ur` RTL, `hi`, `ar` RTL) via `flutter gen-l10n` wired into core navigation, onboarding, mesh status, settings, security, and App Lock screens, verified with RTL + 200% font-scale + >= 48dp touch-target tests (`test/features/a11y_l10n_security_test.dart`).

### Stubbed / Scheduled for Upcoming Phases
- ProGuard/R8 release rules tuning, APK size verification, final README & release-engineering polish for `v0.1.0` (Phase 7, issue `#8`).

---

## 2. Known Issues & Limitations

1. **Real-device hardware validation pending:** Simulator, native `libsodium`, Drift SQLite, and 2-phone `TransportFake` end-to-end widget tests pass in CI, while physical multi-phone BLE/Wi-Fi Direct field tests await hardware execution.
2. **Google Play Services required in v1:** Nearby Connections requires Google
   Play Services on Android. De-Googled devices without Play Services are not
   supported by the v1 transport (tracked in issue `#9`).
3. **Screenshots are placeholders:** Real-device screenshots and 3-phone demo
   GIFs will replace placeholders in `docs/screenshots/` during Phase 4/7.
4. **OEM battery killers untested yet:** Xiaomi, Oppo, Vivo, Samsung, and Huawei
   background survival behavior will be validated on physical hardware in
   Phases 3 and 5.

---

## 3. Residual Security Risks

Summary of open risks tracked in [`THREAT_MODEL.md`](THREAT_MODEL.md):

- **No third-party security audit.**
- **Metadata exposure:** Envelope sizes, timing, `msgId`, `hopsLeft`, and
  same-day `recipientTag` linkability are visible to relays and local mesh
  participants.
- **No per-message forward secrecy in v1:** Long-term recipient X25519 key
  compromise decrypts captured past ciphertexts.
- **No defense against malicious relays dropping packets or local RF jamming.**
- **No defense against an unlocked or OS-compromised phone.**

---

## 4. Items Requiring Personal Security Review (Before Any Public Release)

Before cutting `v0.1.0`, the maintainer MUST personally read and verify line by
line:

- [ ] **Cryptography implementation (`lib/core/crypto/`):**
  - Confirm all primitives call `libsodium` (`X25519`, `BLAKE2b-256`,
    `XChaCha20-Poly1305`, `Ed25519`, `Argon2id`) with zero custom crypto.
  - Verify all-zero X25519 shared-secret rejection, AAD exact byte construction,
    domain separation strings, Ed25519 signature transcript covering
    `recipient_ik_enc_pub`, and buffer zeroization after use.
- [ ] **Key storage & wipe (`android/.../security/`, `lib/data/keystore/`):**
  - Confirm Android Keystore hardware-backed wrapping, SQLCipher passphrase
    handling, `allowBackup="false"` + `dataExtractionRules`, and cryptographic
    key destruction on Panic Wipe.
- [ ] **Binary wire parser (`lib/core/protocol/`):**
  - Verify strict bounds checks, `<= 16 KiB` envelope cap, `<= 2 KiB` plaintext
    cap, exact length matching, `msgId` recomputation, clock-skew checks, and
    passing 10,000+ fuzz inputs without crashes.
- [ ] **Merged release `AndroidManifest.xml`:**
  - Inspect `build/app/intermediates/merged_manifests/release/AndroidManifest.xml`
    to confirm `android.permission.INTERNET` is absent and no transitive plugin
    injected unexpected permissions.

---

## 5. Maintainer Manual Setup Checklist (Outside GitHub MCP Scope)

Because repository security settings, topics, and signing secrets cannot be
configured automatically via GitHub MCP, complete these manually in GitHub
Settings for `taezeem14/meshtalk`:

- [ ] **Repository Topics:** Add topics such as `android`, `flutter`, `kotlin`,
      `mesh-network`, `offline-first`, `e2ee`, `libsodium`, `dtn`,
      `nearby-connections`, `privacy`.
- [ ] **Branch Protection (`main`):** Require pull requests before merging,
      require `CI` status check to pass, disallow force pushes and branch
      deletions.
- [ ] **Private Vulnerability Reporting:** Enable GitHub Security Advisories in
      *Settings -> Code security -> Private vulnerability reporting* so the URL
      in `SECURITY.md` works.
- [ ] **Release Signing Keystore & GitHub Secrets:** Generate an Android release
      keystore locally (never commit it!), back it up securely offline, and add
      these 4 Repository Secrets in *Settings -> Secrets and variables ->
      Actions*:
      - `ANDROID_KEYSTORE_BASE64`
      - `ANDROID_KEYSTORE_PASSWORD`
      - `ANDROID_KEY_ALIAS`
      - `ANDROID_KEY_PASSWORD`
- [ ] **Physical Test Devices:** Prepare at least 2 (ideally 3) Android phones
      for Phase 3/4/5 real-device checklists in [`TESTING.md`](TESTING.md).
