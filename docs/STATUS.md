# MeshTalk Project Status

**Current Milestone:** Phase 0 — Project Scaffold, CI/CD, Threat Model & Documentation (Issue `#1`)  
**Repository:** `https://github.com/taezeem14/meshtalk`  
**Audit Status:** **UNAUDITED** (pre-1.0 experimental software)

---

## 1. Phase 0 Completion Matrix

### Completed
- Flutter `3.41.3` / Dart `^3.11.0` project scaffold (`meshtalk`, `dev.taezeem14.meshtalk`, `minSdk 26`, `targetSdk 36`, `compileSdk 36`, JDK 17).
- Strict analyzer rules (`very_good_analysis` + `strict-casts`, `strict-inference`, `strict-raw-types`).
- Android manifest hard baseline: no `android.permission.INTERNET`, `allowBackup="false"`, `fullBackupContent="false"`, `supportsRtl="true"`.
- Localization scaffolding (`l10n.yaml` + ARB files for `en`, `ur`, `hi`, `ar`).
- Release signing hookup in `android/app/build.gradle.kts` (reads `android/key.properties` when present; R8 minification & resource shrinking enabled).
- Complete Phase 0 documentation suite (`README.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `CHANGELOG.md`, `docs/README.md`, `docs/ARCHITECTURE.md`, `docs/THREAT_MODEL.md`, `docs/PROTOCOL.md`, `docs/ROUTING.md`, `docs/TESTING.md`, `docs/DECISIONS.md`, `docs/STATUS.md`, `docs/screenshots/banner-placeholder.svg`).
- GitHub roadmap issues `#1` through `#9` created.

### In Progress / Stubbed (Scheduled for Phases 1–7)
- `lib/main.dart` — currently default Flutter starter scaffold (replaced with theme, `ProviderScope`, `go_router`, and design system shell in Phase 0/4).
- `lib/core/` — Pure-Dart protocol codec, router, `FakeMeshNetwork` simulator (Phase 1, issue `#2`).
- `lib/core/crypto/` — `libsodium` E2EE engine, key generation, QR payloads, Safety Numbers (Phase 2, issue `#3`).
- `android/.../transport/` — Kotlin `MeshForegroundService` (`connectedDevice`) & Google Nearby Connections `P2P_CLUSTER` bridge (Phase 3, issue `#4`).
- `lib/data/` & `lib/features/` — Drift + SQLCipher encrypted DB, Android Keystore bridge, and full UI screens (Phase 4, issue `#5`).
- Binary Spray-and-Wait & adaptive power modes (Phase 5, issue `#6`).
- Fuzzing, security hardening, full Urdu/Hindi/Arabic translation pass, accessibility audit (Phase 6, issue `#7`).
- R8 optimization, reproducible signing checks, and `v0.1.0` APK release (Phase 7, issue `#8`).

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
