import 'dart:convert';
import 'dart:typed_data';

/// Canonical wire-protocol constants for MeshTalk v1 (`docs/PROTOCOL.md`).
///
/// Every value here MUST match `docs/PROTOCOL.md` byte-for-byte.
abstract final class ProtocolConstants {
  // Protocol & payload versions
  static const int protocolVersion = 0x01;
  static const int innerVersion = 0x01;

  // Envelope binary layout & size limits
  static const int envelopeHeaderBytes = 116;
  static const int maxEnvelopeBytes = 16384;
  static const int maxPlaintextBytes = 2048;
  static const int aeadTagBytes = 16;
  static const int minEnvelopeBytes = 132;
  static const int maxCiphertextBytes = maxPlaintextBytes + aeadTagBytes;

  // Fixed field widths (bytes)
  static const int msgIdBytes = 32;
  static const int recipientTagBytes = 8;
  static const int ephemeralPublicKeyBytes = 32;
  static const int nonceBytes = 24;
  static const int ed25519PublicKeyBytes = 32;
  static const int ed25519SignatureBytes = 64;
  static const int sessionIdBytes = 16;
  static const int bloomSaltBytes = 16;
  static const int envelopeAadBytes = 25;

  // Inner plaintext layout constants
  static const int innerFlagHasReplyTo = 0x01;
  static const int innerFlagsAllowedMask = innerFlagHasReplyTo;
  static const int innerMinPlaintextBytes = 103;

  // Routing & time bounds
  static const int defaultMaxHops = 8;
  static const int defaultTtlMs = 86400000; // 24 hours
  static const int receiptDefaultTtlMs = 43200000; // 12 hours
  static const int maxTtlMs = 259200000; // 72 hours
  static const int maxClockSkewFutureMs = 900000; // 15 minutes

  // Peer sync handshake & reconciliation limits
  static const int exactInventoryThreshold = 128;
  static const int maxBloomFilterBytes = 8192;
  static const int minBloomHashCount = 1;
  static const int maxBloomHashCount = 16;
  static const int defaultBloomHashCount = 7;
  static const int maxSyncBatchSize = 64;
  static const int maxWantCount = 256;

  // Sync frame type codes (0x10..0x16)
  static const int frameHello = 0x10;
  static const int frameInventory = 0x11;
  static const int frameWant = 0x12;
  static const int frameEnvelope = 0x13;
  static const int frameAck = 0x14;
  static const int frameDone = 0x15;
  static const int frameError = 0x16;

  // Domain separators (UTF-8 / ASCII bytes, immutable views)
  static final Uint8List domainMsgId = Uint8List.fromList(
    utf8.encode('meshtalk-v1-msgid'),
  ).asUnmodifiableView();

  static final Uint8List domainAead = Uint8List.fromList(
    utf8.encode('meshtalk-v1-aead'),
  ).asUnmodifiableView();

  static final Uint8List domainSig = Uint8List.fromList(
    utf8.encode('meshtalk-v1-sig'),
  ).asUnmodifiableView();

  static final Uint8List domainRecipientTag = Uint8List.fromList(
    utf8.encode('meshtalk-v1-rtag'),
  ).asUnmodifiableView();

  static final Uint8List domainSafetyNumber = Uint8List.fromList(
    utf8.encode('meshtalk-v1-safety'),
  ).asUnmodifiableView();
}
