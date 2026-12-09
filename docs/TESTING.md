# MeshTalk Testing Strategy & Real-Device Checklists

MeshTalk combines **fast, deterministic automated testing** (so we can test
50-node mesh topologies and malformed binary packets in seconds on CI) with
**disciplined real-device Android testing** (because Bluetooth, Wi-Fi Direct,
Doze mode, and OEM battery killers only show their real behavior on physical
phones).

---

## 1. Automated Test Pyramid

```mermaid
flowchart TB
    E2E["Real-Device Manual & Integration Tests (2-phone & 3-phone Airplane Mode)"]
    GOLD["Widget & Golden Tests (LTR / RTL, Light / Dark, Text Scale 2.0x)"]
    SIM["Multi-Node Mesh Simulator Tests (FakeMeshNetwork: 3..50 nodes, partitions, churn)"]
    FUZZ["Crypto KAT, Tamper & Wire Fuzz Tests (libsodium vectors, bit flips, random bytes)"]
    UNIT["Pure-Dart Core Unit Tests (>= 90% coverage on lib/core/)"]

    E2E --> GOLD --> SIM --> FUZZ --> UNIT
```

### Coverage & Test Suites

| Layer | Location | Requirement / Scope |
| --- | --- | --- |
| **Core Unit Tests** | `test/core/` | **`>= 90%` line coverage** enforced on `lib/core/` (envelope codec, routing engine, priority queue, eviction, tombstone replay, rate limiter, misbehavior scoring, clock skew). |
| **Crypto KAT & Tamper Tests** | `test/core/crypto/` | Known-Answer Tests (KATs) against `libsodium` vectors (X25519, BLAKE2b-256, XChaCha20-Poly1305, Ed25519, Argon2id). Single-bit flip tests on every header byte, AAD byte, ciphertext byte, tag byte, and signature byte — every tamper MUST fail cleanly. Surreptitious-forwarding test (re-encrypting Alice->Bob payload to Carol MUST fail signature check). |
| **Wire Fuzz Tests** | `test/core/protocol/` | 10,000+ randomized, truncated, oversized (`> 16 KiB`), boundary-length, and mutated frames fed into `EnvelopeCodec.decode()`. Must never throw unhandled exceptions or allocate unbounded memory. |
| **Mesh Simulator (`FakeMeshNetwork`)** | `test/core/simulator/` | Deterministic simulated radio topologies with `FakeClock`: 2-node direct, 3-node line (`A - B - C` where `A` and `C` never meet), store-and-carry ferry (`B` walks from `A` to `C`), 20-node sparse graph, packet loss (`30%`), mid-transfer disconnect/resume, malicious drop relay, and spammer flood test. |
| **Widget & Golden Tests** | `test/features/` | Verified across **Light & Dark themes**, **LTR (`en`, `hi`) & RTL (`ur`, `ar`)**, and large accessibility text scaling (`2.0x`). |
| **Android Native / Integration** | `android/app/src/test/` & `integration_test/` | Kotlin unit tests for permission matrix logic, payload framing, and power-mode scheduler; Flutter integration tests on emulator/device. |

### Running Tests Locally

```bash
# Format & static analysis
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings

# Full test suite with coverage
flutter test --coverage

# Run pure-Dart core tests only (fast inner loop)
flutter test test/core/
```

---

## 2. Android 8–16 Permission Matrix (`minSdk 26` – `targetSdk 36`)

Google Nearby Connections requires different runtime permissions depending on
Android API level. `MeshForegroundService` MUST NOT start until the required
permissions for the device's API level are granted.

> **Hard Invariant:** `android.permission.INTERNET` is **NEVER** declared at any
> API level.

| Permission | API 26–28 (Android 8–9) | API 29–30 (Android 10–11) | API 31–32 (Android 12–12L) | API 33 (Android 13) | API 34–36 (Android 14–16) | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| `BLUETOOTH` | Install (`maxSdkVersion=30`) | Install (`maxSdkVersion=30`) | — | — | — | Legacy BT |
| `BLUETOOTH_ADMIN` | Install (`maxSdkVersion=30`) | Install (`maxSdkVersion=30`) | — | — | — | Legacy BT discovery |
| `ACCESS_WIFI_STATE` | Install | Install | Install | Install | Install | Wi-Fi Direct state |
| `CHANGE_WIFI_STATE` | Install | Install | Install | Install | Install | Wi-Fi Direct peer setup |
| `ACCESS_COARSE_LOCATION` | Runtime (`maxSdkVersion=28`) | — | — | — | — | Required by OS for BLE/Wi-Fi scan on API 26–28 |
| `ACCESS_FINE_LOCATION` | — | Runtime (`maxSdkVersion=32`) | Runtime (`maxSdkVersion=32`) | — | — | Required by Nearby on API 29–32 |
| `BLUETOOTH_ADVERTISE` | — | — | Runtime | Runtime | Runtime | Android 12+ nearby BLE |
| `BLUETOOTH_CONNECT` | — | — | Runtime | Runtime | Runtime | Android 12+ BT sockets |
| `BLUETOOTH_SCAN` | — | — | Runtime (`neverForLocation`) | Runtime (`neverForLocation`) | Runtime (`neverForLocation`) | Android 12+ BLE scan |
| `NEARBY_WIFI_DEVICES` | — | — | — | Runtime (`neverForLocation`) | Runtime (`neverForLocation`) | Android 13+ replaces Location for Wi-Fi Direct |
| `POST_NOTIFICATIONS` | — | — | — | Runtime (recommended) | Runtime (recommended) | Displays persistent mesh foreground notification |
| `FOREGROUND_SERVICE` | Install (API 28+) | Install | Install | Install | Install | Persistent mesh service |
| `FOREGROUND_SERVICE_CONNECTED_DEVICE` | — | — | — | — | Install + `foregroundServiceType="connectedDevice"` | Mandatory on Android 14+ (`targetSdk 34–36`) |
| `INTERNET` | **FORBIDDEN** | **FORBIDDEN** | **FORBIDDEN** | **FORBIDDEN** | **FORBIDDEN** | Checked by CI on merged manifest |

