# MeshTalk Routing & Store-and-Forward Specification

MeshTalk is a **Delay-Tolerant Network (DTN)** messenger. Unlike the internet,
there is no routing table to a fixed IP address and no guarantee that an
end-to-end path exists at the moment a message is sent. Messages move by
**store-carry-forward**: your phone holds encrypted envelopes, exchanges them
with nearby peers when in Bluetooth / Wi-Fi Direct range, and those peers carry
them physically until they meet other peers or the recipient.

Delivery can take **seconds** (same room), **minutes to hours** (campus or
neighborhood), or **never arrive** (if no carrier path reaches the recipient
before `expiresAt`).

---

## 1. Default Routing Parameters

| Parameter | Default Value | Hard Bound | Configurable? |
| --- | --- | --- | --- |
| Envelope TTL (`expiresAt - createdAt`) | `24 hours` | `<= 72 hours` | Yes (per settings, within hard bound) |
| Delivery Receipt TTL | `12 hours` | `<= 24 hours` | No |
| Maximum Hops (`DEFAULT_MAX_HOPS`) | `8` | `0..8` | No (protocol ceiling) |
| Relay Store Max Disk Size | `50 MB` | `10 MB – 200 MB` | Yes (Settings) |
| Relay Store Max Envelope Count | `5,000` envelopes | `500 – 20,000` | Yes (Settings) |
| Max Envelopes Pushed per Sync Burst | `64` envelopes | `1..128` | Internal tuning |
| Bloom Filter Switchover | `> 128` envelopes | Fixed in v1 | No |
| Replay Tombstone Retention | `72 hours` (matches `MAX_TTL_MS`) | Fixed | No |

---

## 2. Routing Strategies

### 2.1 v1: Bounded Epidemic Routing (Phase 1–4)

In v1, MeshTalk uses **bounded epidemic routing** (anti-entropy sync):

- Whenever Phone A meets Phone B, they exchange inventories (`HELLO ->
  INVENTORY -> WANT`) and copy missing unexpired envelopes with `hopsLeft > 0`.
- Each forwarded copy has `hopsLeft` decremented by `1`.
- Envelopes stop propagating when `hopsLeft == 0` or `now >= expiresAt`.

**Why start with epidemic routing?**
- Maximizes delivery probability in sparse networks (2–20 phones during an
  outage or campus demo).
- Simple, deterministic, and easy to verify in `FakeMeshNetwork` simulations
  and 3-phone field tests.
- Bounded by `hopsLeft <= 8`, `TTL <= 24h`, and `msgId` deduplication so
  packets do not circulate forever.

**Known weakness:** In dense crowds (hundreds of phones in a stadium or protest),
pure epidemic routing creates high duplicate traffic and drains batteries. That
is why v2 introduces Binary Spray-and-Wait.

### 2.2 v2: Binary Spray-and-Wait (Phase 5)

In Phase 5 (issue `#6`), MeshTalk adds **Binary Spray-and-Wait** as the default
mode when peer density rises (while keeping epidemic selectable for tiny
meshes):

- Each newly originated envelope starts with a local **copy budget** $L$ (e.g.,
  $L = 8$, stored locally per envelope, never needing a trusted wire field).
- **Spray phase ($L > 1$):** When encountering a peer that does not already
  hold `msgId`, the node hands over a copy and splits the budget:
  - Receiver gets $\lfloor L / 2 \rfloor$ copies (if participating in
    Spray-and-Wait; otherwise falls back cleanly).
  - Sender retains $\lceil L / 2 \rceil$ copies.
- **Wait phase ($L = 1$):** The node stops creating new multi-hop relays. When
  meeting a peer that has not seen `msgId`, it transmits a **non-relayable
  final-hop copy** (`hopsLeft = 1`, which preserves `msgId` and AAD since
  `hopsLeft` is the only mutable header byte). If the peer IS the intended
  recipient, it decrypts and delivers the message; if NOT, it decrements
  `hopsLeft` to `0` and drops it without storing in `relay_envelopes`. This
  preserves 100% anonymous `HELLO` handshakes (zero recipient-tag leakage) while
  strictly capping third-party relay copies to $O(L)$.

**Benefits over pure epidemic:**
- Strictly bounds stored third-party relay copies per message to $O(L)$ instead
  of $O(N)$ while maintaining $\ge 90\%$ delivery in 50-node campus mobility
  simulations (`test/core/sim/spray_and_wait_sim_test.dart`).
- Cuts radio storage churn and battery drain dramatically in dense crowds while
  preserving strong delivery latency.

### 2.3 Contact-History Heuristic (Feature-Flagged, Phase 5+)

Behind an off-by-default feature flag (`enableContactHistoryHeuristic = false`),
an optional **PRoPHET-inspired encounter-predictability score** may bias which
relayed envelopes are transmitted first when sync bandwidth is tight:

- **Privacy constraint:** To avoid leaking a node's social graph to strangers,
  MeshTalk **never broadcasts its contact list or plaintext encounter history**
  in `HELLO`. Any heuristic runs strictly on local, anonymous session
  heuristics (e.g., prioritizing peers with higher recent successful sync
  diversity) and remains disabled until evaluated for metadata side-channels.

---

## 3. Priority Queue & Transmission Order

When two peers sync, envelopes are not transferred in arbitrary FIFO order.
Outbound transmission follows a strict **three-tier priority queue**:

