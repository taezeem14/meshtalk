# MeshTalk Documentation Index

Welcome to the MeshTalk technical documentation. Every major architectural,
cryptographic, protocol, routing, and testing decision lives here and stays
versioned alongside the code.

## Core Documents

| Document | Purpose |
| --- | --- |
| [`ARCHITECTURE.md`](ARCHITECTURE.md) | Feature-first app layout, pure-Dart `lib/core/` boundary rules, transport/storage interfaces, and performance budgets. |
| [`THREAT_MODEL.md`](THREAT_MODEL.md) | Brutally honest seven-adversary threat model, metadata exposure table, cryptographic assumptions, and residual risks. |
| [`PROTOCOL.md`](PROTOCOL.md) | Binary wire format v1, `Envelope` byte layout, X25519 + BLAKE2b + XChaCha20-Poly1305 + Ed25519 construction, `recipientTag` math, sync state machine, and delivery receipts. |
| [`ROUTING.md`](ROUTING.md) | v1 epidemic routing, v2 Binary Spray-and-Wait, priority queues, eviction rules, loop/replay prevention, rate limiting, and misbehavior scoring. |
| [`TESTING.md`](TESTING.md) | Automated test pyramid (`>= 90%` core coverage), fuzz/KAT/golden tests, Android 8–16 permission matrix, and real-device 2-phone / 3-phone test checklists. |
| [`DECISIONS.md`](DECISIONS.md) | Architecture Decision Records (ADRs) explaining every Phase 0 technical choice and trade-off. |
| [`STATUS.md`](STATUS.md) | Current Phase 0 implementation status, stubbed areas, items requiring personal security review, and manual maintainer checklist. |

## Project Root Documents

| Document | Purpose |
| --- | --- |
| [`../README.md`](../README.md) | Project overview, screenshots, APK download/verification, local dev guide, CI/CD, and roadmap. |
| [`../SECURITY.md`](../SECURITY.md) | Responsible disclosure policy, hard security invariants, and audit status. |
| [`../CONTRIBUTING.md`](../CONTRIBUTING.md) | Setup, Conventional Commits, PR quality gates, and security PR review rules. |
| [`../CODE_OF_CONDUCT.md`](../CODE_OF_CONDUCT.md) | Contributor Covenant v2.1 community standards. |
| [`../CHANGELOG.md`](../CHANGELOG.md) | Keep a Changelog version history. |

## Media & Screenshots

- [`screenshots/banner-placeholder.svg`](screenshots/banner-placeholder.svg) — MeshTalk hero banner vector graphic.
- `screenshots/` — Directory for future real-device screenshots and demos (populated in Phase 4+).