---

## 3. Real-Device Manual Test Checklists

Before tagging any release (starting from Phase 3/4), run and record results for
the following tests on physical Android hardware.

### Test A: 2-Phone Airplane Mode QR Exchange & Direct E2EE Chat

**Equipment:** 2 Android phones (Phone A, Phone B), preferably different OEMs /
Android versions (e.g., Android 11 + Android 14+).

- [ ] Install the signed release APK on both phones.
- [ ] Verify in Android App Info -> Permissions that **no Network/Internet
      permission** exists.
- [ ] Turn **Airplane Mode ON** on both phones (mobile data off, SIM disabled).
- [ ] Re-enable **Bluetooth** and **Wi-Fi** manually while Airplane Mode stays
      ON (do **not** connect to any Wi-Fi router/AP).
- [ ] Complete onboarding on both phones; grant requested Nearby/Bluetooth
      permissions; verify persistent Mesh foreground notification appears.
- [ ] On Phone A, open **My QR Code**. On Phone B, scan Phone A's QR code (and
      vice versa) and confirm both show **Verified** badge with matching Safety
      Numbers.
- [ ] Send a UTF-8 message including English, Urdu (`سلام`), Hindi (`नमस्ते`),
      Arabic (`مرحبا`), and emoji from A -> B.
- [ ] Verify status on A transitions: `queued` -> `relayed` -> `delivered`.
- [ ] Verify message arrives intact on B within `< 15 seconds` at ~3 m distance.
- [ ] Reply from B -> A and verify `replyTo` preview renders cleanly in both LTR
      and RTL locales.
- [ ] Toggle **Delivery Receipts OFF** for Contact A on Phone B, send a message
      from A -> B, verify B receives it while A stays at `relayed` (no receipt
      emitted).

### Test B: 3-Phone Store-and-Forward Line Topology (`A — B — C`)

**Equipment:** 3 Android phones (Phone A = Sender, Phone B = Relay Ferry,
Phone C = Recipient). **Phone B does NOT have A or C as contacts.**

- [ ] Put all 3 phones in Airplane Mode with Bluetooth + Wi-Fi ON (no router).
- [ ] Exchange QR keys between **A and C only** beforehand (or at start), then
      physically separate A and C completely out of radio range (e.g., different
      floors/rooms or > 80 m apart; confirm A and C show 0 nearby peers).
- [ ] Confirm Phone B has a fresh install and **zero contacts** (blind relay).
- [ ] On Phone A, send 3 messages to Phone C while isolated. Verify status stays
      `queued`.
- [ ] Walk Phone B next to Phone A for 30 seconds.
  - [ ] Verify Mesh Status on A shows peer B connected and status moves to
        `relayed`.
  - [ ] Verify Mesh Status on B shows `relay queue >= 3` and **zero readable
        chats** in B's chat list.
- [ ] Walk Phone B away from A and over to Phone C (keeping A out of range).
- [ ] Wait up to 30 seconds next to Phone C.
  - [ ] Verify Phone C receives and decrypts all 3 messages from Phone A in
        order.
  - [ ] Verify Phone C queues signed delivery receipts back to B.
- [ ] Walk Phone B back to Phone A.
  - [ ] Verify Phone A receives the signed receipts and updates all 3 messages
        to `delivered`.

### Test C: Background, Doze Mode & Screen-Off Relay

- [ ] Lock Phone B (screen off) for 15 minutes with MeshTalk running in
      `Balanced` mode.
- [ ] Walk Phone A near locked Phone B and send a message to C.
- [ ] Verify Phone B wakes/syncs via `MeshForegroundService` without opening the
      UI and forwards the message when carried to C.
- [ ] Record battery delta via `adb shell dumpsys batterystats` over a 2-hour
      idle + occasional-sync window.

### Test D: Reboot Persistence & Encrypted Storage

- [ ] Queue 2 unsent messages on Phone A and store 3 relayed envelopes on Phone B.
- [ ] Reboot both phones completely.
- [ ] Unlock phones, open MeshTalk, verify:
  - [ ] Identity keys, contacts, chat history, and queued/relayed envelopes
        survive reboot intact.
  - [ ] If app PIN/biometric lock is enabled, chats remain locked until
        authenticated.
- [ ] Test **Panic Wipe** on a test device: verify database, keys, and relay
      queue are completely gone after wipe and restart.

### Test E: OEM Battery-Killer Survival

Test on at least one aggressive OEM device (Xiaomi MIUI/HyperOS, Oppo ColorOS,
Vivo FuntouchOS, Samsung OneUI, or Huawei EMUI) when available:

- [ ] Follow the in-app OEM battery-optimization guidance ("Unrestricted" /
      disable battery saver for MeshTalk / enable Autostart).
- [ ] Swipe MeshTalk away from Recents or leave screen off for 30 minutes.
- [ ] Verify whether `MeshForegroundService` stays alive or restarts cleanly,
      and document any OEM-specific quirks in [`STATUS.md`](STATUS.md) and
      `README.md`.
