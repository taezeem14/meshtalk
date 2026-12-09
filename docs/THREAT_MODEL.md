# MeshTalk Threat Model

> **Read This First:** MeshTalk has **NOT** undergone an independent third-party
> security audit. Even with strong encryption primitives (`libsodium`), an
> offline delay-tolerant mesh network leaks significant **metadata** by design.
> If your physical safety, freedom, or life depends on anonymity or guaranteed
> delivery against a well-resourced adversary, **do not rely on MeshTalk**.

This document defines MeshTalk's security goals, explicitly models **seven
adversaries**, documents what is and is not protected, and lists residual risks.

## Security Goals

1. **End-to-end confidentiality of message content:** Intermediate relay phones
   and nearby radio sniffers cannot read message bodies, reply references, or
   sender identities inside encrypted envelopes.
2. **End-to-end authenticity & integrity:** A recipient can verify that a
   message was authored by the holder of the sender's Ed25519 identity key and
   was not tampered with in transit (including immutable header fields bound via
   AEAD Associated Data).
3. **Zero network dependency:** MeshTalk never declares
   `android.permission.INTERNET`, never phones home, and requires no accounts,
   phone numbers, SIM cards, or central servers.
4. **Graceful degradation under abuse:** Malformed packets, replay storms, or
   flooding peers must not crash the app, exhaust disk space, or evict a user's
   own undelivered messages.

## Explicit Non-Goals (v1)

- **Metadata anonymity / traffic-analysis resistance:** MeshTalk is **not** Tor
  or a mixnet. Nearby observers and relays see packet sizes, timing, hop counts,
  and same-day recipient tags.
- **Per-message forward secrecy (Double Ratchet):** v1 uses ephemeral sender
  X25519 keys against the recipient's static X25519 key (sealed-box style).
  Compromising a recipient's long-term private key allows decrypting past
  captured ciphertexts addressed to that key. (A Double Ratchet over an
  asynchronous, lossy, multi-hour store-and-forward mesh introduces severe state
  desynchronization risk; forward-secrecy improvements are deferred to v2+.)
- **Guaranteed or real-time delivery:** Store-and-forward DTN delivery depends
  on physical human mobility and cooperative relays.
- **Defending against a compromised OS / spyware:** If an attacker has root,
  kernel malware, or screen-recording access on an endpoint phone, no userspace
  messenger can protect plaintext displayed on screen.

---

## Seven-Adversary Analysis

### 1. Passive Sniffer Nearby (BLE / Wi-Fi Direct RF Observer)

- **Capability:** Sits within radio range (10–100 m) with SDR/Bluetooth/Wi-Fi
  capture hardware, passively logging Nearby Connections discovery traffic and
  any unencrypted link frames.
- **What IS protected:**
  - Message body, sender Ed25519 public key, sender signature, and `replyTo`
    reference are encrypted with XChaCha20-Poly1305.
  - Even if Nearby Connections' own link-layer encryption were broken or
    disabled, MeshTalk's application-layer E2EE remains intact.
- **What is NOT protected:**
  - The sniffer can detect that a nearby device is running MeshTalk (service ID
    and Nearby Connections traffic patterns).
  - Radio-level metadata: approximate physical proximity, transmission timing,
    burst sizes, and OS-managed Bluetooth/Wi-Fi MAC rotation behavior.
  - If the sniffer joins the mesh passively (see Adversary 2), it also sees
    envelope headers.
- **Mitigations:**
  - Mandatory application-layer E2EE independent of transport encryption.
  - Coarse length padding buckets (planned in Phase 2/6) to slightly obscure
    exact message character counts within the 2 KiB plaintext cap.

### 2. Malicious Relay (Compromised Intermediate Phone)

- **Capability:** Runs a modified MeshTalk client that connects to peers,
  collects envelopes, inspects every header field, attempts to modify headers or
  ciphertext, replays old envelopes, or selectively drops/delays traffic.
