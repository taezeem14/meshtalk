# MeshTalk Wire Protocol Specification (v1)

This document specifies **MeshTalk Wire Protocol v1**: the binary envelope
format, cryptographic construction, daily recipient tag derivation, peer sync
handshake, and signed delivery receipts.

---

## 1. Design Choice: Compact Binary Wire Format vs. CBOR

MeshTalk v1 uses a **fixed-header, length-prefixed compact binary format**
(big-endian / network byte order) instead of CBOR, JSON, or Protobuf.

Why compact binary over CBOR/JSON/Protobuf?

1. **Zero external parser attack surface:** The wire parser handles untrusted
   bytes arriving over Bluetooth / Wi-Fi Direct from strangers. Writing a ~150-line
   fixed-offset bounds-checked parser in pure Dart eliminates an entire class of
   nested-container, indefinite-length, or allocator DoS bugs common in generic
   CBOR/JSON/Protobuf decoders.
2. **Deterministic canonical encoding for `msgId`:** `msgId` is a `BLAKE2b-256`
   hash of immutable envelope fields. Generic formats (CBOR/JSON/Protobuf) have
   non-canonical representations (map key ordering, varint padding, float
   encoding) unless wrapped in strict canonicalization rules. Fixed-width
   big-endian fields have exactly one valid byte representation.
3. **Predictable overhead inside Nearby Connections' byte cap:** Google Nearby
   Connections `Payload.Type.BYTES` has a practical hard ceiling of **32 KiB**
   (`ConnectionsClient.MAX_BYTES_DATA_SIZE = 32768`). Capping MeshTalk envelopes
   at **16 KiB (`16,384` bytes)** with a compact **116-byte fixed header**
   guarantees every envelope fits comfortably inside a single `BYTES` payload
   with room for sync framing.
4. **Trivial fuzzing and cross-language verification:** Every field has a fixed
   byte offset, making differential testing and fuzz testing straightforward.

---

## 2. Hard Size & Time Limits

| Constant | Value | Rationale |
| --- | --- | --- |
| `PROTOCOL_VERSION` | `0x01` (1 byte) | Forward-compatible version dispatch |
| `ENVELOPE_HEADER_BYTES` | `116` bytes | Fixed binary header before ciphertext |
| `MAX_ENVELOPE_BYTES` | `16,384` bytes (16 KiB) | Comfortably below Nearby Connections 32 KiB `BYTES` limit |
| `MAX_PLAINTEXT_BYTES` | `2,048` bytes (2 KiB) | Bounds inner payload, keeps relay storage predictable |
| `AEAD_TAG_BYTES` | `16` bytes | Poly1305 authentication tag |
| `DEFAULT_MAX_HOPS` | `8` | Limits network-wide flooding diameter |
| `DEFAULT_TTL_MS` | `86,400,000` ms (24 hours) | Default envelope lifetime |
| `MAX_TTL_MS` | `259,200,000` ms (72 hours) | Hard upper bound; relays reject longer TTLs |
| `MAX_CLOCK_SKEW_FUTURE_MS` | `900,000` ms (+15 minutes) | Rejects far-future `createdAt` timestamps |

---

## 3. Envelope Binary Layout (v1)

All multi-byte integers are unsigned **big-endian** (`uint16_be`, `uint64_be`).

```text
Offset  Size (bytes)  Field                 Mutability   Description
──────  ────────────  ────────────────────  ───────────  ──────────────────────────────────────────
  0          1        version               Immutable    Protocol version (must be 0x01)
  1         32        msgId                 Immutable    BLAKE2b-256 over immutable fields (see §3.1)
 33          8        createdAt             Immutable    Unix timestamp in milliseconds (uint64_be)
 41          8        expiresAt             Immutable    Unix expiry in milliseconds (uint64_be)
 49          1        hopsLeft              Mutable      Remaining hops (uint8, 0..8)
 50          8        recipientTag          Immutable    Daily rotating tag for recipient (see §5)
 58         32        ephemeralPublicKey    Immutable    Sender ephemeral X25519 public key
 90         24        nonce                 Immutable    Random 192-bit XChaCha20-Poly1305 nonce
114          2        ciphertextLen         Immutable    Length of ciphertext + tag (uint16_be)
116       N (var)     ciphertext            Immutable    XChaCha20-Poly1305 ciphertext || 16B Poly1305 tag
──────  ────────────
Total = 116 + ciphertextLen bytes  (must be <= 16,384 bytes; ciphertextLen >= 16)
```

