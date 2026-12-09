<div align="center">

<!-- 1. HERO -->
<img src="docs/screenshots/banner-placeholder.svg" alt="MeshTalk Banner — Offline End-to-End Encrypted Mesh Messenger" width="100%" />

# MeshTalk

**No Wi-Fi. No SIM. No cell towers. No servers. Just phones passing encrypted notes like it's back-row high school — except with `libsodium`. 📡🔐**

[![CI](https://github.com/taezeem14/meshtalk/actions/workflows/ci.yml/badge.svg)](https://github.com/taezeem14/meshtalk/actions/workflows/ci.yml)
[![Latest Release](https://img.shields.io/github/v/release/taezeem14/meshtalk?include_prereleases&label=release&color=10B981)](https://github.com/taezeem14/meshtalk/releases)
[![Downloads](https://img.shields.io/github/downloads/taezeem14/meshtalk/total?color=22D3EE)](https://github.com/taezeem14/meshtalk/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Flutter 3.41](https://img.shields.io/badge/Flutter-3.41.3-02569B?logo=flutter&logoColor=white)](.flutter-version)
[![Kotlin](https://img.shields.io/badge/Kotlin-Android%20Native-7F52FF?logo=kotlin&logoColor=white)](android/app/build.gradle.kts)
[![Android 8+](https://img.shields.io/badge/Android-8.0%2B%20(API%2026--36)-3DDC84?logo=android&logoColor=black)](android/app/build.gradle.kts)
[![Offline-First](https://img.shields.io/badge/network-0%25%20internet%20perm-064E3B)](android/app/src/main/AndroidManifest.xml)
[![E2EE](https://img.shields.io/badge/crypto-libsodium%20E2EE-F59E0B)](docs/PROTOCOL.md)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)
[![GitHub Stars](https://img.shields.io/github/stars/taezeem14/meshtalk?style=social)](https://github.com/taezeem14/meshtalk/stargazers)

> 🚧 **Heads up:** MeshTalk `v0.1.0` (Phases 0–7) is feature-complete in code and automated CI (pure-Dart core, `libsodium` E2EE, Android Nearby Connections transport, Drift SQLite, Binary Spray-and-Wait, Biometric App Lock, 10,000+ fuzz tests, and 4-language RTL UI), **unaudited**, and awaiting physical multi-phone hardware field tests & maintainer release signing. Check [`docs/STATUS.md`](docs/STATUS.md) for the exact security review & release checklist.

</div>

---

## 2. What is this? 🤷‍♂️

**MeshTalk** is an open-source, offline-first, end-to-end encrypted, store-and-forward **mesh messenger for Android**.

When the internet gets pulled — whether it's an **internet shutdown** (like Kashmir, where blackouts can last days or months), an **earthquake/flood** knocking out cell towers, or a **50,000-person festival/campus** where 5G turns into a decorative icon — normal chat apps just spin forever.

MeshTalk doesn't even ask Android for `android.permission.INTERNET`. Literally zero cloud servers, zero phone numbers, zero email accounts, zero SIM cards, zero telemetry. Your phone talks directly to nearby phones over **Bluetooth + Wi-Fi Direct** (via Google Nearby Connections), and messages hop from pocket to pocket until they reach your friend.

**Why zero servers / accounts / SIMs?**
- A server can be blocked, seized, subpoenaed, or DDoS'd. No server = nothing to shut down.
- Phone numbers and SIMs tie your identity to telecom carriers (and don't work during blackouts anyway).
- Your identity is just a cryptographic keypair born locally on your phone. Scan a friend's QR code IRL, verify Safety Numbers, and you're locked in.

---

## 3. How it works 🏃‍♂️💨📱

MeshTalk is a **Delay-Tolerant Network (DTN)** — fancy computer-science speak for **store-carry-forward**:

```mermaid
flowchart LR
    A["Phone A (You)\nEncrypts & signs\nfor Phone C"]
    B["Phone B (Stranger walking by)\nStores sealed ciphertext\nCannot read it"]
    C["Phone C (Your Friend)\nMatches daily recipientTag\nDecrypts & verifies"]

    A -- "Hop 1: Bluetooth / Wi-Fi Direct\n(hopsLeft: 8 -> 7)" --> B
    B -- "Carries in pocket\nacross town / campus" --> B
    B -- "Hop 2: Bluetooth / Wi-Fi Direct\n(hopsLeft: 7 -> 6)" --> C
    C -. "Optional signed receipt\nhops back" .-> A
```

Here's the real talk on how store-and-forward works:
1. You write a message to Friend C while completely offline (even in Airplane Mode with Bluetooth + Wi-Fi on).
2. Your phone seals it with **XChaCha20-Poly1305** so **only Friend C** can open it, and parks it in your local outbox (`queued`).
3. When *anyone* running MeshTalk walks within ~10–50 meters of you, both phones silently sync missing envelopes (`relayed`). That stranger's phone **cannot** read your message or even tell who sent it.
4. Later, when that stranger (or someone *they* walked past) gets near Friend C, the envelope jumps over, Friend C decrypts it, verifies your Ed25519 signature, and (if enabled) sends a signed receipt back (`delivered`).

> ⏱️ **Reality check:** Because messages literally hitchhike on human beings walking around, delivery can take **5 seconds** (same room), **20 minutes to 12 hours** (across a neighborhood), or **never arrive** if no relay chain connects before the envelope expires (default **24 hours**, max **8 hops**). No magic satellites here — just physics and math.

---

## 4. Screenshots & Demo GIFs 📸

*Real-device screenshots and 3-phone Airplane Mode demo GIFs land in Phase 4 & Phase 7. Placeholder paths are already wired under [`docs/screenshots/`](docs/screenshots/):*

| Screen / Flow | Preview | Status |
| --- | --- | --- |
| **Chat List & Delivery States** (`queued` / `relayed` / `delivered`) | `docs/screenshots/chat-list.png` *(placeholder)* | Planned (Phase 4) |
| **E2EE Chat Thread (LTR & RTL Urdu/Arabic)** | `docs/screenshots/chat-thread-rtl.png` *(placeholder)* | Planned (Phase 4) |
| **In-Person QR Exchange & Safety Numbers** | `docs/screenshots/qr-verify.png` *(placeholder)* | Planned (Phase 2/4) |
| **Live Mesh Status & Relay Queue** | `docs/screenshots/mesh-status.png` *(placeholder)* | Planned (Phase 4) |
| **3-Phone Multi-Hop Demo (`A -> B -> C` Airplane Mode)** | `docs/screenshots/three-phone-hop.gif` *(placeholder)* | Planned (Phase 4/7) |

---

## 5. Features ✨

- **💬 Messaging (Zero-Internet Native)**
  - 1-on-1 end-to-end encrypted text chats + quoted replies (`replyTo`), up to `2 KiB` plaintext per message.
  - Honest 3-stage delivery states: `queued` (on your phone) → `relayed` (handed to ≥1 peer) → `delivered` (cryptographically signed receipt from recipient).
  - Per-contact delivery receipt toggle if you want tighter metadata privacy.
- **🕸️ Mesh & Store-and-Forward Routing**
  - Automatic nearby discovery and anti-entropy sync over Bluetooth / Wi-Fi Direct (`P2P_CLUSTER`).
  - Bounded epidemic routing (`8` hops, `24h` default TTL) **and** **Binary Spray-and-Wait** (Wait-phase `hopsLeft = 1` direct delivery) plus an opt-in strictly local contact-history heuristic.
  - Strict priority queue (`own undelivered > receipts > relayed`) — relay traffic will **never** evict your own unsent messages.
  - Per-peer token-bucket rate limiter and misbehavior scoring persisted to `peer_stats` to blunt casual spam/flooding.
  - Adaptive power modes (`Low`, `Balanced`, `Max reach`) with foreground pending-queue boost on an Android `connectedDevice` foreground service.
- **🔒 Security & Privacy**
  - Hard OS-level guarantee: **NO `android.permission.INTERNET` permission** (verified in CI on the merged release manifest).
  - `libsodium` E2EE + detached Ed25519 signatures + AEAD header binding.
  - Local Drift SQLite (WAL mode) + Android Keystore-backed private key storage (`EncryptedSharedPreferences`), `allowBackup="false"`, Argon2id encrypted identity backup export/restore, biometric/PIN App Lock, and confirmed Panic Wipe.
  - Zero telemetry, zero analytics, zero crash uploaders, zero external font requests.
- **🌍 UX, Accessibility & RTL-First Design**
  - Built from day one for **English (`en`)**, **Urdu (`ur`, RTL)**, **Hindi (`hi`)**, and **Arabic (`ar`, RTL)**.
  - Material 3 light/dark/high-contrast themes, full directional layouts, TalkBack semantics, and `2.0x` font scaling support.

---

## 6. Security & Privacy 🛡️

*(Turning off the jokes here. If you are considering using MeshTalk in an internet blackout or sensitive situation, please read this carefully.)*

> ⚠️ **NOT INDEPENDENTLY AUDITED:** MeshTalk has **NOT** undergone an independent third-party cryptographic or security audit. Treat pre-1.0 releases as experimental software. **Do not rely on MeshTalk if your physical safety, freedom, or life depends on unbreakable confidentiality or metadata anonymity.**

### Cryptographic Primitives (`libsodium` only — zero custom crypto)

| Purpose | Primitive | Implementation |
| --- | --- | --- |
| Ephemeral Key Agreement | **X25519** | `libsodium` (`crypto_scalarmult`) |
| Key Derivation & Hashing (`msgId`, `recipientTag`, Safety Numbers) | **BLAKE2b-256** | `libsodium` (`crypto_generichash`) |
| Authenticated Encryption (with header AAD) | **XChaCha20-Poly1305 (IETF)** | `libsodium` (`crypto_aead_xchacha20poly1305_ietf`) |
| Sender & Receipt Authentication | **Ed25519** | `libsodium` (`crypto_sign_detached`) |
| Optional Local Passphrase KDF | **Argon2id** | `libsodium` (`crypto_pwhash`) |

### What IS Protected
- **Message content & sender identity in transit:** Relay phones and passive RF sniffers cannot read message text, `replyTo` links, or who sent the message.
- **Header & payload integrity:** Immutable routing headers (`version`, `createdAt`, `expiresAt`, `recipientTag`) are bound into the AEAD Associated Data (AAD) and verified via `msgId` (`BLAKE2b-256`).
- **Impersonation & surreptitious forwarding:** Once you scan a friend's QR code or verify their Safety Number, nobody can forge a message from them or re-wrap a message meant for someone else as if it were meant for you.
- **Zero internet leaks:** Without `android.permission.INTERNET`, Android itself blocks the app from opening network sockets.

### What is NOT Protected (Brutal Honesty)
- **Metadata & traffic analysis:** Relays and nearby mesh participants **can** see packet size, timing, `msgId`, `createdAt`/`expiresAt`, `hopsLeft`, and the 8-byte daily rotating **`recipientTag`**. Within a single UTC day, all messages to the same recipient share the same `recipientTag` — and anyone who already knows a person's public key can compute their `recipientTag` for any day.
- **Malicious relays dropping or delaying messages:** Any intermediate phone can silently blackhole your ciphertext or sit on it until it expires.
- **Stolen unlocked phone or OS spyware:** If an adversary takes your phone while unlocked (or compromises Android itself), they can read whatever chats are stored locally. Optional app lock and Panic Wipe reduce exposure but cannot beat a compromised OS.
- **No per-message forward secrecy in v1:** v1 uses ephemeral sender X25519 keys against the recipient's static X25519 key (sealed-box style) because stateful Double Ratchets desynchronize badly on lossy multi-hour DTNs. If a recipient's long-term private key is later extracted, previously captured ciphertexts sent to that key can be decrypted.
- **Radio presence:** Nearby Bluetooth/Wi-Fi sniffers can tell your phone is actively running MeshTalk.

👉 Read the full seven-adversary analysis in **[`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md)** and our disclosure policy in **[`SECURITY.md`](SECURITY.md)**.

---

## 7. Download the APK 📦

*(First signed release APK drops at `v0.1.0` in Phase 7; nightly test builds run automatically once CI is live.)*

- **Stable Releases:** [`github.com/taezeem14/meshtalk/releases`](https://github.com/taezeem14/meshtalk/releases)
- **Nightly / Dev Builds:** [`Actions -> Nightly Build`](https://github.com/taezeem14/meshtalk/actions/workflows/nightly.yml) *(unsigned or debug-signed — for testing only)*

### Which APK should I grab?
- **`meshtalk-vX.Y.Z-arm64-v8a.apk`** *(Recommended — smaller, `< 25 MB`)*: Works on almost every Android phone released since ~2017.
- **`meshtalk-vX.Y.Z-universal.apk`**: Larger fallback if you're on an older 32-bit `armeabi-v7a` device or x86 emulator.

### Verify `SHA256SUMS.txt` Before Installing
Download both the `.apk` and `SHA256SUMS.txt` from the release page, then verify:

```powershell
# Windows PowerShell
Get-FileHash .\meshtalk-v0.1.0-arm64-v8a.apk -Algorithm SHA256
Get-Content .\SHA256SUMS.txt
```

```bash
# Linux / macOS
sha256sum -c SHA256SUMS.txt --ignore-missing
# (on macOS use: shasum -a 256 -c SHA256SUMS.txt)
```

### Install & Permissions Checklist
1. **Enable "Install unknown apps"** for your browser or file manager in Android Settings when prompted.
2. **Grant Nearby / Bluetooth / Location permissions** when MeshTalk asks (Android 8–12 requires Location permission for Bluetooth/Wi-Fi scans; Android 13–16 uses Nearby Wi-Fi Devices + Bluetooth — MeshTalk never tracks or stores GPS coordinates).
3. **Google Play Services requirement (v1):** v1's transport uses **Google Nearby Connections**, which requires Google Play Services on the device. De-Googled ROMs without Play Services are not supported in v1 yet (tracked in issue [#9](https://github.com/taezeem14/meshtalk/issues/9)).

### OEM Battery-Optimization Tips (Don't let your phone yeet the relay service 🔋)
Android OEMs aggressively kill background services. For reliable pocket-to-pocket relaying, exempt MeshTalk:
- **Xiaomi (MIUI / HyperOS):** *App Info → Battery saver → No restrictions* AND enable **Autostart**.
- **Oppo / Realme (ColorOS) & OnePlus (OxygenOS):** *App Info → Battery usage → Allow background activity* + *Allow auto-launch*.
- **Vivo / iQOO (FuntouchOS):** *App Info → Battery → High background power consumption*.
- **Samsung (OneUI):** *App Info → Battery → Unrestricted* (and exclude from *Sleeping / Deep sleeping apps*).
- **Huawei / Honor (EMUI / MagicOS):** *Settings → Battery → App launch → MeshTalk → Manage manually* (enable Auto-launch, Secondary launch, Run in background).

See [dontkillmyapp.com](https://dontkillmyapp.com/) if your OEM invents a new toggle next week.

---

## 8. Tech Stack 🧰

| Layer | Tech / Pinned Version | Why We Chose It |
| --- | --- | --- |
| **UI Framework** | Flutter `3.41.3` (Dart `^3.11.0`) | Fast Material 3 UI, strong RTL/i18n (`en`, `ur`, `hi`, `ar`), deterministic widget & golden tests. |
| **State & DI** | `flutter_riverpod ^3.0.0` + `riverpod_generator ^4.0.0` | Compile-safe DI and clean provider overrides for testing without globals. |
| **Routing / Models** | `go_router ^17.0.0` + `freezed ^3.1.0` | Declarative routes + immutable domain models with zero boilerplate bugs. |
| **Linting** | `very_good_analysis ^10.0.0` | Strict casts, strict inference, strict raw types — zero warnings allowed in CI. |
| **Cryptography** | `libsodium` (`sodium` + `sodium_libs`, Phase 2) | Audited, battle-tested X25519 / XChaCha20-Poly1305 / Ed25519 / BLAKE2b / Argon2id. |
| **Local Storage** | Drift + SQLCipher + Android Keystore (Phase 4) | Reactive type-safe SQLite with at-rest encryption and hardware-backed key wrapping. |
| **Native Mesh Transport** | Kotlin (JDK 17) + Google Nearby Connections (`P2P_CLUSTER`, Phase 3) | Automatic BLE + Bluetooth + Wi-Fi Direct handoff across Android 8–16 (`minSdk 26`, `targetSdk 36`). |
| **Localization** | `flutter_localizations` + ARB (`l10n.yaml`) | Zero network calls, first-class RTL for Urdu & Arabic + Devanagari for Hindi. |

---

## 9. Architecture 🏗️

`lib/core/` is **100% pure Dart** — zero Flutter imports, zero Android imports. That lets us run full 50-node store-and-forward mesh simulations in milliseconds inside `flutter test`.

```mermaid
flowchart TD
    FEAT["lib/features/\n(onboarding, chats, contacts, mesh_status, settings)"]
    APP["lib/app/\n(Riverpod providers, go_router, M3 theme, l10n)"]
    DATA["lib/data/\n(Drift + SQLCipher + Android Keystore)"]
    TRANS["lib/transport/\n(MethodChannel / EventChannel -> Kotlin Nearby Service)"]
    CORE["lib/core/  [PURE DART ONLY — >= 90% coverage]\n(protocol codec, libsodium interfaces, routing, FakeMeshNetwork)"]

    FEAT --> APP
    APP --> DATA
    APP --> TRANS
    APP --> CORE
    DATA --> CORE
    TRANS --> CORE
```

### Folder Tree

```text
meshtalk/
├── lib/
│   ├── main.dart               # App entrypoint
│   ├── app/                    # Router, Riverpod DI, Material 3 themes (Phase 4)
│   ├── core/                   # Pure-Dart protocol, crypto, routing & simulator (Phases 1-2)
│   ├── data/                   # Drift + SQLCipher DB & Keystore bridge (Phase 4)
│   ├── transport/              # Nearby Connections Dart adapter (Phase 3)
│   ├── features/               # Feature-first screens: onboarding, chats, contacts, mesh_status, settings
│   └── l10n/                   # app_en.arb, app_ur.arb, app_hi.arb, app_ar.arb
├── android/app/src/main/
│   ├── AndroidManifest.xml     # Hard invariant: NO android.permission.INTERNET
│   └── kotlin/.../meshtalk/    # MeshForegroundService + NearbyMeshManager + KeystoreBridge
├── test/                       # Unit (>=90% core), crypto KAT/tamper, fuzz, simulator, golden tests
└── docs/                       # ARCHITECTURE, THREAT_MODEL, PROTOCOL, ROUTING, TESTING, DECISIONS, STATUS
```

Full architectural rules and performance budgets live in **[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)**.

---

## 10. Protocol & Routing Summary 📡

### Wire Protocol v1 ([`docs/PROTOCOL.md`](docs/PROTOCOL.md))

| Property | Specification |
| --- | --- |
| **Format** | Compact fixed-header big-endian binary (`116 B` header + ciphertext; zero external parser) |
| **Hard Caps** | Envelope `<= 16 KiB` (fits Nearby's 32 KiB `BYTES` payload); plaintext `<= 2 KiB` |
| **Envelope ID (`msgId`)** | `BLAKE2b-256` over all immutable fields (excludes `hopsLeft`) |
| **Encryption** | Ephemeral X25519 DH → BLAKE2b-256 KDF → XChaCha20-Poly1305 AEAD with 25B header AAD |
| **Authenticity** | Inner Ed25519 signature covering body, timestamps, and recipient's X25519 pubkey |
| **Recipient Tag** | `BLAKE2b-256("meshtalk-v1-rtag" \|\| rpk \|\| day)[0..8]`, checked across `{day-1, day, day+1}` (FP $< 1.63 \times 10^{-19}$) |
| **Sync Handshake** | `HELLO -> INVENTORY (exact <= 128, Bloom > 128) -> WANT -> ENVELOPE -> ACK / DONE` |

### Store-and-Forward Routing ([`docs/ROUTING.md`](docs/ROUTING.md))

| Mechanism | Specification |
| --- | --- |
| **v1 / v2 Algorithms** | v1: Bounded Epidemic Routing → v2 (Phase 5): Binary Spray-and-Wait |
| **Defaults** | `24h` TTL (max `72h`), `8` hops max, `50 MB` / `5,000` envelope store cap |
| **Priority Queue** | `Own undelivered` > `Delivery receipts` > `Relayed envelopes` |
| **Eviction Order** | Expired → `hopsLeft == 0` → oldest relays → receipts. **NEVER silently drops own undelivered.** |
| **Loop & Spam Defenses** | `msgId` deduplication + `72h` tombstone cache + per-peer token bucket + misbehavior cooldowns |

---

## 11. Testing 🧪

You shouldn't need three phones glued to your desk just to test a routing bug.

- **`FakeMeshNetwork` Simulator:** A deterministic pure-Dart radio simulator (with `FakeClock`) that models 2-node direct links, 3-node `A — B — C` ferries, 50-node graphs, 30% packet loss, mid-transfer disconnects, malicious drop relays, and spammer floods — all running in milliseconds inside `flutter test`.
- **Automated Quality Gates:**
  - `lib/core/` line coverage **`>= 90%`**
  - Crypto Known-Answer Tests (KATs) + single-bit tamper tests on every header/ciphertext/signature byte
  - `10,000+` malformed/fuzz frame parser tests
  - Golden tests across Light/Dark themes, LTR (`en`, `hi`), RTL (`ur`, `ar`), and `2.0x` text scale
- **Real-Device Verification:**
  - **2-Phone Airplane Mode Test:** QR key exchange, Safety Number match, direct E2EE chat (English + Urdu + Hindi + Arabic), receipt toggle.
  - **3-Phone Line Topology (`A — B — C`):** `A` and `C` stay out of range while blind relay `B` (zero contacts) physically carries encrypted envelopes from `A` to `C` and receipts back to `A`.
  - **Background/Doze, Reboot & OEM Battery-Killer Tests.**

```bash
# Run all tests with coverage
flutter test --coverage
```

Full Android 8–16 permission matrix and step-by-step field checklists live in **[`docs/TESTING.md`](docs/TESTING.md)**.

---

## 12. Run It Locally 💻

### Prerequisites
- **Flutter:** `3.41.3` (see [`.flutter-version`](.flutter-version); Dart SDK `^3.11.0`)
- **Java JDK:** 17
- **Android SDK:** `compileSdk 36`, `targetSdk 36`, `minSdk 26` (Android 8.0+)
- **Git**

### Clone, Generate, Test & Build

#### Windows (PowerShell)
```powershell
git clone https://github.com/taezeem14/meshtalk.git
cd meshtalk
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n

# Verify formatting, analysis, and tests
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test

# Run on a connected Android device
flutter run

# Build split release APKs
flutter build apk --release --split-per-abi
```

#### Linux / macOS (bash / zsh)
```bash
git clone https://github.com/taezeem14/meshtalk.git
cd meshtalk
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n

dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test

flutter run
flutter build apk --release --split-per-abi
```

### Troubleshooting FAQ
- **Permissions keep getting denied / peers aren't discovered:** On Android 8–12, **Location services (system toggle)** must also be turned ON in Quick Settings for OS BLE/Wi-Fi Direct scans, even though MeshTalk never reads GPS. On Android 13–16, grant both *Nearby devices* and *Notifications*.
- **"Nearby Connections unavailable" error:** Confirm the device has **Google Play Services** installed and up to date (required for v1 transport).
- **Relay stops 5 minutes after locking screen:** Check the OEM battery-optimization steps in Section 7 above and confirm the persistent MeshTalk notification is visible.
- **`build_runner` / `gen-l10n` conflicts:** Re-run `flutter clean; flutter pub get; dart run build_runner build --delete-conflicting-outputs; flutter gen-l10n`.

---

## 13. CI/CD ⚙️

MeshTalk uses three GitHub Actions workflows:

```mermaid
flowchart LR
    PR["Push / PR to main"] --> CI["ci.yml (Workflow: CI)\nformat, analyze, pure-Dart check,\nno-INTERNET manifest check,\nflutter test + core coverage >= 90%"]
    TAG["Git Tag v*.*.*\n(e.g. v0.1.0)"] --> REL["build-apk.yml\nDecode keystore, build split + universal\nrelease APKs, generate SHA256SUMS.txt,\npublish GitHub Release"]
    CRON["Nightly Schedule / Manual"] --> NIGHT["nightly.yml\nBuild dev APK artifact\nfor field testing"]
```

### How to Cut a Release
1. Bump `version:` in `pubspec.yaml` and update `CHANGELOG.md`.
2. Merge to `main` and ensure `CI` is green.
3. Tag and push:
   ```bash
   git tag v0.1.0
   git push origin v0.1.0
   # or: git tag v0.1.0 && git push --tags
   ```
   `build-apk.yml` builds signed `arm64-v8a`, `armeabi-v7a`, `x86_64`, and `universal` APKs, computes `SHA256SUMS.txt`, verifies `INTERNET` is absent from the merged release manifest, and publishes the GitHub Release.

### Required GitHub Repository Secrets (for Signed Releases)

Add these four secrets under *Settings → Secrets and variables → Actions*:

| Secret Name | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded contents of your `.jks` release keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password (`storePassword`) |
| `ANDROID_KEY_ALIAS` | Key alias inside the keystore (e.g. `meshtalk-release`) |
| `ANDROID_KEY_PASSWORD` | Key password (`keyPassword`) |

#### Generate a Release Keystore & Base64-Encode It Locally
*(Never commit `.jks` or `key.properties` to git! Back up your keystore offline — losing it means you can never sign upgrades for existing installs.)*

```bash
keytool -genkeypair -v \
  -keystore meshtalk-release.jks \
  -alias meshtalk-release \
  -keyalg RSA -keysize 4096 -validity 10000
```

Base64 encode (copy output into `ANDROID_KEYSTORE_BASE64`):

```powershell
# Windows PowerShell
[Convert]::ToBase64String([IO.File]::ReadAllBytes(".\meshtalk-release.jks")) | Set-Clipboard
```

```bash
# Linux
base64 -w 0 meshtalk-release.jks

# macOS
base64 -i meshtalk-release.jks | tr -d '\n'
```

---

## 14. Roadmap, Community, FAQ & Credits 🗺️

### Roadmap

Every phase is tracked publicly in [GitHub Issues](https://github.com/taezeem14/meshtalk/issues):

| Issue | Phase | Scope |
| --- | --- | --- |
| [#1](https://github.com/taezeem14/meshtalk/issues/1) | **Phase 0** | Project scaffold, CI/CD, threat model & design system *(in progress)* |
| [#2](https://github.com/taezeem14/meshtalk/issues/2) | **Phase 1** | Pure-Dart mesh core, wire protocol, router & N-node simulator |
| [#3](https://github.com/taezeem14/meshtalk/issues/3) | **Phase 2** | Libsodium E2EE crypto, identity, QR exchange & safety numbers |
| [#4](https://github.com/taezeem14/meshtalk/issues/4) | **Phase 3** | Android Kotlin Nearby Connections transport & foreground service |
| [#5](https://github.com/taezeem14/meshtalk/issues/5) | **Phase 4** | Drift persistence & full product UI |
| [#6](https://github.com/taezeem14/meshtalk/issues/6) | **Phase 5** | Multi-hop hardening, Spray-and-Wait & adaptive power modes |
| [#7](https://github.com/taezeem14/meshtalk/issues/7) | **Phase 6** | Security polish, fuzzing, localization & accessibility pass |
| [#8](https://github.com/taezeem14/meshtalk/issues/8) | **Phase 7** | Release engineering, R8 optimization, signing & `v0.1.0` release |
| [#9](https://github.com/taezeem14/meshtalk/issues/9) | **v1.1 Ideas** | Alternative transports (pure BLE / Wi-Fi Aware), chunking, groups & iOS study |

### Community & Policies
- **Contributing:** Read [`CONTRIBUTING.md`](CONTRIBUTING.md) (Conventional Commits, PR checklist, `>= 90%` core coverage).
- **Code of Conduct:** [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) (Contributor Covenant v2.1).
- **Security Policy:** [`SECURITY.md`](SECURITY.md) (Private disclosure via GitHub Security Advisories).
- **Full Docs Index:** [`docs/README.md`](docs/README.md).

### Quick FAQ
- **Does MeshTalk work on iOS?** Not in v1. Android Nearby Connections is Android-only, and iOS severely restricts background BLE/peer-to-peer relaying. An iOS + pure-BLE feasibility study is tracked in [#9](https://github.com/taezeem14/meshtalk/issues/9).
- **Can I send voice notes, photos, or group chats?** v1 focuses on rock-solid, low-bandwidth `<= 2 KiB` encrypted text messages so packets survive tiny encounter windows. Chunked media and group chats are tracked in [#9](https://github.com/taezeem14/meshtalk/issues/9).
- **Will relaying strangers' messages eat all my storage or battery?** Storage is strictly capped at `50 MB` / `5,000` envelopes by default (configurable), and adaptive duty-cycling (`Balanced` / `Battery Saver`) throttles scanning when your screen is off.
- **How far does one hop reach?** Usually `10–30 m` indoors and `30–100 m` outdoors line-of-sight, depending on phone antennas and Bluetooth/Wi-Fi Direct handoff. Longer distances happen by physical carry-and-forward.

### Credits & Attributions
- **[libsodium](https://doc.libsodium.org/)** — Modern, misuse-resistant cryptography (ISC License).
- **[Google Nearby Connections](https://developers.google.com/nearby/connections/overview)** — Offline peer-to-peer BLE/Bluetooth/Wi-Fi Direct transport for Android.
- **[Flutter](https://flutter.dev/)**, **[Drift](https://drift.simonbinder.eu/)**, **[Riverpod](https://riverpod.dev/)**, and **[Freezed](https://pub.dev/packages/freezed)** — Open-source Dart & Flutter ecosystem packages.

### License
Released under the **[MIT License](LICENSE)** — Copyright © 2026 Muhammad Taezeem Tariq (`taezeem14`).

---

## 15. One Last Thing ✌️

Built for the moments when the bars disappear, the Wi-Fi icon gets an exclamation mark, and people still need to check in on each other.

**If you think offline, server-less, encrypted communication should exist in everyone's pocket — drop a ⭐ on [`taezeem14/meshtalk`](https://github.com/taezeem14/meshtalk) and come hack on an issue with us.** 📡💚
