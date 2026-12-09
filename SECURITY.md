# Security Policy

MeshTalk is built for people communicating when the internet is unavailable,
unreliable, or shut down. Because users may rely on MeshTalk in stressful or
high-stakes environments, we treat security honesty as a hard requirement:
we will never exaggerate what MeshTalk protects, and we will never hide what it
does not protect.

> **Audit Status:** MeshTalk has **NOT** undergone an independent third-party
> cryptographic or security audit. Do **not** rely on MeshTalk where life,
> physical safety, or legal liberty depends on unbreakable confidentiality or
> metadata anonymity.

## Supported Versions

MeshTalk is currently in active pre-1.0 development (Phase 0 scaffold). Security
fixes are applied only to the latest minor/patch release on `main`.

| Version | Supported |
| --- | --- |
| `main` (pre-release / `0.1.x`) | Yes |
| Older snapshots / tags | No |

## Reporting a Vulnerability (Responsible Disclosure)

**Please do not open a public GitHub issue for a suspected security
vulnerability.**

Instead, report vulnerabilities privately through GitHub Security Advisories:

1. Go to `https://github.com/taezeem14/meshtalk/security/advisories/new`.
2. Include:
   - Affected component(s) and version or commit SHA.
   - Step-by-step reproduction instructions or a minimal proof of concept.
   - Impact assessment (e.g., plaintext disclosure, forgery, crash/DoS on
     malformed wire frames, metadata leak, key extraction).
   - Any suggested remediation if you have one.

### Response Targets

This is an independent open-source project maintained on a best-effort basis,
not a staffed 24/7 SOC. Our target timelines are:

- **Initial acknowledgement:** within 72 hours.
- **Triage and severity confirmation:** within 7 days.
- **Coordinated disclosure:** we will work with you to agree on a disclosure
  date once a fix is verified and released (typically 30–90 days depending on
  severity and complexity).

We will credit reporters in the security advisory and `CHANGELOG.md` unless you
prefer to remain anonymous.

## Hard Security Invariants

These invariants are enforced in code review and CI. A pull request that breaks
any of them must be rejected:

1. **No `android.permission.INTERNET`:** The merged Android release manifest
   must never declare `android.permission.INTERNET`. CI inspects the merged
   manifest and fails the build if it appears.
2. **No custom cryptography:** All cryptographic primitives must come from
   `libsodium` (X25519, XChaCha20-Poly1305, Ed25519, BLAKE2b-256, Argon2id).
   No hand-rolled ciphers, KDFs, MACs, or signature schemes.
3. **Hardware-backed key wrapping where available:** Identity private keys and
   local database encryption keys are stored using Android Keystore-backed
   storage (`allowBackup="false"`, `fullBackupContent="false"`,
   `dataExtractionRules` excluding secrets), never written as plaintext to
   external storage, shared preferences, or logs.
4. **Zero telemetry, analytics, or crash-upload SDKs:** No Firebase, no Sentry,
   no Google Analytics, no network font loaders, no update-check pings.
5. **No sensitive data in logs:** Plaintext message bodies, private keys, shared
   secrets, and contact names must never be logged in release builds.
6. **Strict wire parser bounds:** Incoming binary frames are untrusted input.
   The wire codec enforces strict length checks, version checks, maximum
   envelope size (16 KiB), and maximum plaintext size (2 KiB) before allocating
   or decrypting.

## Honest Security Limitations

MeshTalk encrypts message contents end-to-end, **not** the entire physical or
radio environment around your phone. Read [`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md)
for the full seven-adversary analysis. In short, MeshTalk does **NOT** protect
against:

- **Metadata and traffic analysis:** Relay nodes and nearby radio observers can
  see envelope size, relay timing, hop count (`hopsLeft`), `msgId`,
  `createdAt`/`expiresAt`, and the daily-rotating 8-byte `recipientTag` (which
  is linkable across messages to the same recipient within the same UTC day).
- **Malicious relays dropping or delaying packets:** Any relay can silently drop
  your ciphertext or hold it until expiration. Delivery in a delay-tolerant mesh
  is best-effort, never guaranteed.
- **Stolen unlocked phone or OS compromise:** If an attacker has your unlocked
  device, spyware, or root/bootloader access, they can read messages you can
  read. (Optional app-level PIN/biometric lock and panic wipe reduce exposure
  but cannot defeat a compromised OS.)
- **Physical radio fingerprinting:** Bluetooth LE / Wi-Fi Direct / Google Nearby
  Connections operate at the OS radio layer and expose device proximity and
  OS-managed radio identifiers during active discovery/transfer.
- **No forward secrecy per message (v1):** v1 uses ephemeral sender X25519 keys
  per envelope to the recipient's static X25519 key (sealed-box construction).
  Compromising a recipient's long-term private key allows decrypting previously
  captured ciphertexts sent to that key. (Double Ratchet over an asynchronous,
  lossy, out-of-order DTN is intentionally deferred to avoid brittle session
  desync; see [`docs/PROTOCOL.md`](docs/PROTOCOL.md) and
  [`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md).)
- **No independent audit:** Bugs in implementation, key lifecycle, or native
  bindings could exist until thoroughly reviewed and audited.
