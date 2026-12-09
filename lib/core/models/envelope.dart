import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';
import 'package:meta/meta.dart';

const ListEquality<int> _envelopeByteEquality = ListEquality<int>();

/// Immutable MeshTalk v1 wire envelope (`docs/PROTOCOL.md` §3).
///
/// All byte buffers are defensively copied on construction and exposed as
/// unmodifiable views so callers cannot mutate envelope contents after creation.
/// [toString] is strictly redacted and never exposes raw ciphertext, keys,
/// nonces, or full message identifiers.
@immutable
final class Envelope {
  Envelope({
    required Uint8List msgId,
    required this.createdAtMs,
    required this.expiresAtMs,
    required this.hopsLeft,
    required Uint8List recipientTag,
    required Uint8List ephemeralPublicKey,
    required Uint8List nonce,
    required Uint8List ciphertext,
    this.version = ProtocolConstants.protocolVersion,
  }) : msgId = Uint8List.fromList(msgId).asUnmodifiableView(),
       recipientTag = Uint8List.fromList(recipientTag).asUnmodifiableView(),
       ephemeralPublicKey = Uint8List.fromList(
         ephemeralPublicKey,
       ).asUnmodifiableView(),
       nonce = Uint8List.fromList(nonce).asUnmodifiableView(),
       ciphertext = Uint8List.fromList(ciphertext).asUnmodifiableView();

  /// Protocol version (must be `0x01` in v1).
  final int version;

  /// 32-byte BLAKE2b-256 digest over immutable envelope fields.
  final Uint8List msgId;

  /// Unix creation timestamp in milliseconds (UTC).
  final int createdAtMs;

  /// Unix expiry timestamp in milliseconds (UTC).
  final int expiresAtMs;

  /// Remaining hop count (`0..8`); decremented by relays on forwarding.
  final int hopsLeft;

  /// 8-byte daily rotating recipient routing tag.
  final Uint8List recipientTag;

  /// 32-byte sender ephemeral X25519 public key.
  final Uint8List ephemeralPublicKey;

  /// 24-byte random XChaCha20-Poly1305 nonce.
  final Uint8List nonce;

  /// XChaCha20-Poly1305 ciphertext concatenated with the 16-byte Poly1305 tag.
  final Uint8List ciphertext;

  /// Lowercase 64-character hexadecimal representation of [msgId].
  String get msgIdHex {
    final buffer = StringBuffer();
    for (final byte in msgId) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// Total serialized wire size in bytes (`116 + ciphertext.length`).
  int get totalByteLength =>
      ProtocolConstants.envelopeHeaderBytes + ciphertext.length;

  /// Returns a copy of this envelope with [hopsLeft] decremented by 1
  /// (clamped at 0), preserving [msgId] and all immutable fields.
  Envelope decrementHops() => withHopsLeft(hopsLeft > 0 ? hopsLeft - 1 : 0);

  /// Returns a copy of this envelope with [hopsLeft] capped to [nextHopsLeft]
  /// (strictly non-increasing: clamped to `0..hopsLeft`), preserving [msgId]
  /// and all immutable fields.
  Envelope withHopsLeft(int nextHopsLeft) {
    final clamped = nextHopsLeft.clamp(0, hopsLeft);
    return Envelope(
      version: version,
      msgId: msgId,
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      hopsLeft: clamped,
      recipientTag: recipientTag,
      ephemeralPublicKey: ephemeralPublicKey,
      nonce: nonce,
      ciphertext: ciphertext,
    );
  }

  /// Returns `true` when this envelope has expired at [nowEpochMs]
  /// (`expiresAtMs <= nowEpochMs`).
  bool isExpired(int nowEpochMs) => expiresAtMs <= nowEpochMs;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Envelope &&
        other.version == version &&
        _envelopeByteEquality.equals(other.msgId, msgId) &&
        other.createdAtMs == createdAtMs &&
        other.expiresAtMs == expiresAtMs &&
        other.hopsLeft == hopsLeft &&
        _envelopeByteEquality.equals(other.recipientTag, recipientTag) &&
        _envelopeByteEquality.equals(
          other.ephemeralPublicKey,
          ephemeralPublicKey,
        ) &&
        _envelopeByteEquality.equals(other.nonce, nonce) &&
        _envelopeByteEquality.equals(other.ciphertext, ciphertext);
  }

  @override
  int get hashCode => Object.hash(
    version,
    _envelopeByteEquality.hash(msgId),
    createdAtMs,
    expiresAtMs,
    hopsLeft,
    _envelopeByteEquality.hash(recipientTag),
    _envelopeByteEquality.hash(ephemeralPublicKey),
    _envelopeByteEquality.hash(nonce),
    _envelopeByteEquality.hash(ciphertext),
  );

  @override
  String toString() =>
      'Envelope('
      'version: $version, '
      'msgId: ${redactTag(msgId)}, '
      'hopsLeft: $hopsLeft, '
      'sizeBytes: $totalByteLength)';
}
