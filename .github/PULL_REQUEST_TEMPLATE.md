## Summary

<!-- Briefly describe what this pull request changes and why. -->

## Linked Issue

<!-- Reference the issue this PR addresses, e.g. Closes #123 -->
Closes #

## Change Type

- [ ] Bug fix (non-breaking change fixing an issue)
- [ ] New feature (non-breaking change adding functionality)
- [ ] Breaking change (fix or feature causing existing behavior or wire format to change)
- [ ] Cryptography / Protocol change (`lib/core/crypto/`, `lib/core/protocol/`)
- [ ] Android native / Nearby Connections change (`android/`)
- [ ] Documentation update (`docs/`, `README.md`, etc.)
- [ ] CI / DevOps / Refactor / Chore

## Testing Performed

<!-- Describe the unit, widget, and on-device tests run to verify this change. -->

## Mandatory Checklist

- [ ] Unit and/or widget tests added or updated, and `flutter test` passes locally.
- [ ] `flutter analyze --fatal-infos --fatal-warnings` and `dart format --output=none --set-exit-if-changed lib test tools` pass with zero issues.
- [ ] Documentation (`docs/`, `README.md`, `CHANGELOG.md`) updated where applicable.
- [ ] Threat-model and security impact assessed against `docs/THREAT_MODEL.md`.
- [ ] **Offline invariant verified**: NO `android.permission.INTERNET` permission was added directly or transitively to the release `AndroidManifest.xml`.
- [ ] **Privacy & secret hygiene verified**: NO private keys, secrets, keystores, plaintext message bodies, or raw PII are logged or committed.