### 3.1 `msgId` Calculation (Hash Over Immutable Fields)

`msgId` uniquely identifies an envelope across the mesh and **excludes
`hopsLeft`** so the ID stays identical as the envelope hops from phone to phone:

```text
msgId = BLAKE2b-256(
    "meshtalk-v1-msgid"     // 17-byte ASCII domain separator
    || version              //  1 byte
    || createdAt            //  8 bytes (uint64_be)
    || expiresAt            //  8 bytes (uint64_be)
    || recipientTag         //  8 bytes
    || ephemeralPublicKey   // 32 bytes
    || nonce                // 24 bytes
    || ciphertextLen        //  2 bytes (uint16_be)
    || ciphertext           //  ciphertextLen bytes
)
```

Every relay MUST recompute `msgId` on receipt and drop the envelope if the
computed hash does not match bytes `[1..33)`.

---

## 4. Cryptographic Construction (libsodium)

All primitives come strictly from `libsodium`:

- **Key Agreement:** X25519 (`crypto_scalarmult`)
- **Hash / KDF:** BLAKE2b-256 (`crypto_generichash`)
- **Authenticated Encryption:** XChaCha20-Poly1305-IETF (`crypto_aead_xchacha20poly1305_ietf`)
- **Digital Signatures:** Ed25519 (`crypto_sign_detached` / `crypto_sign_verify_detached`)
- **Passphrase KDF (local DB lock):** Argon2id (`crypto_pwhash`)

### 4.1 Why Ephemeral X25519 DH + BLAKE2b KDF + XChaCha20-Poly1305 (vs. `crypto_box_seal`)

`libsodium`'s `crypto_box_seal` uses XSalsa20-Poly1305 and **does not accept
Additional Authenticated Data (AAD)**. In MeshTalk, an envelope carries
unencrypted routing metadata (`version`, `createdAt`, `expiresAt`,
`recipientTag`) that relays must inspect. Without AAD binding, a malicious relay
could tamper with `expiresAt` or `createdAt` without breaking decryption.

Therefore, MeshTalk implements the equivalent sealed-box pattern using
`libsodium` primitives with **XChaCha20-Poly1305 + AAD**:

1. **Identity Keys:** Each user generates two long-term keypairs on onboarding:
   - Ed25519 signing keypair `(ik_sign_pub, ik_sign_sec)` (32B / 64B)
   - X25519 encryption keypair `(ik_enc_pub, ik_enc_sec)` (32B / 32B)
   *(Separating Ed25519 and X25519 keys avoids cross-protocol key-reuse risks
   and keeps QR identity payloads explicit.)*
2. **Sender Ephemeral Key:** For every envelope, the sender generates a fresh
   ephemeral X25519 keypair `(epk, esk)` from CSPRNG and generates a random
   24-byte `nonce`.
3. **Key Derivation (BLAKE2b-256):**
   ```text
   sharedSecret = X25519(esk, recipient_ik_enc_pub)
   // Reject all-zero sharedSecret (low-order curve point check)

   aeadKey = BLAKE2b-256(
       key  = sharedSecret,
       data = "meshtalk-v1-aead" || epk || recipient_ik_enc_pub
   )
   ```
   *(Binding both `epk` and `recipient_ik_enc_pub` into the KDF prevents
   contributory/key-substitution issues, matching the standard sealed-box KDF
   pattern.)*
4. **Associated Data (AAD — 25 bytes):**
   ```text
   AAD = version (1B) || createdAt (8B) || expiresAt (8B) || recipientTag (8B)
   ```
5. **Encrypt:**
   ```text
   ciphertext = XChaCha20-Poly1305-IETF-Encrypt(
       key       = aeadKey,
       nonce     = nonce,
       aad       = AAD,
       plaintext = innerPlaintextBytes
   )
   ```
6. **Zeroization:** Immediately wipe `esk`, `sharedSecret`, and `aeadKey` from
   memory after encryption/decryption.

### 4.2 Inner Plaintext Layout (`<= 2,048` bytes)

