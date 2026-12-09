import 'dart:typed_data';

import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';

/// Constant-time byte slice comparison.
///
/// Returns `false` immediately only when lengths differ; for equal-length
/// slices, inspects every byte without short-circuiting.
bool constantTimeEquals(Uint8List a, Uint8List b) {
  if (a.length != b.length) {
    return false;
  }
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Serializes [envelope] into its canonical MeshTalk v1 big-endian binary
/// wire representation (`docs/PROTOCOL.md` §3).
///
/// Throws [ArgumentError] if any fixed-width field has an invalid byte length
/// or an integer field cannot be represented in its wire width.
Uint8List encodeEnvelope(Envelope envelope) {
  if (envelope.version < 0 || envelope.version > 0xFF) {
    throw ArgumentError.value(
      envelope.version,
      'envelope.version',
      'version must fit in uint8 (0..255).',
    );
  }
  if (envelope.msgId.length != ProtocolConstants.msgIdBytes) {
    throw ArgumentError.value(
      envelope.msgId.length,
      'envelope.msgId.length',
      'msgId must be ${ProtocolConstants.msgIdBytes} bytes.',
    );
  }
  if (envelope.createdAtMs < 0) {
    throw ArgumentError.value(
      envelope.createdAtMs,
      'envelope.createdAtMs',
      'createdAtMs must be non-negative.',
    );
  }
  if (envelope.expiresAtMs < 0) {
    throw ArgumentError.value(
      envelope.expiresAtMs,
      'envelope.expiresAtMs',
      'expiresAtMs must be non-negative.',
    );
  }
  if (envelope.hopsLeft < 0 || envelope.hopsLeft > 0xFF) {
    throw ArgumentError.value(
      envelope.hopsLeft,
      'envelope.hopsLeft',
      'hopsLeft must fit in uint8 (0..255).',
    );
  }
  if (envelope.recipientTag.length != ProtocolConstants.recipientTagBytes) {
    throw ArgumentError.value(
      envelope.recipientTag.length,
      'envelope.recipientTag.length',
      'recipientTag must be ${ProtocolConstants.recipientTagBytes} bytes.',
    );
  }
  if (envelope.ephemeralPublicKey.length !=
      ProtocolConstants.ephemeralPublicKeyBytes) {
    throw ArgumentError.value(
      envelope.ephemeralPublicKey.length,
      'envelope.ephemeralPublicKey.length',
      'ephemeralPublicKey must be '
          '${ProtocolConstants.ephemeralPublicKeyBytes} bytes.',
    );
  }
  if (envelope.nonce.length != ProtocolConstants.nonceBytes) {
    throw ArgumentError.value(
      envelope.nonce.length,
      'envelope.nonce.length',
      'nonce must be ${ProtocolConstants.nonceBytes} bytes.',
    );
  }
  if (envelope.ciphertext.length > 0xFFFF) {
    throw ArgumentError.value(
      envelope.ciphertext.length,
      'envelope.ciphertext.length',
      'ciphertext length exceeds uint16_be maximum.',
    );
  }

  final totalLen =
      ProtocolConstants.envelopeHeaderBytes + envelope.ciphertext.length;
  final out = Uint8List(totalLen);
  final bd = ByteData.sublistView(out);

  out[0] = envelope.version;
  out.setRange(1, 33, envelope.msgId);
  bd
    ..setUint64(33, envelope.createdAtMs)
    ..setUint64(41, envelope.expiresAtMs);
  out[49] = envelope.hopsLeft;
  out
    ..setRange(50, 58, envelope.recipientTag)
    ..setRange(58, 90, envelope.ephemeralPublicKey)
    ..setRange(90, 114, envelope.nonce);
  bd.setUint16(114, envelope.ciphertext.length);
  out.setRange(116, totalLen, envelope.ciphertext);

  return out;
}

/// Strictly parses untrusted wire [bytes] into an [Envelope].
///
/// Enforces all structural bounds from `docs/PROTOCOL.md` §3 and §6 without
/// ever throwing an unhandled exception on malformed, truncated, or oversized
/// input.
Result<Envelope, ProtocolFailure> decodeEnvelope(Uint8List bytes) {
  if (bytes.length < ProtocolConstants.minEnvelopeBytes) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'ENVELOPE_TOO_SHORT',
        message:
            'Envelope is ${bytes.length} bytes; minimum is '
            '${ProtocolConstants.minEnvelopeBytes} bytes.',
      ),
    );
  }
  if (bytes.length > ProtocolConstants.maxEnvelopeBytes) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'ENVELOPE_TOO_LARGE',
        message:
            'Envelope is ${bytes.length} bytes; maximum is '
            '${ProtocolConstants.maxEnvelopeBytes} bytes.',
      ),
    );
  }

  final version = bytes[0];
  if (version != ProtocolConstants.protocolVersion) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'UNSUPPORTED_VERSION',
        message: 'Unsupported envelope protocol version: $version.',
      ),
    );
  }

  final bd = ByteData.sublistView(bytes);
  final createdAtMs = bd.getUint64(33);
  final expiresAtMs = bd.getUint64(41);
  final hopsLeft = bytes[49];
  final ciphertextLen = bd.getUint16(114);

  if (ciphertextLen < ProtocolConstants.aeadTagBytes ||
      ciphertextLen > ProtocolConstants.maxCiphertextBytes) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_CIPHERTEXT_LENGTH',
        message:
            'Envelope ciphertextLen ($ciphertextLen) outside allowed range '
            '[${ProtocolConstants.aeadTagBytes}, '
            '${ProtocolConstants.maxCiphertextBytes}].',
      ),
    );
  }

  final expectedTotalLen =
      ProtocolConstants.envelopeHeaderBytes + ciphertextLen;
  if (expectedTotalLen != bytes.length) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'ENVELOPE_LENGTH_MISMATCH',
        message:
            'Envelope length (${bytes.length}) does not match header + '
            'ciphertextLen ($expectedTotalLen).',
      ),
    );
  }

  if (hopsLeft > ProtocolConstants.defaultMaxHops) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'HOPS_EXCEEDED',
        message:
            'Envelope hopsLeft ($hopsLeft) exceeds maximum '
            '(${ProtocolConstants.defaultMaxHops}).',
      ),
    );
  }

  if (createdAtMs < 0 || expiresAtMs < 0) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_TIMESTAMP',
        message: 'Envelope timestamp exceeds supported signed 64-bit range.',
      ),
    );
  }

  if (expiresAtMs <= createdAtMs) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_EXPIRY',
        message: 'Envelope expiresAt must be strictly greater than createdAt.',
      ),
    );
  }

  if (expiresAtMs - createdAtMs > ProtocolConstants.maxTtlMs) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'TTL_EXCEEDED',
        message: 'Envelope TTL exceeds maximum allowed 72 hours.',
      ),
    );
  }

  return Ok<Envelope, ProtocolFailure>(
    Envelope(
      version: version,
      msgId: bytes.sublist(1, 33),
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      hopsLeft: hopsLeft,
      recipientTag: bytes.sublist(50, 58),
      ephemeralPublicKey: bytes.sublist(58, 90),
      nonce: bytes.sublist(90, 114),
      ciphertext: bytes.sublist(116, expectedTotalLen),
    ),
  );
}