- **What IS protected:**
  - **Confidentiality:** Cannot decrypt ciphertext or discover the sender's
    identity.
  - **Header & ciphertext integrity:** Modifying `version`, `createdAt`,
    `expiresAt`, `recipientTag`, `ephemeralPublicKey`, `nonce`, or `ciphertext`
    breaks `msgId` verification AND breaks XChaCha20-Poly1305 AAD/tag checks at
    the recipient.
  - **Replay after expiry:** Expired envelopes are rejected by receivers and
    relays. Valid replays are deduplicated by `msgId`.
- **What is NOT protected:**
  - **Dropping / delaying (blackhole / grayhole attack):** A malicious relay can
    silently discard envelopes or hold them until `expiresAt`.
  - **`hopsLeft` manipulation:** Because `hopsLeft` is mutable per hop, a
    malicious relay can decrement it to `0` (suppressing further forwarding) or
    reset it to `maxHops` (extending propagation slightly within the TTL).
  - **Envelope metadata:** The relay sees `msgId`, `createdAt`, `expiresAt`,
    `hopsLeft`, ciphertext length, and daily-rotating `recipientTag`.
- **Mitigations:**
  - Multi-path epidemic / Spray-and-Wait replication routes around isolated
    blackhole relays.
  - Relays clamp `hopsLeft` to `[0, maxHops]` and enforce hard TTL ceilings.
  - Delivery receipts (when enabled) let the sender know whether delivery
    actually succeeded, though absence of a receipt cannot distinguish a drop
    from an offline recipient.

### 3. Impersonator (Active MITM / Identity Spoofer)

- **Capability:** Attempts to pose as Alice when talking to Bob, either during
  initial contact exchange or by forging envelopes claiming to be from Alice.
- **What IS protected:**
  - Once Alice and Bob exchange public keys out-of-band (QR code scan in person)
    or verify their **Safety Number** (`BLAKE2b` fingerprint of both identity
    keys), an attacker cannot forge a valid Ed25519 signature for Alice.
  - Signing covers the recipient's X25519 public key and envelope timestamps,
    preventing a malicious recipient from re-encrypting Alice's inner signed
    message to Carol and making it appear Alice wrote to Carol (surreptitious
    forwarding defense).