Decryption yields `innerPlaintextBytes` in compact binary format:

```text
Offset  Size (bytes)  Field                    Description
──────  ────────────  ───────────────────────  ────────────────────────────────────────────
  0          1        innerVersion             Must be 0x01
  1          1        messageType              0x01 = TEXT_MESSAGE, 0x02 = DELIVERY_RECEIPT
  2         32        senderEd25519PublicKey   Sender's long-term Ed25519 public key
 34         64        senderSignature          Ed25519 detached signature (see §4.3)
 98          1        flags                    Bit 0 (0x01): hasReplyTo; bits 1..7 must be 0
 99     0 or 32       replyToMsgId             Present iff (flags & 0x01) != 0
...          2        bodyLen                  UTF-8 body byte length (uint16_be)
...       bodyLen     body                     UTF-8 text (or 32-byte acked msgId for receipts)
...          2        padLen                   Zero-padding length (uint16_be, for coarse size bucketing)
...       padLen      padding                  Zero bytes (must be 0x00)
```

Total `innerPlaintextBytes.length` MUST be `<= 2,048` bytes.

### 4.3 Inner Ed25519 Signature Coverage

The sender signs a domain-separated transcript binding the message body,
metadata, and **intended recipient's X25519 public key**:

```text
sigInput = "meshtalk-v1-sig"
        || version (1B)
        || createdAt (8B)
        || expiresAt (8B)
        || recipient_ik_enc_pub (32B)
        || innerVersion (1B)
        || messageType (1B)
        || flags (1B)
        || [replyToMsgId (32B) if hasReplyTo]
        || bodyLen (2B)
        || body (bodyLen bytes)

senderSignature = Ed25519-Sign(sender_ik_sign_sec, sigInput)
```

Why bind `recipient_ik_enc_pub`, `createdAt`, and `expiresAt` into the
signature?
- Prevents **surreptitious forwarding**: Recipient B cannot decrypt Alice's
  message, re-encrypt the inner plaintext to Carol, and trick Carol into
  thinking Alice sent it to her.
- Prevents timestamp replay across envelopes.

Upon decryption, the receiver MUST:
1. Look up `senderEd25519PublicKey` in the local contacts table (messages from
   unknown keys are rejected or quarantined based on settings — default: reject
   unknown senders).
2. Verify `senderSignature` over `sigInput` using `senderEd25519PublicKey` and
   the receiver's own `ik_enc_pub`.
3. Verify `body` is valid UTF-8 (for `TEXT_MESSAGE`) and padding bytes are zero.

---

## 5. Daily Rotating `recipientTag`

Relays and recipients need a fast way to check whether an incoming envelope
might be for them without running an X25519 scalar multiplication on every
relayed packet.

### Derivation

```text
dayNumber    = floor(unixTimestampSeconds / 86400)   // UTC day number (uint64_be)
recipientTag = BLAKE2b-256(
    "meshtalk-v1-rtag" || recipient_ik_enc_pub (32B) || uint64_be(dayNumber)
)[0..8]  // first 8 bytes (64 bits)
```

- **Sender** computes `dayNumber` from `createdAt` (`floor((createdAt / 1000) / 86400)`).
- **Receiver** precomputes three 8-byte tags for its own `ik_enc_pub`:
  `tag(today - 1)`, `tag(today)`, and `tag(today + 1)`.
  - Checking `{day - 1, day, day + 1}` handles UTC midnight rollovers and up to
    ±24 hours of transit/clock difference cleanly.
  - Only if `envelope.recipientTag` matches one of those three tags does the
    receiver attempt X25519 DH + XChaCha20-Poly1305 decryption.

### False-Positive Rate Math

Because `recipientTag` is a 64-bit truncated BLAKE2b-256 output (modeled as a
uniform random 64-bit string for unrelated envelopes):

- Probability a random non-matching envelope collides with **one** tag:
  $$P_{\text{single}} = \frac{1}{2^{64}} \approx 5.42 \times 10^{-20}$$
- Probability a random envelope collides with **any** of the 3 checked tags
  (`day - 1`, `day`, `day + 1`):
  $$P_{\text{window}} \le \frac{3}{2^{64}} \approx 1.63 \times 10^{-19}$$
