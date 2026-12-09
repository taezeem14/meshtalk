# MeshTalk Architecture

MeshTalk is designed as a **strictly layered, feature-first Flutter + Android
application** built around a **pure-Dart, deterministic mesh core** (`lib/core/`).
Separating protocol, cryptography, and delay-tolerant routing from Flutter UI
and Android platform bindings allows us to simulate multi-node mesh topologies
in milliseconds inside `flutter test` with zero phones attached.

## Layer Diagram

```mermaid
flowchart TD
    subgraph UI["Presentation Layer (lib/features/)"]
        F1["onboarding/"]
        F2["chats/"]
        F3["contacts/"]
        F4["mesh_status/"]
        F5["settings/"]
    end

    subgraph APP["State & Wiring (Riverpod + go_router)"]
        R["Riverpod Providers & Controllers"]
        NAV["go_router + Localization (en/ur/hi/ar)"]
    end

    subgraph INFRA["Platform & Persistence Adapters"]
        DATA["lib/data/ (Drift + SQLCipher + Android Keystore)"]
        TRANS["lib/transport/ (PlatformChannel <-> Kotlin Nearby Service)"]
    end

    subgraph CORE["Pure-Dart Core (lib/core/) — ZERO Flutter/Android Imports"]
        PROTO["protocol/ (Binary Wire Codec & Sync State Machine)"]
        CRYPTO["crypto/ (libsodium Interfaces & Envelope Seal/Open)"]
        ROUTE["routing/ (Epidemic, Spray-and-Wait, Queues, Rate Limiter)"]
        SIM["simulator/ (FakeMeshNetwork — tests only / dev harness)"]
    end

    subgraph NATIVE["Android Native Layer (android/app/src/main/kotlin/)"]
        SVC["MeshForegroundService (connectedDevice)"]
        NC["Google Nearby Connections (P2P_CLUSTER)"]
        KS["Android Keystore / Keyguard Bridge"]
    end

    UI --> APP
    APP --> DATA
    APP --> TRANS
    APP --> CORE
    DATA --> CORE
    TRANS --> CORE
    TRANS --> SVC
    SVC --> NC
    DATA --> KS
```

## Hard Dependency Rules

1. **`lib/core/` MUST have zero Flutter and zero Android imports.**
   - Forbidden inside `lib/core/`: `package:flutter/*`, `dart:ui`,
     `package:flutter_riverpod/*`, `package:go_router/*`, `package:drift/*`,
     and any platform channel code.
   - Allowed inside `lib/core/`: Dart SDK (`dart:typed_data`, `dart:async`,
     `dart:convert`, `dart:math`), pure-Dart packages (`collection`, `meta`,
     `freezed_annotation`, pure-Dart `sodium` abstractions).
   - **Enforcement:** CI runs a static check verifying no forbidden imports exist
     under `lib/core/`.
2. **Features do not reach across into other features' private internals.**
   - Cross-feature communication goes through shared domain models in `lib/core/`
     or top-level Riverpod providers in `lib/app/`.
3. **Transport and storage implement interfaces defined in `lib/core/`.**
   - The router never knows whether bytes came from Google Nearby Connections on
     a Pixel phone or from `FakeMeshNetwork` in a Dart unit test.
4. **No `android.permission.INTERNET` anywhere in the dependency graph.**
   - Both app code and third-party plugins are audited against the merged release
     `AndroidManifest.xml`.

## Planned Directory Layout

```text
lib/
├── main.dart                     # App bootstrap, ProviderScope, error boundaries
├── app/
│   ├── router.dart               # go_router routes & guards
│   ├── theme/                    # Material 3 light/dark/high-contrast tokens
│   └── providers/                # Root DI wiring (clock, crypto, store, transport)
├── core/                         # PURE DART ONLY (>= 90% test coverage)
│   ├── crypto/                   # Identity keys, AEAD seal/open, signing, safety numbers
│   ├── protocol/                 # Envelope v1 binary codec, sync frames, receipts
│   ├── routing/                  # Router engine, priority queue, eviction, rate limiter
│   ├── interfaces/               # MeshTransport, EnvelopeStore, CryptoEngine, Clock
│   └── models/                   # Immutable domain entities (Envelope, Peer, Contact)
├── data/
│   ├── db/                       # Drift schema, DAOs, SQLCipher encryption setup
│   ├── keystore/                 # Android Keystore key wrapping bridge
│   └── repositories/             # Concrete Contact, Chat, and Envelope repositories
├── transport/
│   ├── nearby_transport.dart     # MeshTransport impl over MethodChannel / EventChannel
│   └── service_controller.dart   # Foreground service lifecycle & power mode control
├── features/
│   ├── onboarding/               # Key generation, handle setup, permission explainer
│   ├── chats/                    # Chat list, thread view, delivery state indicators
│   ├── contacts/                 # QR code identity exchange, safety number verification
│   ├── mesh_status/              # Nearby peers, relay queue stats, power mode toggle
│   └── settings/                 # Language (en/ur/hi/ar), lock, receipts toggle, panic wipe
└── l10n/
    ├── app_en.arb                # English (LTR)
    ├── app_ur.arb                # Urdu (RTL)
    ├── app_hi.arb                # Hindi (LTR)
    ├── app_ar.arb                # Arabic (RTL)
    └── generated/                # Generated AppLocalizations (flutter gen-l10n)

android/app/src/main/kotlin/dev/taezeem14/meshtalk/
├── MainActivity.kt               # FlutterEngine + MethodChannel / EventChannel wiring
├── transport/
│   ├── MeshForegroundService.kt  # foregroundServiceType="connectedDevice"
│   ├── NearbyMeshManager.kt      # Nearby Connections P2P_CLUSTER advertise/discover/send
│   └── PowerModeScheduler.kt     # Adaptive duty-cycling (Active / Balanced / Saver)
└── security/
    └── KeystoreBridge.kt         # Hardware-backed key wrapping (Android Keystore)
```