/// Builds the exact domain-separated byte transcript hashed with BLAKE2b-256
/// to compute `msgId` (`docs/PROTOCOL.md` §3.1).
///
/// Intentionally excludes `hopsLeft` so `msgId` remains invariant across hops.
Uint8List computeMsgIdInput({
  required int version,
  required int createdAtMs,
  required int expiresAtMs,
  required Uint8List recipientTag,
  required Uint8List ephemeralPublicKey,
  required Uint8List nonce,
  required Uint8List ciphertext,
}) {
  if (version < 0 || version > 0xFF) {
    throw ArgumentError.value(version, 'version', 'version must fit in uint8.');
  }
  if (createdAtMs < 0) {
    throw ArgumentError.value(
      createdAtMs,
      'createdAtMs',
      'createdAtMs must be non-negative.',
    );
  }
  if (expiresAtMs < 0) {
    throw ArgumentError.value(
      expiresAtMs,
      'expiresAtMs',
      'expiresAtMs must be non-negative.',
    );
  }
  if (recipientTag.length != ProtocolConstants.recipientTagBytes) {
    throw ArgumentError.value(
      recipientTag.length,
      'recipientTag.length',
      'recipientTag must be ${ProtocolConstants.recipientTagBytes} bytes.',
    );
  }
  if (ephemeralPublicKey.length != ProtocolConstants.ephemeralPublicKeyBytes) {
    throw ArgumentError.value(
      ephemeralPublicKey.length,
      'ephemeralPublicKey.length',
      'ephemeralPublicKey must be '
          '${ProtocolConstants.ephemeralPublicKeyBytes} bytes.',
    );
  }
  if (nonce.length != ProtocolConstants.nonceBytes) {
    throw ArgumentError.value(
      nonce.length,
      'nonce.length',
      'nonce must be ${ProtocolConstants.nonceBytes} bytes.',
    );
  }
  if (ciphertext.length > 0xFFFF) {
    throw ArgumentError.value(
      ciphertext.length,
      'ciphertext.length',
      'ciphertext length exceeds uint16_be maximum.',
    );
  }

  final domain = ProtocolConstants.domainMsgId; // 17 bytes
  final fixedLen = domain.length + 1 + 8 + 8 + 8 + 32 + 24 + 2; // 100 bytes
  final out = Uint8List(fixedLen + ciphertext.length);
  final bd = ByteData.sublistView(out);

  var offset = 0;
  out.setRange(offset, offset + domain.length, domain);
  offset += domain.length;

  out[offset] = version;
  offset += 1;

  bd
    ..setUint64(offset, createdAtMs)
    ..setUint64(offset + 8, expiresAtMs);
  offset += 16;

  out.setRange(offset, offset + 8, recipientTag);
  offset += 8;

  out.setRange(offset, offset + 32, ephemeralPublicKey);
  offset += 32;

  out.setRange(offset, offset + 24, nonce);
  offset += 24;

  bd.setUint16(offset, ciphertext.length);
  offset += 2;

  out.setRange(offset, offset + ciphertext.length, ciphertext);
  return out;
}