- Even if a phone relays $10^9$ envelopes in its lifetime, the probability of a
  single false tag match is $< 1.63 \times 10^{-10}$.
- Even in the astronomically unlikely event of a tag collision, decryption fails
  immediately at the XChaCha20-Poly1305 Poly1305 tag check (`128`-bit
  authenticity) and the envelope continues to be treated as a relay packet.

### Honest Metadata Leak Analysis

- **Same-day linkability:** Every envelope sent to Recipient B on the same UTC
  day carries the exact same 8-byte `recipientTag`. A relay or observer seeing 12
  packets with tag `0x9f3a...` on Tuesday knows all 12 are headed to the same
  (anonymous) person.
- **Public-key linkage:** Anyone who *already possesses* Recipient B's public
  key can compute B's `recipientTag` for any past, present, or future UTC day
  and track packets destined for B across the mesh.
- **Why we accept this trade-off in v1:** Eliminating all recipient tags would
  force every phone to run an X25519 + AEAD trial decryption on *every* relayed
  envelope, burning CPU and battery on low-end Android phones. Rotating tags
  daily is a pragmatic middle ground; its limitations are disclosed openly in
  [`THREAT_MODEL.md`](THREAT_MODEL.md).

---

## 6. Strict Rejection Rules

Any peer (relay or recipient) receiving an envelope MUST drop it immediately and
increment the sending peer's misbehavior score if **any** of the following fail:

1. `bytes.length < 132` (`116` header + `16` minimum AEAD tag) or
   `bytes.length > 16,384`.
2. `version != 0x01`.
3. `116 + ciphertextLen != bytes.length` (trailing or truncated bytes).
4. `ciphertextLen < 16` or `ciphertextLen > 2,048 + 16`.
5. `hopsLeft > DEFAULT_MAX_HOPS` (`8`).
6. `expiresAt <= createdAt`.
7. `(expiresAt - createdAt) > MAX_TTL_MS` (72 hours).
8. `createdAt > nowUtcMs + MAX_CLOCK_SKEW_FUTURE_MS` (+15 minutes).
9. `expiresAt <= nowUtcMs` (already expired).
10. Recomputed `BLAKE2b-256` does not equal header `msgId` (constant-time
    comparison).
11. `msgId` is already present in local `EnvelopeStore` or recent tombstone set
    (silent deduplication — **do not** penalize peer for normal duplicate
    delivery unless rate-limit is exceeded).

When forwarding to another peer, a relay decrements `hopsLeft` by `1` in the
wire copy; if `hopsLeft == 0` on receipt and the envelope is not for the local
user, the node does **not** forward it further (it may discard it immediately).

---

## 7. Peer Sync Handshake Protocol

When two phones connect over `MeshTransport` (e.g., Nearby Connections), they
run a bidirectional anti-entropy sync session framed with a 1-byte frame type
prefix (`0x10`–`0x16`):

```text
Frame Type  Code  Payload
──────────  ────  ─────────────────────────────────────────────────────────────
HELLO       0x10  protocolVersion (1B) || peerEphemeralSessionId (16B) ||
                  inventoryCount (2B) || capabilitiesBitmask (2B)
INVENTORY   0x11  mode (1B: 0x01=EXACT_LIST, 0x02=BLOOM_FILTER) || payload
WANT        0x12  count (2B) || msgId_1 (32B) || ... || msgId_k (32B)
ENVELOPE    0x13  raw Envelope v1 bytes (<= 16,384 bytes)
ACK         0x14  msgId (32B) || status (1B: 0x00=STORED, 0x01=DUP, 0x02=REJECTED)
DONE        0x15  no payload (peer finished sending requested envelopes)
ERROR       0x16  errorCode (1B)
```

### State Machine

```mermaid
stateDiagram-v2
    [*] --> Connected
    Connected --> HelloSent : send HELLO
    HelloSent --> InventoryExchanged : recv HELLO & send INVENTORY
    InventoryExchanged --> Negotiating : recv INVENTORY & compute missing -> send WANT
    Negotiating --> Transferring : recv WANT & stream ENVELOPE frames
    Transferring --> Transferring : recv ENVELOPE -> verify & persist -> send ACK
    Transferring --> Completed : both sides sent DONE
    Completed --> [*] : close or idle keep-alive
    HelloSent --> Aborted : timeout / version mismatch / disconnect
    InventoryExchanged --> Aborted : timeout / disconnect
    Negotiating --> Aborted : timeout / disconnect
    Transferring --> Aborted : mid-transfer disconnect (already-ACKed envelopes kept)
    Aborted --> [*]
```

