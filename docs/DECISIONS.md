# Architecture & Project Decision Log (ADRs)

Concise record of every Phase 0 technical, security, and operational decision
and its rationale.

| ID | Decision | One-Line Reason |
| --- | --- | --- |
| **ADR-001** | **MIT License** | Maximizes open-source adoption, downstream packaging (F-Droid/forks), and auditability with zero legal friction. |
| **ADR-002** | **Pin Flutter `3.41.3` (`.flutter-version`, Dart `^3.11.0`)** | Eliminates "works on my machine" drift across local dev and GitHub Actions CI runners. |
| **ADR-003** | **Android `minSdk 26`, `targetSdk 36`, `compileSdk 36`, JDK 17** | Covers ~95%+ active Android devices (Android 8.0+) while supporting modern Android 14–16 `connectedDevice` foreground services and Nearby Wi-Fi permissions. |
| **ADR-004** | **Pure-Dart `lib/core/` with zero Flutter/Android imports** | Enables millisecond-speed deterministic unit, fuzz, and N-node mesh simulator tests (`FakeMeshNetwork`) without emulators or physical phones. |
| **ADR-005** | **Hard manifest invariant: NO `android.permission.INTERNET`** | Guarantees offline-only operation at the OS sandbox level so MeshTalk can never leak telemetry or phone home, verified automatically in CI. |
| **ADR-006** | **Compact fixed-header binary wire format v1 (instead of CBOR/JSON/Protobuf)** | Minimizes untrusted parser attack surface, guarantees deterministic canonical bytes for `msgId` hashing, and fits cleanly inside Nearby Connections' 32 KiB `BYTES` limit. |
| **ADR-007** | **Ephemeral X25519 DH + BLAKE2b-256 KDF + XChaCha20-Poly1305 AEAD (with AAD) + inner Ed25519 signature** | Provides authenticated encryption with Associated Data binding immutable routing headers (`version`, `createdAt`, `expiresAt`, `recipientTag`) — which raw `crypto_box_seal` lacks — while keeping sender identity hidden from relays and defending against surreptitious forwarding. |
| **ADR-008** | **Separate Ed25519 (signing) and X25519 (encryption) identity keypairs** | Avoids cross-protocol key reuse and birational map subtleties while keeping QR identity payloads explicit. |
| **ADR-009** | **No Double Ratchet in v1 (sealed-box ephemeral DH instead)** | Asynchronous, lossy, multi-hour DTNs experience severe out-of-order and dropped packets that easily desynchronize stateful ratchets; v1 prioritizes reliable delivery and explicitly documents the lack of per-message forward secrecy in `THREAT_MODEL.md`. |
| **ADR-010** | **Daily rotating 8-byte `recipientTag` with `{day-1, day, day+1}` check** | Avoids expensive X25519 trial decryption on every relayed packet ($< 1.63 \times 10^{-19}$ false-positive window) while limiting passive cross-day clustering (same-day linkability is disclosed honestly). |
| **ADR-011** | **`sodium` (pure-Dart core interface) + `sodium_libs` (Flutter/Android native bundle)** | Keeps `lib/core/` free of Flutter dependencies (`sodium` works in pure Dart tests) while `sodium_libs` bundles prebuilt `libsodium` `.so` libraries cleanly into the Android APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`) in Phase 2. |
| **ADR-012** | **Google Nearby Connections (`P2P_CLUSTER`) as v1 Android transport** | Combines Bluetooth, BLE, and Wi-Fi Direct automatically across Android 8–16 with much higher reliability and throughput than raw BLE GATT alone; Play Services dependency is documented and alternative transports are tracked in issue `#9`. |
| **ADR-013** | **Drift + SQLCipher + Android Keystore for local persistence** | Gives type-safe reactive SQL queries in Dart with full at-rest database encryption backed by hardware Keystore wrapping (Phase 4). |
| **ADR-014** | **Riverpod 3 (`flutter_riverpod` + `riverpod_generator`) + `go_router` + `freezed`** | Provides compile-safe dependency injection, testable provider overrides, immutable state models, and declarative navigation. |
| **ADR-015** | **No network font loaders (`google_fonts` forbidden); use system/local bundled fonts only** | MeshTalk has zero internet permission and must render Latin, Urdu (Nastaliq/Arabic script), Hindi (Devanagari), and Arabic crisply completely offline. |
| **ADR-016** | **RTL-first localization (`en`, `ur`, `hi`, `ar`) via `flutter gen-l10n`** | Targets communities affected by internet blackouts (including South Asia & MENA) from day one rather than retrofitting RTL later. |
| **ADR-017** | **GitHub MCP for issue creation + manual fallback for repo topics & branch protection** | Roadmap issues `#1`–`#9` were created via GitHub MCP; repository settings not exposed via MCP (GitHub repo topics, branch protection rulesets, and signing secrets) are documented as an explicit manual checklist in `docs/STATUS.md`. |