1. **Tier 1 — Own Undelivered Messages (`PRIORITY_OWN = 3`):**
   Messages authored by this phone that have not yet received a delivery receipt
   (sub-ordered: `queued` before `relayed`, then oldest `createdAt` first).
2. **Tier 2 — Delivery Receipts (`PRIORITY_RECEIPT = 2`):**
   Signed `DELIVERY_RECEIPT` envelopes generated by this phone (or local
   high-priority acks) so senders learn quickly that their message arrived.
3. **Tier 3 — Relayed Envelopes (`PRIORITY_RELAY = 1`):**
   Third-party encrypted envelopes carried on behalf of the mesh (sub-ordered:
   higher `hopsLeft` / fresher `createdAt` first, or shortest remaining TTL
   above safety threshold depending on routing mode).

```mermaid
flowchart LR
    Q1["Tier 1: Own Undelivered (queued -> relayed)"] --> TX["Sync Burst Scheduler (max 64 / session)"]
    Q2["Tier 2: Delivery Receipts"] --> TX
    Q3["Tier 3: Relayed Envelopes"] --> TX
    TX --> RL["Per-Peer Token Bucket"]
    RL --> WIRE["MeshTransport.sendFrame()"]
```

---

## 4. Storage Caps & Eviction Policy

The local `EnvelopeStore` enforces both a **byte cap (`50 MB`)** and a **count
cap (`5,000` envelopes)**. Whenever inserting a new envelope would exceed either
limit, eviction runs in the following strict order:

1. **Purge all expired envelopes** (`expiresAt <= nowUtcMs`).
2. **Purge relay envelopes with `hopsLeft == 0`** (already exhausted and not
   addressed to the local user).
3. **Evict oldest low-priority relayed envelopes** (`PRIORITY_RELAY`, lowest
   `createdAt` / soonest `expiresAt` first).
4. **Evict oldest relayed/outbound delivery receipts** (`PRIORITY_RECEIPT`) if
   still over budget.
5. **NEVER silently drop own undelivered messages (`PRIORITY_OWN`).**
   - If the store is somehow full exclusively with the user's own undelivered
     messages, the router rejects *incoming relay envelopes* rather than
     evicting the user's own messages, and surfaces a visible UI warning if the
     user tries to compose beyond storage quota.

---

## 5. Loop & Replay Prevention

1. **Primary Deduplication (`EnvelopeStore`):** Every stored envelope is indexed
   by its 32-byte `msgId` (`BLAKE2b-256` of immutable fields). Receiving an
   already-stored `msgId` is a fast no-op (`ACK(DUP)`).
2. **Tombstone Replay Cache:** When an envelope is delivered to the local user,
   evicted early, or deleted by the user before its `expiresAt`, its `msgId`
   (32 bytes) and `expiresAt` (8 bytes) are kept in a compact **tombstone table**
   until `expiresAt` passes (at most `72 hours`).
   - Prevents a neighbor from endlessly re-injecting an already-delivered or
     evicted envelope back into the phone.
3. **Hop Counter (`hopsLeft`):** Decremented on every forward; envelopes with
   `hopsLeft == 0` are never forwarded.
4. **Expiry Cutoff:** Envelopes with `expiresAt <= nowUtcMs` are rejected on
   arrival and pruned periodically by a background maintenance sweep.

---

## 6. Anti-Spam: Rate Limiting & Misbehavior Scoring

Because relays cannot decrypt third-party envelopes to judge whether a message
is "real", abuse resistance relies on **per-peer resource bounding**:

### 6.1 Per-Peer Token-Bucket Rate Limiter

Each connected peer session (and short-term peer fingerprint) gets an
independent token bucket:

- **Envelope rate:** `30` envelopes/minute sustained, burst `64` envelopes.
- **Byte rate:** `256 KiB`/minute sustained, burst `512 KiB`.
- Exceeding the bucket pauses reading/accepting envelopes from that peer (back-
  pressure / `ERROR(RATE_LIMITED)`) without disconnecting well-behaved bursts
  under normal sync.

### 6.2 Per-Peer Misbehavior Scoring

Each peer maintains a decaying integer penalty score (`score >= 0`, decays by
`-1` every 60 seconds of clean behavior):

| Offense | Penalty |
| --- | --- |
| Oversized frame (`> 16 KiB`) or invalid wire length | `+25` |
| Unsupported protocol version or malformed header | `+20` |
| Invalid `msgId` hash mismatch (tampered envelope) | `+50` |
| Future timestamp (`> +15 min`) or TTL `> 72h` | `+15` |
| Repeated rate-limit violations after warning | `+20` |
| Normal duplicate `msgId` or recently expired packet | `0` (normal in DTNs!) |

**Enforcement thresholds:**
- `score >= 50`: Drop connection and apply temporary **cooldown** (`5 minutes`).
- `score >= 100`: Extended cooldown (`30 minutes`, doubling up to `24 hours` for
  repeat offenders within the session).

> **Honest limitation:** Because Nearby Connections endpoint IDs are ephemeral
> and a determined attacker can reset their device identity (Sybil attack),
> per-peer rate limiting stops accidental bugs and casual flooding, not a
> well-resourced local radio jammer or multi-device Sybil farm. See
> [`THREAT_MODEL.md`](THREAT_MODEL.md#4-spammer--flooder-storage-bandwidth--battery-dos).