### Sequence Flow

```mermaid
sequenceDiagram
    participant A as Phone A
    participant B as Phone B

    A->>B: HELLO (v1, count=42)
    B->>A: HELLO (v1, count=310)
    A->>B: INVENTORY (EXACT_LIST, 42 msgIds)
    B->>A: INVENTORY (BLOOM_FILTER, 310 items)
    A->>B: WANT (missing msgIds from B)
    B->>A: WANT (missing msgIds from A)
    loop For each requested msgId
        A->>B: ENVELOPE (raw v1 envelope)
        B->>B: Validate bounds, TTL, msgId, persist atomically
        B->>A: ACK (msgId, STORED)
    end
    A->>B: DONE
    B->>A: DONE
```

### Bloom Filter Switchover Threshold

- When a peer holds **`<= 128` active envelopes**, `INVENTORY` sends an
  **`EXACT_LIST`** (`128 × 32 B = 4,096 B`), giving zero false positives and
  exact set reconciliation in one round trip.
- When a peer holds **`> 128` active envelopes**, `INVENTORY` switches to a
  **`BLOOM_FILTER`** sized for a target false-positive rate of `<= 1%`
  ($m \approx 9.6 \cdot n$ bits, $k = 7$ hash functions derived from `BLAKE2b`
  with a session salt from `HELLO`, capped at `8 KiB`).
  - Trade-off: up to ~1% of missing envelopes might be skipped on a single pass,
    but session-salted hash functions ensure a subsequent reconnect uses
    independent hash positions and reconciles stragglers.
  - Because `EXACT_LIST` only sends `msgId`s that the peer holds and
    `BLOOM_FILTER` only tests membership of the *other* peer's inventory, the
    sender of `WANT` knows which of its own envelopes the peer does *not* have
    and pushes them (or advertises missing ones via `INVENTORY` pull). In v1,
    `EXACT_LIST` works cleanly with `WANT`; when receiving a `BLOOM_FILTER`, the
    peer immediately pushes its local envelopes not present in the remote
    filter (capped per sync batch, default `64` envelopes per session burst).

### Mid-Transfer Disconnect Resumability

- Nearby Connections links drop frequently when people walk past each other.
- Each `ENVELOPE` is self-contained (`<= 16 KiB`), validated, and written to
  SQLite (`EnvelopeStore`) in a single atomic transaction **before** emitting
  `ACK`.
- If the link drops after 7 of 20 envelopes, those 7 are already safely stored.
  On the next encounter, `HELLO -> INVENTORY` automatically omits those 7
  `msgId`s and transfers only the remaining 13. No fragile multi-packet session
  cursor is required.

---

## 8. Signed Delivery Receipts

MeshTalk tracks message delivery state across three stages:

1. **`queued`**: Saved locally on the sender's phone, waiting for a nearby peer.
2. **`relayed`**: Transferred and `ACK`-ed by at least one nearby peer (meaning
   the message has left the sender's device, **not** that the recipient has
   received it).
3. **`delivered`**: The sender received and verified a **signed delivery
   receipt** from the recipient.

### Receipt Format

A delivery receipt is a regular encrypted v1 `Envelope` sent back to the
original sender with:
- `messageType = 0x02` (`DELIVERY_RECEIPT`)
- `body` = the 32-byte `msgId` of the original message being acknowledged
- Signed with the recipient's Ed25519 identity key (binding the original
  sender's X25519 public key, so third parties cannot forge receipts).
- Assigned a shorter default TTL (12 hours) and medium routing priority
  (`own undelivered > receipts > relay`).

### Privacy Toggle

Because sending a receipt injects a return envelope tagged for the original
sender (which a traffic-analysis observer could correlate with the original
message), MeshTalk provides a **per-contact "Send delivery receipts" toggle**
(plus a global default in Settings). Disabling receipts stops the device from
generating `DELIVERY_RECEIPT` envelopes for that contact while still allowing
normal messaging.
