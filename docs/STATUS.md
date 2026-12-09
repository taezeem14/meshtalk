# MeshTalk Project Status

**Current Milestone:** Phase 1 Complete — Pure-Dart Mesh Core, Wire Protocol, Router & N-Node Simulator (Issue `#2`)  
**Repository:** `https://github.com/taezeem14/meshtalk`  
**Audit Status:** **UNAUDITED** (pre-1.0 experimental software)

---

## 1. Phase Completion Matrix

### Completed
- **Phase 0 (PR #10, merged):** Flutter `3.41.3` / Dart `^3.11.0` scaffold (`dev.taezeem14.meshtalk`, `minSdk 26`, `targetSdk 36`), strict `very_good_analysis` lints, zero-`INTERNET` release manifest + CI verification, original adaptive vector launcher icon, full docs suite, CI/CD workflows (`ci.yml`, `build-apk.yml`, `nightly.yml`), GitHub issues `#1`–`#9`, repository topics, core interfaces, and dark-first Material 3 Design System + LTR/RTL/Light/Dark tests.
- **Phase 1 (Issue `#2`, in PR):**
  - Pure-Dart immutable models (`Envelope`, `InnerPlaintext`, `SyncFrame`, `PeerSummary`) with redacted `toString()` and zero Flutter/Android imports.
  - Compact big-endian binary wire codecs (`envelope_codec.dart`, `inner_plaintext_codec.dart`, `sync_frame_codec.dart`) matching `docs/PROTOCOL.md` byte-for-byte with strict bounds checking and 2,500+ fuzz tests.
  - Deterministic routing & anti-abuse primitives (`InMemoryDedupStore`, session-salted `MeshBloomFilter`, `PeerRateLimiter` with token-bucket + decaying misbehavior blocking, `InMemoryRelayStore` with priority ordering and non-eviction guarantee for own undelivered messages).
  - Bidirectional `SyncSession` state machine (`HELLO -> INVENTORY (exact/Bloom) -> WANT -> ENVELOPE / ACK -> DONE`) and `MeshRouter` with signed delivery receipts.
  - Deterministic N-node simulator (`FakeMeshNetwork` + `InMemoryMeshTransport`) passing all 7 Section 11 scenarios (A-B-C line + receipt return, partition heal, ring loop prevention, malicious relay tamper/replay/flood, storage-cap own-message preservation, expiry purge, and 50-node random mesh >= 90% delivery).
  - **107/107 tests passing**; `lib/core/` line coverage **92.93%** (>= 90% threshold).

### Stubbed / Scheduled for Upcoming Phases
- `lib/core/crypto/fake_crypto_service.dart` — **TEST-ONLY FAKE** used for Phase 1 simulation; real `libsodium` engine (`X25519`, `XChaCha20-Poly1305`, `Ed25519`, `BLAKE2b-256`, `Argon2id`) ships in Phase 2 (issue `#3`).
- `android/.../transport/` — Kotlin `NearbyBridge.kt`, `MeshForegroundService.kt` (`connectedDevice`), and `PermissionHelper.kt` (Phase 3, issue `#4`).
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
