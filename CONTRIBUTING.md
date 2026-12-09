# Contributing to MeshTalk

Thank you for helping build an offline-first, open-source mesh messenger.
Whether you are fixing a typo in docs, adding Urdu/Hindi/Arabic localization
strings, writing simulator tests, or improving Android Nearby Connections
reliability, your contributions are welcome.

Before participating, please read our [Code of Conduct](CODE_OF_CONDUCT.md) and
[Security Policy](SECURITY.md).

## Development Setup

### Prerequisites

- **Flutter:** `3.41.3` (pinned in `.flutter-version`; Dart SDK `^3.11.0`)
- **Java JDK:** 17 (required by Android Gradle Plugin and Kotlin)
- **Android SDK:** `compileSdk 36`, `targetSdk 36`, `minSdk 26` (Android 8.0+)
- **Git:** configured with LF line endings (`.gitattributes` enforces LF on code
  and docs)

### First-Time Setup

```bash
git clone https://github.com/taezeem14/meshtalk.git
cd meshtalk
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
```

## Branching & Pull Request Workflow

1. Check open issues (`https://github.com/taezeem14/meshtalk/issues`) or open a
   discussion before starting large changes.
2. Create a focused branch off `main` (one feature or bug fix per branch):
   - `feat/<short-name>`
   - `fix/<short-name>`
   - `docs/<short-name>`
   - `refactor/<short-name>`
   - `test/<short-name>`
   - `ci/<short-name>`
3. Keep pull requests small, cohesive, and easy to review.
4. Reference the related issue in your PR description (e.g., `Closes #2` or
   `Refs #4`).

## Commit Convention

We follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):

```text
<type>(<optional scope>): <concise imperative summary>
```

Common types:
- `feat`: new user-facing or protocol capability
- `fix`: bug fix
- `docs`: documentation only
- `test`: adding or updating tests
- `refactor`: code change that neither fixes a bug nor adds a feature
- `perf`: performance or battery optimization
- `ci`: GitHub Actions or build pipeline changes
- `chore`: maintenance tasks (deps, formatting, tooling)

Examples:
- `feat(core): implement binary envelope v1 codec with bounds checks`
- `fix(transport): release wake lock when Nearby advertising stops`
- `docs(security): clarify recipientTag daily linkability in threat model`

## Quality Gates (Required Before Opening a PR)

Every PR runs through CI and must pass all of the following locally first:

1. **Formatting:**
   ```bash
   dart format --output=none --set-exit-if-changed .
   ```
2. **Static analysis (zero warnings, zero errors):**
   ```bash
   flutter analyze --fatal-infos --fatal-warnings
   ```
   We use `very_good_analysis` with `strict-casts`, `strict-inference`, and
   `strict-raw-types`.
3. **Architecture boundary check:**
   `lib/core/` must remain **pure Dart** — zero `package:flutter/*` imports and
   zero Android/platform channel imports. See
   [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).
4. **Tests & coverage:**
   ```bash
   flutter test --coverage
   ```
   - All unit, widget, golden, and simulator tests must pass.
   - `lib/core/` test coverage must stay **>= 90%**.
5. **Android manifest invariant:**
   `android.permission.INTERNET` must never appear in the merged release
   manifest.

## Security-Sensitive Pull Requests

PRs touching any of the following require extra scrutiny and explicit
maintainer sign-off:

- Cryptography (`lib/core/crypto/`, key derivation, signing, AEAD, `sodium`
  bindings)
- Key storage & Android Keystore / SQLCipher integration
- Wire format parsing / serialization (`lib/core/protocol/`)
- Android permissions, foreground service, or `AndroidManifest.xml`
- Routing spam/rate-limit defenses (`lib/core/routing/`)

For security-sensitive PRs, please include:
- A clear explanation of what threat or invariant is affected (citing
  [`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md) and
  [`docs/PROTOCOL.md`](docs/PROTOCOL.md)).
- Known-Answer Tests (KATs), tamper/negative tests, and fuzz/malformed-input
  tests where applicable.
- No new dependencies without strong justification and license check.

## Localization & RTL Contributions

MeshTalk targets English (`en`), Urdu (`ur`, RTL), Hindi (`hi`), and Arabic
(`ar`, RTL).

- Edit ARB files in `lib/l10n/` (`app_en.arb`, `app_ur.arb`, `app_hi.arb`,
  `app_ar.arb`).
- Run `flutter gen-l10n` and ensure `lib/l10n/untranslated.json` has no
  unexpected missing keys.
- Never hardcode left/right padding or alignment in UI code — use directional
  widgets (`EdgeInsetsDirectional`, `AlignmentDirectional`, `TextDirection`).