/// Builds the 25-byte Additional Authenticated Data (AAD) bound to every
/// envelope's XChaCha20-Poly1305 ciphertext (`docs/PROTOCOL.md` §4.1 step 4):
/// `version (1B) || createdAt (8B) || expiresAt (8B) || recipientTag (8B)`.
Uint8List computeEnvelopeAad({
  required int version,
  required int createdAtMs,
  required int expiresAtMs,
  required Uint8List recipientTag,
}) {
  if (version < 0 || version > 0xFF) {
    throw ArgumentError.value(version, 'version', 'version must fit in uint8.');
  }
  if (createdAtMs < 0) {
    throw ArgumentError.value(
      createdAtMs,
      'createdAtMs',
      'createdAtMs must be non-negative.',
    );
  }
  if (expiresAtMs < 0) {
    throw ArgumentError.value(
      expiresAtMs,
      'expiresAtMs',
      'expiresAtMs must be non-negative.',
    );
  }
  if (recipientTag.length != ProtocolConstants.recipientTagBytes) {
    throw ArgumentError.value(
      recipientTag.length,
      'recipientTag.length',
      'recipientTag must be ${ProtocolConstants.recipientTagBytes} bytes.',
    );
  }

  final out = Uint8List(ProtocolConstants.envelopeAadBytes);
  final bd = ByteData.sublistView(out);
  out[0] = version;
  bd
    ..setUint64(1, createdAtMs)
    ..setUint64(9, expiresAtMs);
  out.setRange(17, 25, recipientTag);
  return out;
}

