# MeshTalk Project Status

**Current Milestone:** Phase 3 Complete — Android Kotlin Nearby Connections Transport, Foreground Service & Permission Bridge (Issue `#4`)  
**Repository:** `https://github.com/taezeem14/meshtalk`  
**Audit Status:** **UNAUDITED** (pre-1.0 experimental software)

---

## 1. Phase Completion Matrix

### Completed
- **Phase 0 (PR #10, merged):** Flutter `3.41.3` / Dart `^3.11.0` scaffold (`dev.taezeem14.meshtalk`, `minSdk 26`, `targetSdk 36`), strict `very_good_analysis` lints, zero-`INTERNET` release manifest + CI verification, original adaptive vector launcher icon, full docs suite, CI/CD workflows (`ci.yml`, `build-apk.yml`, `nightly.yml`), GitHub issues `#1`–`#9`, repository topics, core interfaces, and dark-first Material 3 Design System + LTR/RTL/Light/Dark tests.
- **Phase 1 (PR #20, merged):** Pure-Dart models, compact binary wire codecs (`docs/PROTOCOL.md`) + 2,500+ fuzz inputs, `InMemoryDedupStore`, `MeshBloomFilter`, `PeerRateLimiter`, `InMemoryRelayStore`, `SyncSession`, `MeshRouter`, and `FakeMeshNetwork` passing all 7 Section 11 scenarios.
- **Phase 2 (PR #21, merged):** Production `SodiumCryptoService` (`sodium 3.4.6` / `sodium_libs 3.4.6+4`), `EnvelopeCrypto` (AAD-bound seal/open + Argon2id `MTBK` encrypted backup), `QrContactPayload`, `FlutterSecureKeyStore` (Android Keystore), and native `libsodium` RFC 7748/8032/BLAKE2b/AEAD/Argon2id CI tests.
- **Phase 3 (Issue `#4`, in PR):**
  - Android Kotlin transport wrapping Google Nearby Connections (`play-services-nearby:19.5.1`, `Strategy.P2P_CLUSTER`, service ID `dev.taezeem14.meshtalk.v1`): `NearbyBridge.kt` (simultaneous advertise/discover, adaptive power duty cycles, 8-peer cap, payload size guard, backoff/retry), `MeshForegroundService.kt` (`connectedDevice` foreground service type on API 34+, persistent peer-count notification), `PermissionHelper.kt` (Android 8–16 runtime permissions, Play Services check, OEM battery settings intent), `MeshBootReceiver.kt` (opt-in boot restart), and `MainActivity.kt` platform channel wiring.
  - Explicit `<uses-permission android:name="android.permission.INTERNET" tools:node="remove" />` in `AndroidManifest.xml`, verified by CI merged-release manifest check.
  - Dart `AndroidNearbyTransport`, `AndroidPermissionBridge`, `TransportFake`, feature-flagged `AlternativeTransportStub`, and 12 platform-channel + `TransportFake` parity tests.

### Stubbed / Scheduled for Upcoming Phases
- `lib/data/` & `lib/features/` — Drift SQLite database, repositories, and full product UI screens (Phase 4, issue `#5`).
- Binary Spray-and-Wait tuning, contact-history routing, adaptive power modes, OEM battery guide (Phase 5, issue `#6`).
- App lock, panic wipe, encrypted backup, expanded fuzz campaign, full l10n & a11y pass (Phase 6, issue `#7`).
- ProGuard/R8 tuning, APK size report, and `v0.1.0` release engineering (Phase 7, issue `#8`).

---

## 2. Known Issues & Limitations

1. **No production messaging code yet:** Phase 0 is scaffold + specs + CI/CD; do
   not expect a runnable mesh chat until Phase 4 completes.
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
