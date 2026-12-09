# Changelog

All notable changes to MeshTalk will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Phase 0 project scaffold:**
  - Flutter `3.41.3` / Dart `^3.11.0` project setup (`meshtalk`, application ID `dev.taezeem14.meshtalk`, Android `minSdk 26`, `targetSdk 36`, `compileSdk 36`, JDK 17).
  - Strict static analysis via `very_good_analysis` (`strict-casts`, `strict-inference`, `strict-raw-types`).
  - Hard security manifest baseline: no `android.permission.INTERNET`, `allowBackup="false"`, `fullBackupContent="false"`, and `supportsRtl="true"`.
  - Localization scaffolding (`l10n.yaml` + ARB templates for English, Urdu, Hindi, and Arabic).
  - Complete Phase 0 architecture, security, protocol, routing, testing, decision log, and status documentation (`docs/`).
  - Community governance files (`README.md`, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `LICENSE`).
  - Original SVG banner placeholder (`docs/screenshots/banner-placeholder.svg`) and screenshots directory structure.
  - Roadmap issues `#1`–`#9` tracking Phases 0 through 7 and v1.1 ideas.