/// Validates [envelope] against all MeshTalk v1 rejection rules
/// (`docs/PROTOCOL.md` §6): version, field bounds, hops limit, clock skew,
/// expiry, max TTL, and constant-time `msgId` digest match.
Result<Envelope, ProtocolFailure> validateEnvelope(
  Envelope envelope, {
  required int nowEpochMs,
  required Uint8List Function(Uint8List) blake2b256,
}) {
  if (envelope.version != ProtocolConstants.protocolVersion) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'UNSUPPORTED_VERSION',
        message: 'Unsupported envelope protocol version: ${envelope.version}.',
      ),
    );
  }
  if (envelope.msgId.length != ProtocolConstants.msgIdBytes) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_MSG_ID_LENGTH',
        message: 'Envelope msgId must be 32 bytes.',
      ),
    );
  }
  if (envelope.recipientTag.length != ProtocolConstants.recipientTagBytes) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_RECIPIENT_TAG_LENGTH',
        message: 'Envelope recipientTag must be 8 bytes.',
      ),
    );
  }
  if (envelope.ephemeralPublicKey.length !=
      ProtocolConstants.ephemeralPublicKeyBytes) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_EPHEMERAL_KEY_LENGTH',
        message: 'Envelope ephemeralPublicKey must be 32 bytes.',
      ),
    );
  }
  if (envelope.nonce.length != ProtocolConstants.nonceBytes) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_NONCE_LENGTH',
        message: 'Envelope nonce must be 24 bytes.',
      ),
    );
  }
  if (envelope.ciphertext.length < ProtocolConstants.aeadTagBytes ||
      envelope.ciphertext.length > ProtocolConstants.maxCiphertextBytes) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_CIPHERTEXT_LENGTH',
        message:
            'Envelope ciphertext length (${envelope.ciphertext.length}) '
            'outside allowed bounds.',
      ),
    );
  }
  if (envelope.totalByteLength > ProtocolConstants.maxEnvelopeBytes) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'ENVELOPE_TOO_LARGE',
        message: 'Envelope exceeds maximum wire size.',
      ),
    );
  }
  if (envelope.hopsLeft < 0 ||
      envelope.hopsLeft > ProtocolConstants.defaultMaxHops) {
    return Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'HOPS_EXCEEDED',
        message:
            'Envelope hopsLeft (${envelope.hopsLeft}) outside [0, '
            '${ProtocolConstants.defaultMaxHops}].',
      ),
    );
  }
  if (envelope.createdAtMs < 0 || envelope.expiresAtMs < 0) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_TIMESTAMP',
        message: 'Envelope timestamps must be non-negative.',
      ),
    );
  }
  if (envelope.expiresAtMs <= envelope.createdAtMs) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_EXPIRY',
        message: 'Envelope expiresAt must be strictly greater than createdAt.',
      ),
    );
  }
  if (envelope.expiresAtMs - envelope.createdAtMs >
      ProtocolConstants.maxTtlMs) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'TTL_EXCEEDED',
        message: 'Envelope TTL exceeds maximum allowed 72 hours.',
      ),
    );
  }
  if (envelope.createdAtMs > nowEpochMs &&
      (envelope.createdAtMs - nowEpochMs) >
          ProtocolConstants.maxClockSkewFutureMs) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'CLOCK_SKEW_FUTURE',
        message: 'Envelope createdAt is more than 15 minutes in the future.',
      ),
    );
  }
  if (envelope.isExpired(nowEpochMs)) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'ENVELOPE_EXPIRED',
        message: 'Envelope has already expired.',
      ),
    );
  }

  final msgIdInput = computeMsgIdInput(
    version: envelope.version,
    createdAtMs: envelope.createdAtMs,
    expiresAtMs: envelope.expiresAtMs,
    recipientTag: envelope.recipientTag,
    ephemeralPublicKey: envelope.ephemeralPublicKey,
    nonce: envelope.nonce,
    ciphertext: envelope.ciphertext,
  );
  final expectedMsgId = blake2b256(msgIdInput);
  if (expectedMsgId.length != ProtocolConstants.msgIdBytes ||
      !constantTimeEquals(expectedMsgId, envelope.msgId)) {
    return const Err<Envelope, ProtocolFailure>(
      ProtocolFailure(
        code: 'MSG_ID_MISMATCH',
        message: 'Recomputed BLAKE2b-256 msgId does not match header msgId.',
      ),
    );
  }

  return Ok<Envelope, ProtocolFailure>(envelope);
}