*(Note: In Phase 0, only the scaffold, localization templates, manifest baseline,
and docs exist. Core, crypto, transport, and feature modules are implemented in
Phases 1–5; see [`STATUS.md`](STATUS.md).)*

## Core Interface Boundaries

All platform-dependent concerns are inverted behind narrow interfaces in
`lib/core/interfaces/`:

| Interface | Responsibility | Production Impl | Test Impl |
| --- | --- | --- | --- |
| `MeshTransport` | Peer discovery stream, connection events, framed byte send/receive | `NearbyMeshTransport` (Kotlin Nearby Connections) | `FakeMeshTransport` (driven by `FakeMeshNetwork`) |
| `EnvelopeStore` | Persist envelopes, query inventory/unexpired IDs, priority eviction, replay set | `DriftEnvelopeStore` (Drift + SQLCipher) | `InMemoryEnvelopeStore` |
| `CryptoEngine` | X25519 DH, BLAKE2b-256, XChaCha20-Poly1305 AEAD, Ed25519 sign/verify, Argon2id | `SodiumCryptoEngine` (`libsodium` via FFI) | `SodiumCryptoEngine` (real libsodium in tests) or deterministic test harness for non-crypto unit tests |
| `Clock` | Monotonic / UTC wall-clock milliseconds | `SystemClock` | `FakeClock` (controllable skew & expiry testing) |
| `RandomSource` | CSPRNG byte generation | `SodiumRandomSource` | Seeded deterministic PRNG (simulator tests only, never production) |

## Android Native & Foreground Service Flow

```mermaid
sequenceDiagram
    participant UI as Flutter UI / Riverpod
    participant MC as MethodChannel / EventChannel
    participant SVC as MeshForegroundService (Kotlin)
    participant NC as Nearby Connections (P2P_CLUSTER)

    UI->>MC: startMesh(powerMode = BALANCED)
    MC->>SVC: startForegroundService(ACTION_START)
    SVC->>SVC: startForeground(id, notification, CONNECTED_DEVICE)
    SVC->>NC: startAdvertising() + startDiscovery()
    NC-->>SVC: onEndpointFound(peerId)
    SVC->>NC: requestConnection(peerId)
    NC-->>SVC: onConnectionResult(OK)
    SVC-->>MC: PeerConnectedEvent(peerId)
    MC-->>UI: Stream event -> Router starts HELLO/INVENTORY sync
    UI->>MC: sendFrame(peerId, bytes)
    MC->>SVC: sendPayload(Payload.fromBytes(bytes))
    SVC->>NC: sendPayload(peerId, payload)
```

Key native design constraints:
- **Android 14+ (`targetSdk 36`):** `MeshForegroundService` declares
  `android:foregroundServiceType="connectedDevice"` and starts only after the
  user has granted the required runtime Bluetooth / Nearby Wi-Fi permissions.
- **No background wake-lock abuse:** Duty-cycling (`Active`, `Balanced`,
  `Battery Saver`) reduces radio scan/advertise intervals when the screen is off
  or battery is low.
- **Graceful teardown:** Stopping mesh mode or pressing "Pause Mesh" in the
  persistent notification immediately stops advertising/discovery and stops the
  foreground service.

## Performance & Resource Budgets

These budgets are tracked from Phase 4 through Phase 7 release engineering:

| Metric | Target Budget | Measurement Method |
| --- | --- | --- |
| Cold start to first interactive frame | `< 2.0 s` on mid-range Android (e.g., Snapdragon 6xx/7xx) | `flutter run --profile --trace-startup` |
| UI frame rendering | Steady `60 fps` (frame build + raster `< 16 ms`) | Flutter DevTools frame timeline while scrolling 1,000-message chat |
| Release APK size (per ABI, `arm64-v8a`) | `< 25 MB` | `flutter build apk --release --split-per-abi` with R8 + resource shrinking |
| Envelope wire size | `<= 16 KiB` hard cap (`<= 2 KiB` plaintext) | Enforced by wire codec & unit/fuzz tests |
| Relay store disk footprint | `<= 50 MB` and `<= 5,000` envelopes (configurable) | Enforced by `EnvelopeStore` eviction policy |
| Background battery drain | `< 3% / hour` in Balanced mode, `< 1.5% / hour` in Battery Saver | Real-device 4-hour `adb shell dumpsys batterystats` test |
| Core unit test coverage | `>= 90%` line coverage on `lib/core/` | `flutter test --coverage` enforced in CI |
