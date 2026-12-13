# MeshTalk Project Status

**Current Milestone:** `v1.0.0` — Mesh Discovery/Reliability Overhaul & Pure Monochrome Hardware-Minimalist UI Redesign  
**Repository:** `https://github.com/taezeem14/meshtalk`  
**Audit Status:** **UNAUDITED** (pre-1.0 experimental software)

---

## 1. Phase Completion Matrix (Phases 0–7)

### Completed & Verified in Automated CI
- **Phase 0 (PR #10, merged, closes `#1`):** Flutter `3.41.3` / Dart `^3.11.0` scaffold (`dev.taezeem14.meshtalk`, `minSdk 26`, `targetSdk 36`, JDK 17), strict `very_good_analysis` lints, zero-`INTERNET` release manifest + CI guard, original adaptive vector icon, full `docs/` suite, CI/CD workflows (`ci.yml`, `build-apk.yml`, `nightly.yml`), roadmap issues `#1`–`#9`, core interfaces, and dark-first Material 3 Design System + LTR/RTL/Light/Dark tests.
- **Phase 1 (PR #20, merged, closes `#2`):** Pure-Dart models, compact binary wire codecs (`docs/PROTOCOL.md`), `InMemoryDedupStore`, `MeshBloomFilter`, `PeerRateLimiter`, `InMemoryRelayStore`, `SyncSession`, `MeshRouter`, and `FakeMeshNetwork` passing all 7 Section 11 scenarios.
- **Phase 2 (PR #21, merged, closes `#3`):** Production `SodiumCryptoService` (`sodium 3.4.6` / `sodium_libs 3.4.6+4`), `EnvelopeCrypto` (AAD-bound seal/open + Argon2id `MTBK` encrypted backup), `QrContactPayload`, `FlutterSecureKeyStore` (Android Keystore `EncryptedSharedPreferences`), and native `libsodium` RFC 7748/8032/BLAKE2b/AEAD/Argon2id CI tests.
- **Phase 3 (PR #22, merged, closes `#4`):** Android Kotlin Nearby Connections transport (`play-services-nearby:19.3.0`, `Strategy.P2P_CLUSTER`, `NearbyBridge.kt`, `MeshForegroundService.kt`, `PermissionHelper.kt`, `MeshBootReceiver.kt`, `MainActivity.kt`), explicit `tools:node="remove"` on `INTERNET`, Dart `AndroidNearbyTransport`, `AndroidPermissionBridge`, `TransportFake`, `AlternativeTransportStub`, and 12 platform-channel/parity tests.
- **Phase 4 (PR #23, merged, closes `#5`):** 9-table Drift SQLite database (`lib/data/db/mesh_database.dart`), `Drift*Repository` + `InMemory*Repository`, `UserDataExportService` (strictly excluding relay blobs and private keys), `FullWipeService`, lock-screen-redacted `LocalNotificationService`, Riverpod `MeshAppController`, `GoRouter` 4-tab shell, all 14 product screens, live Drift SQLite CI tests (`libsqlite3-dev`), and 2-phone end-to-end widget flow test.
- **Phase 5 (PR #24, merged, closes `#6`):** `SprayAndWaitPolicy` (binary copy split + privacy-preserving Wait-phase `hopsLeft = 1` direct delivery), opt-in local `ContactHistoryRouter`, `AdaptivePowerPolicy` wired to `WidgetsBindingObserver`, `PeerStatsRepository` persistence in `MeshRouter`, Settings/Mesh Status UI controls, and 50-node mobility benchmarks (`lib/core/` coverage **92.47%**).
- **Phase 6 (PR #25, merged, closes `#7`):** Biometric / device-PIN App Lock (`local_auth`, `FlutterFragmentActivity`, `AppLockService`, `AppLockScreen`), encrypted backup restore UI in `SecurityScreen`, **10,000+ input** fuzz suite across all 5 untrusted parsers, mid-sync process-kill & safe-resume integration test, and 4-language (`en`, `ur` RTL, `hi`, `ar` RTL) localization + 200% font-scale / `>= 48dp` a11y tests.
- **Phase 7 (Issue `#8`, in PR):** Android core library desugaring (`desugar_jdk_libs:2.1.4`) for release APK/AAB compilation, production R8/ProGuard keep rules (`android/app/proguard-rules.pro`), `libsqlite3-dev` in `build-apk.yml`, and final `README.md`, `CHANGELOG.md`, and `docs/STATUS.md` polish for `v0.1.0`.

### Intentionally Stubbed / Deferred to Post-v0.1.0 (`#9`)
- **Non-Play-Services transport (`lib/transport/alternative_transport_stub.dart`):** Raw BLE GATT / Wi-Fi Aware / Wi-Fi Direct fallback for de-Googled Android devices (feature-flagged off; tracked in issue `#9`).
- **SQLCipher full-file DB encryption:** v0.1.0 stores private cryptographic identity keys in Android Keystore (`EncryptedSharedPreferences`) and app/message state in Drift SQLite (WAL mode, `allowBackup="false"`). Full SQLCipher integration is tracked in issue `#9`.
- **Stretch messaging features:** Group channels, signed public emergency broadcasts, and chunked image/file transfers (feature-flagged off; tracked in issue `#9`).

---

## 2. Known Issues & Limitations

1. **Physical multi-phone field testing pending:** All pure-Dart core tests, native `libsodium` RFC 7748/8032 KATs, live Drift SQLite tests, 50-node mobility benchmarks, 10,000+ fuzz inputs, and 2-phone `TransportFake` widget flows pass in automated CI, while physical 2-phone and 3-phone Airplane Mode BLE/Wi-Fi Direct tests (`docs/TESTING.md §3`) must be executed by the maintainer on real Android hardware before public rollout.
2. **Google Play Services required in v0.1.0:** Nearby Connections requires Google Play Services on Android. De-Googled devices without Play Services are not yet supported (tracked in issue `#9`).
3. **Screenshots are SVG placeholders:** Capture real-device screenshots and a 3-phone Airplane Mode demo GIF during physical testing to replace placeholders in `docs/screenshots/`.
4. **OEM battery killers:** The in-app `BatteryGuideScreen` provides step-by-step instructions for Xiaomi, Samsung, Oppo/OnePlus, Vivo, and Huawei, but long-duration Doze survival must be validated on physical OEM devices.
5. **Release signing fallback:** Until the 4 Android keystore GitHub Secrets are configured, `build-apk.yml` and `nightly.yml` build R8-minified release APKs with debug signing fallback.

---

## 3. Residual Security Risks

Summary of open risks tracked in [`THREAT_MODEL.md`](THREAT_MODEL.md):

- **No third-party security audit.**
- **Metadata exposure:** Envelope sizes, timing, `msgId`, `hopsLeft`, and same-day `recipientTag` linkability are visible to relays and local mesh participants.
- **No per-message forward secrecy in v0.1.0:** Long-term recipient X25519 key compromise decrypts captured past ciphertexts.
- **No defense against malicious relays dropping packets or local RF jamming.**
- **Local SQLite plaintext at rest on rooted/unlocked devices:** While private keys live in Android Keystore (`EncryptedSharedPreferences`) and App Lock guards UI access, decrypted chat rows in Drift SQLite are not yet wrapped with SQLCipher (tracked in issue `#9`).
- **No defense against an OS-compromised or physically seized unlocked phone.**

---

## 4. Items Requiring Maintainer's Personal Security Review (Before Cutting Public `v0.1.0`)

Before tagging and distributing `v0.1.0` publicly, the maintainer MUST personally audit line by line:

- [ ] **Cryptography (`lib/core/crypto/`):**
  - `sodium_crypto_service.dart`: confirm all primitives call `libsodium` (`X25519`, `BLAKE2b-256`, `XChaCha20-Poly1305-IETF`, `Ed25519`, `Argon2id`) with deterministic `SecureKey.dispose()` zeroization and low-order all-zero X25519 shared-secret rejection.
  - `envelope_crypto.dart`: confirm AAD byte layout, domain separation strings, Ed25519 transcript binding `recipient_ik_enc_pub`, `{day-1, day, day+1}` `recipientTag` window, and `MTBK` Argon2id backup parameters.
- [ ] **Key Storage, App Lock & Panic Wipe (`lib/data/security/`, `lib/data/repositories/user_data_service.dart`):**
  - `secure_key_store.dart`: confirm Android `EncryptedSharedPreferences` handling and zero silent overwrite on corrupt key state.
  - `app_lock_service.dart`: confirm biometric/device-credential enforcement on launch and backgrounding.
  - `user_data_service.dart`: confirm `UserDataExportService` excludes relay blobs and private keys, and `FullWipeService` wipes keys, DB tables, logs, and notifications completely.
- [ ] **Untrusted Input Parsers (`lib/core/protocol/`, `lib/core/crypto/qr_contact_payload.dart`):**
  - `envelope_codec.dart`, `inner_plaintext_codec.dart`, `sync_frame_codec.dart`, `qr_contact_payload.dart`: verify strict bounds checks (`<= 16 KiB` envelope, `<= 2 KiB` plaintext), exact length matching, `msgId` recomputation, clock-skew bounds, and review `test/core/protocol/fuzz_test.dart` (10,000+ inputs).
- [ ] **Merged Release `AndroidManifest.xml`:**
  - Inspect `build/app/intermediates/merged_manifests/release/AndroidManifest.xml` from a release build artifact to verify `android.permission.INTERNET` is absent and every remaining permission is expected.

---

## 5. Maintainer Manual Setup & Release Checklist

Complete these steps manually before cutting the official signed `v0.1.0` GitHub Release:

- [ ] **Branch Protection (`main`):** In *Settings -> Branches*, require pull requests before merging, require all 3 `CI` jobs (`Flutter Check`, `Kotlin Lint (ktlint)`, `Security & Manifest Check`) to pass, and disallow force pushes and branch deletions.
- [ ] **Private Vulnerability Reporting:** Enable GitHub Security Advisories in *Settings -> Code security -> Private vulnerability reporting* so the advisory URL in `SECURITY.md` works.
- [ ] **Generate & Configure Android Release Keystore Secrets:**
  1. Generate a release keystore offline (never commit it or `key.properties`!):
     ```bash
     keytool -genkey -v -keystore meshtalk-release.keystore -alias meshtalk -keyalg RSA -keysize 4096 -validity 10000
     base64 -w 0 meshtalk-release.keystore > keystore.b64
     ```
  2. Add these 4 Repository Secrets in *Settings -> Secrets and variables -> Actions*:
     - `ANDROID_KEYSTORE_BASE64`
     - `ANDROID_KEYSTORE_PASSWORD`
     - `ANDROID_KEY_ALIAS`
     - `ANDROID_KEY_PASSWORD`
- [ ] **Execute Real-Device Hardware Tests:** Run Test A (2-phone Airplane Mode QR + E2EE chat) and Test B (3-phone `A — B — C` blind relay ferry) from [`docs/TESTING.md`](TESTING.md), and replace placeholder screenshots in `docs/screenshots/`.
- [ ] **Cut Signed `v0.1.0` Release:**
  ```bash
  git checkout main && git pull origin main
  git tag -s v0.1.0 -m "MeshTalk v0.1.0"
  git push origin v0.1.0
  ```
  This triggers `.github/workflows/build-apk.yml` to run the full test gate, build signed per-ABI APKs + universal APK + AAB + `SHA256SUMS.txt`, verify zero `android.permission.INTERNET` in the merged manifest, generate the APK size report, and publish the GitHub Release automatically.