- **What is NOT protected:**
  - **Unverified key exchange:** If Bob accepts an identity key over an
    untrusted channel (e.g., someone else's screenshot or relayed QR) without
    verifying the Safety Number in person or via a trusted voice call, an
    attacker can MITM the initial key binding.
  - **Compromised sender device:** If an attacker steals Alice's unlocked phone
    and extracts or uses her signing key, they can sign genuine messages as
    Alice.
- **Mitigations:**
  - Primary contact addition is **in-person QR code scan** (containing Ed25519 +
    X25519 public keys and display name).
  - Visual Safety Number comparison screen with explicit "Verified" badge per
    contact.
  - Clear UI warning whenever a contact is unverified.

### 4. Spammer / Flooder (Storage, Bandwidth & Battery DoS)

- **Capability:** Generates thousands of bogus or oversized envelopes (random
  ciphertexts with valid headers) to fill neighbors' relay queues, evict real
  messages, or drain batteries.
- **What IS protected:**
  - **App stability:** Strict binary parser rejects frames `> 16 KiB`, malformed
    lengths, invalid versions, or bad `msgId` hashes immediately before storage.
  - **Own undelivered messages:** Eviction policy **never** silently drops the
    user's own undelivered outbound messages to make room for relay traffic.
  - **Disk space:** Hard storage cap (`50 MB` or `5,000` envelopes by default).
- **What is NOT protected:**
  - **Relay queue displacement:** Because relays cannot verify whether a random
    ciphertext belongs to a real recipient (no global PKI or proof-of-work in
    v1), a determined Sybil attacker cycling peer IDs can degrade relay cache
    hit rates in their immediate physical vicinity.
  - **Local radio saturation:** At the RF layer, a jammer or aggressive
    advertiser can still degrade Bluetooth/Wi-Fi throughput nearby.
- **Mitigations:**
  - Per-peer token-bucket rate limiter (envelopes/minute and bytes/minute).
  - Per-peer misbehavior scoring with automatic exponential backoff / cooldown
    for peers sending invalid frames, oversized payloads, expired garbage, or
    excessive volume.
  - Priority queuing (`own undelivered > delivery receipts > relayed envelopes`).
  - Optional future mitigation (v1.1+): lightweight client puzzle / PoW stamp on
    relayed envelopes if field abuse warrants it.

### 5. Stolen / Seized Unlocked Phone

- **Capability:** Adversary physically takes the device while unlocked (or
  coerces unlock) and inspects the app UI or file system via ADB/forensics.
- **What IS protected:**
  - **Optional app lock (PIN / biometric):** Adds a secondary lock screen before
    revealing chats if the phone is snatched while unlocked and the app has
    timed out.
  - **Panic wipe:** One-action destructive wipe (accessible from settings and
    optional lock-screen trigger) deletes the SQLCipher database, keys in
    Android Keystore, and relay queue.
  - **No cloud backups:** `allowBackup="false"`, `fullBackupContent="false"`,
    and `dataExtractionRules` prevent Google Drive / ADB backup exfiltration.
- **What is NOT protected:**
  - **Full plaintext access if app is already unlocked:** Any message currently
    stored in the local chat database can be read once the attacker is inside
    the unlocked app.
  - **Forensic recovery of deleted flash blocks:** Flash wear-leveling means
    deleting files cannot guarantee physical erasure of flash cells (though
    destroying the Keystore-wrapped SQLCipher DB key renders ciphertext blocks
    unrecoverable if the key itself is destroyed).
  - **Relay cache forensics:** Encrypted relay envelopes in transit do not
    reveal plaintext, but their presence proves the phone was relaying MeshTalk
    traffic.
- **Mitigations:**
  - Configurable auto-lock timeout and disappearing messages / local history
    retention controls (planned Phase 4/6).
  - Cryptographic key destruction on panic wipe (delete Android Keystore alias
    first, then unlink DB files).
  - `FLAG_SECURE` option to block screenshots and Android Recents thumbnails.

### 6. Stolen Locked Phone

- **Capability:** Adversary obtains the phone while locked (screen off / BFU or
  AFU state) and attempts offline flash extraction or backup extraction.
- **What IS protected:**
  - Local Drift SQLite database is encrypted at rest with **SQLCipher** using a
    256-bit key wrapped by **Android Keystore** (hardware-backed TEE / StrongBox
    when supported by the device), combined with optional user passphrase via
    **Argon2id**.
  - Identity private keys (Ed25519 + X25519) are encrypted with Keystore-backed
    wrapping keys and never written in plaintext to disk or external storage.
  - Android File-Based Encryption (FBE) protects app private storage while
    locked (especially Before First Unlock, BFU).
- **What is NOT protected:**
  - **Weak device PIN / lockscreen:** If the device's own lockscreen is weak or
    unlocked via Cellebrite/forensic exploits on unpatched Android versions,
    After First Unlock (AFU) Keystore keys without a separate MeshTalk
    passphrase may become accessible.
  - **Running foreground service in AFU:** While the phone is locked *after*
    first unlock (AFU), the background mesh service may still be relaying
    encrypted envelopes in memory.
- **Mitigations:**
  - Recommend strong device screen lock + optional separate MeshTalk Argon2id
    passphrase for high-risk users.
  - Keep database encryption key outside backups and zeroize sensitive key
    buffers in memory when the app locks.

### 7. Traffic-Analysis Observer (Single-Point or Multi-Point Correlation)

- **Capability:** Places multiple passive listening phones or malicious relays
  around a city/campus/neighborhood to log all `msgId`, `recipientTag`,
  `createdAt`, `hopsLeft`, and packet sizes over time.
- **What IS protected:**
  - Message contents and sender identity remain encrypted.
  - `recipientTag` rotates every UTC day (`dayNumber = floor(unixSec / 86400)`),
    so tags from Monday cannot trivially be linked to Tuesday without knowing
    the recipient's public key.
- **What is NOT protected:**
  - **Same-day recipient linkability:** All messages sent to Bob on the same UTC
    day share the same 8-byte `recipientTag` (and anyone who already knows Bob's
    public key can compute Bob's `recipientTag` for any day!).
  - **Path and origin tracing:** Observing `hopsLeft = 8` (initial value) from a
    peer strongly suggests that peer originated the message (or is 1 hop away).
  - **Social graph inference:** Observing delivery receipts (`recipientTag` of
    Alice appearing shortly after a message with `recipientTag` of Bob) reveals
    who is talking to whom.
  - **Packet size correlation:** Ciphertext length closely tracks plaintext
    length unless padded.
- **Mitigations:**
  - Daily `recipientTag` rotation limits cross-day passive clustering for
    observers who do *not* hold the target's public key.
  - Delivery receipts are **togglable per contact** (users concerned about
    two-way traffic correlation can disable receipts).
  - Optional randomized initial hop jitter (documented in
    [`ROUTING.md`](ROUTING.md)) reduces trivial origin fingerprinting, though
    cannot eliminate multi-point RF triangulation.

---

## Honest Metadata Visibility Matrix

| Metadata Field | Visible to Nearby RF Sniffer | Visible to Relay Phone | Visible to Recipient | Notes |
| --- | --- | --- | --- | --- |
| Message body & `replyTo` | No | No | Yes | XChaCha20-Poly1305 encrypted |
| Sender identity (Ed25519 pubkey) | No | No | Yes | Encrypted inside inner plaintext |
| `msgId` (32 bytes) | Only if joins mesh | **Yes** | Yes | Required for deduplication & sync inventory |
| `createdAt` / `expiresAt` | Only if joins mesh | **Yes** | Yes | Required for TTL enforcement; AAD-bound |
| `hopsLeft` (1 byte) | Only if joins mesh | **Yes** | Yes | Decremented per hop; reveals distance |
| `recipientTag` (8 bytes) | Only if joins mesh | **Yes** | Yes | Rotates daily; **computable by anyone holding recipient's pubkey** |
| Ciphertext size | Approx. (radio frame) | **Yes** | Yes | Reveals approximate message length |
| Physical proximity / timing | **Yes** | **Yes** | Indirectly | Inherent to local Bluetooth / Wi-Fi Direct |
| Device running MeshTalk | **Yes** | **Yes** | Yes | Nearby Connections service ID discovery |

## Cryptographic Assumptions

1. `libsodium` implementations of X25519, XChaCha20-Poly1305 (IETF), Ed25519,
   BLAKE2b-256, and Argon2id are sound and side-channel hardened.
2. Android's CSPRNG (`libsodium` `randombytes_buf` backed by `getrandom` /
   `/dev/urandom`) produces unpredictable 192-bit nonces and ephemeral keys.
3. Device clocks are loosely synchronized (within ±15 minutes) for TTL and
   `recipientTag` 3-day window (`day - 1`, `day`, `day + 1`) matching. Extreme
   clock drift (> 24 hours) will cause delivery failures until clocks are
   corrected.

## Residual Risks Requiring User Awareness

- **No independent audit yet:** Treat v0.x releases as experimental software.
- **Google Play Services dependency (v1):** Nearby Connections currently relies
  on Google Play Services on Android. Devices without Play Services (e.g.,
  de-Googled GrapheneOS/LineageOS without microG) cannot use the v1 Nearby
  Connections transport; alternative transports (pure BLE GATT / Wi-Fi Aware)
  are tracked in issue `#9`.
- **No perfect forward secrecy in v1:** Protect long-term device backups and use
  app lock + panic wipe if device seizure is a realistic threat.
