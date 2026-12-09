import 'dart:convert';
import 'dart:typed_data';

import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';

/// Encodes [payload] into the canonical MeshTalk v1 inner plaintext binary
/// format (`docs/PROTOCOL.md` §4.2).
Result<Uint8List, ProtocolFailure> encodeInnerPlaintext(
  InnerPlaintext payload,
) {
  if (payload.innerVersion != ProtocolConstants.innerVersion) {
    return Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'UNSUPPORTED_INNER_VERSION',
        message:
            'Unsupported inner plaintext version: ${payload.innerVersion}.',
      ),
    );
  }
  if (payload.senderEd25519PublicKey.length !=
      ProtocolConstants.ed25519PublicKeyBytes) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_SENDER_KEY_LENGTH',
        message: 'senderEd25519PublicKey must be 32 bytes.',
      ),
    );
  }
  if (payload.senderSignature.length !=
      ProtocolConstants.ed25519SignatureBytes) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_SIGNATURE_LENGTH',
        message: 'senderSignature must be 64 bytes.',
      ),
    );
  }

  final replyTo = payload.replyToMsgId;
  if (replyTo != null && replyTo.length != ProtocolConstants.msgIdBytes) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_REPLY_TO_LENGTH',
        message: 'replyToMsgId must be 32 bytes when present.',
      ),
    );
  }
  if (payload.paddingLength < 0 || payload.paddingLength > 0xFFFF) {
    return Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_PADDING_LENGTH',
        message: 'Invalid paddingLength: ${payload.paddingLength}.',
      ),
    );
  }

  final bodyValidation = _validateBodyForType(
    payload.messageType,
    payload.body,
  );
  if (bodyValidation != null) {
    return Err<Uint8List, ProtocolFailure>(bodyValidation);
  }

  final totalLen =
      ProtocolConstants.innerMinPlaintextBytes +
      (replyTo != null ? ProtocolConstants.msgIdBytes : 0) +
      payload.body.length +
      payload.paddingLength;
  if (totalLen > ProtocolConstants.maxPlaintextBytes) {
    return Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INNER_PLAINTEXT_TOO_LARGE',
        message:
            'Encoded inner plaintext ($totalLen bytes) exceeds maximum '
            '${ProtocolConstants.maxPlaintextBytes} bytes.',
      ),
    );
  }

  final out = Uint8List(totalLen); // Zero-initialized for padding bytes.
  final bd = ByteData.sublistView(out);

  out[0] = payload.innerVersion;
  out[1] = payload.messageType.wireValue;
  out
    ..setRange(2, 34, payload.senderEd25519PublicKey)
    ..setRange(34, 98, payload.senderSignature);
  out[98] = payload.flags;

  var offset = 99;
  if (replyTo != null) {
    out.setRange(offset, offset + ProtocolConstants.msgIdBytes, replyTo);
    offset += ProtocolConstants.msgIdBytes;
  }

  bd.setUint16(offset, payload.body.length);
  offset += 2;

  out.setRange(offset, offset + payload.body.length, payload.body);
  offset += payload.body.length;

  bd.setUint16(offset, payload.paddingLength);
  // Remaining `payload.paddingLength` bytes are already 0x00.

  return Ok<Uint8List, ProtocolFailure>(out);
}

/// Strictly decodes decrypted [bytes] into an [InnerPlaintext] payload
/// (`docs/PROTOCOL.md` §4.2).
///
/// Rejects oversized/truncated buffers, unsupported versions or message types,
/// non-zero reserved flag bits, non-zero padding bytes, invalid UTF-8 in
/// `TEXT_MESSAGE` bodies, and non-32-byte `DELIVERY_RECEIPT` bodies without
/// ever throwing an unhandled exception.
Result<InnerPlaintext, ProtocolFailure> decodeInnerPlaintext(Uint8List bytes) {
  if (bytes.length < ProtocolConstants.innerMinPlaintextBytes) {
    return Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'INNER_PLAINTEXT_TOO_SHORT',
        message:
            'Inner plaintext is ${bytes.length} bytes; minimum is '
            '${ProtocolConstants.innerMinPlaintextBytes} bytes.',
      ),
    );
  }
  if (bytes.length > ProtocolConstants.maxPlaintextBytes) {
    return Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'INNER_PLAINTEXT_TOO_LARGE',
        message:
            'Inner plaintext is ${bytes.length} bytes; maximum is '
            '${ProtocolConstants.maxPlaintextBytes} bytes.',
      ),
    );
  }

  final innerVersion = bytes[0];
  if (innerVersion != ProtocolConstants.innerVersion) {
    return Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'UNSUPPORTED_INNER_VERSION',
        message: 'Unsupported inner plaintext version: $innerVersion.',
      ),
    );
  }

  final messageType = InnerMessageType.fromWireValue(bytes[1]);
  if (messageType == null) {
    return Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'UNKNOWN_MESSAGE_TYPE',
        message: 'Unknown inner message type: 0x${bytes[1].toRadixString(16)}.',
      ),
    );
  }

  final senderEd25519PublicKey = bytes.sublist(2, 34);
  final senderSignature = bytes.sublist(34, 98);
  final flags = bytes[98];

  if ((flags & ~ProtocolConstants.innerFlagsAllowedMask) != 0) {
    return Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'RESERVED_FLAGS_SET',
        message:
            'Inner plaintext has non-zero reserved flag bits: '
            '0x${flags.toRadixString(16)}.',
      ),
    );
  }

  final bd = ByteData.sublistView(bytes);
  var offset = 99;
  Uint8List? replyToMsgId;
  if ((flags & ProtocolConstants.innerFlagHasReplyTo) != 0) {
    if (offset + ProtocolConstants.msgIdBytes + 4 > bytes.length) {
      return const Err<InnerPlaintext, ProtocolFailure>(
        ProtocolFailure(
          code: 'INNER_PLAINTEXT_TRUNCATED',
          message: 'Inner plaintext truncated before replyToMsgId.',
        ),
      );
    }
    replyToMsgId = bytes.sublist(offset, offset + ProtocolConstants.msgIdBytes);
    offset += ProtocolConstants.msgIdBytes;
  }

  if (offset + 2 > bytes.length) {
    return const Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'INNER_PLAINTEXT_TRUNCATED',
        message: 'Inner plaintext truncated before bodyLen.',
      ),
    );
  }
  final bodyLen = bd.getUint16(offset);
  offset += 2;

  if (offset + bodyLen + 2 > bytes.length) {
    return const Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'INNER_PLAINTEXT_TRUNCATED',
        message: 'Inner plaintext truncated inside body or before padLen.',
      ),
    );
  }
  final body = bytes.sublist(offset, offset + bodyLen);
  offset += bodyLen;

  final padLen = bd.getUint16(offset);
  offset += 2;

  if (offset + padLen != bytes.length) {
    return Err<InnerPlaintext, ProtocolFailure>(
      ProtocolFailure(
        code: 'INNER_PLAINTEXT_LENGTH_MISMATCH',
        message:
            'Inner plaintext trailing or truncated padding bytes '
            '(expected ${offset + padLen}, got ${bytes.length}).',
      ),
    );
  }

  for (var i = offset; i < bytes.length; i++) {
    if (bytes[i] != 0) {
      return const Err<InnerPlaintext, ProtocolFailure>(
        ProtocolFailure(
          code: 'NON_ZERO_PADDING',
          message: 'Inner plaintext padding contains non-zero bytes.',
        ),
      );
    }
  }

  final bodyValidation = _validateBodyForType(messageType, body);
  if (bodyValidation != null) {
    return Err<InnerPlaintext, ProtocolFailure>(bodyValidation);
  }

  return Ok<InnerPlaintext, ProtocolFailure>(
    InnerPlaintext(
      innerVersion: innerVersion,
      messageType: messageType,
      senderEd25519PublicKey: senderEd25519PublicKey,
      senderSignature: senderSignature,
      replyToMsgId: replyToMsgId,
      body: body,
      paddingLength: padLen,
    ),
  );
}

/// Builds the domain-separated signature transcript (`docs/PROTOCOL.md` §4.3)
/// signed with the sender's Ed25519 identity key:
///
/// ```text
/// "meshtalk-v1-sig"
///   || version (1B)
///   || createdAt (8B)
///   || expiresAt (8B)
///   || recipientX25519PublicKey (32B)
///   || innerVersion (1B)
///   || messageType (1B)
///   || flags (1B)
///   || [replyToMsgId (32B) if hasReplyTo]
///   || bodyLen (2B)
///   || body (bodyLen bytes)
/// ```
Uint8List computeSignatureInput({
  required int version,
  required int createdAtMs,
  required int expiresAtMs,
  required Uint8List recipientX25519PublicKey,
  required InnerPlaintext payload,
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
  if (recipientX25519PublicKey.length !=
      ProtocolConstants.ephemeralPublicKeyBytes) {
    throw ArgumentError.value(
      recipientX25519PublicKey.length,
      'recipientX25519PublicKey.length',
      'recipientX25519PublicKey must be 32 bytes.',
    );
  }
  if (payload.innerVersion < 0 || payload.innerVersion > 0xFF) {
    throw ArgumentError.value(
      payload.innerVersion,
      'payload.innerVersion',
      'innerVersion must fit in uint8.',
    );
  }
  final replyTo = payload.replyToMsgId;
  if (replyTo != null && replyTo.length != ProtocolConstants.msgIdBytes) {
    throw ArgumentError.value(
      replyTo.length,
      'payload.replyToMsgId.length',
      'replyToMsgId must be 32 bytes when present.',
    );
  }
  if (payload.body.length > 0xFFFF) {
    throw ArgumentError.value(
      payload.body.length,
      'payload.body.length',
      'body length exceeds uint16_be maximum.',
    );
  }

  final domain = ProtocolConstants.domainSig; // 15 bytes
  final totalLen =
      domain.length +
      1 + // version
      8 + // createdAt
      8 + // expiresAt
      32 + // recipientX25519PublicKey
      1 + // innerVersion
      1 + // messageType
      1 + // flags
      (replyTo != null ? ProtocolConstants.msgIdBytes : 0) +
      2 + // bodyLen
      payload.body.length;

  final out = Uint8List(totalLen);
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

  out.setRange(offset, offset + 32, recipientX25519PublicKey);
  offset += 32;

  out[offset] = payload.innerVersion;
  out[offset + 1] = payload.messageType.wireValue;
  out[offset + 2] = payload.flags;
  offset += 3;

  if (replyTo != null) {
    out.setRange(offset, offset + ProtocolConstants.msgIdBytes, replyTo);
    offset += ProtocolConstants.msgIdBytes;
  }

  bd.setUint16(offset, payload.body.length);
  offset += 2;

  out.setRange(offset, offset + payload.body.length, payload.body);
  return out;
}

ProtocolFailure? _validateBodyForType(
  InnerMessageType messageType,
  Uint8List body,
) {
  switch (messageType) {
    case InnerMessageType.textMessage:
      try {
        utf8.decode(body);
      } on FormatException {
        return const ProtocolFailure(
          code: 'INVALID_UTF8',
          message: 'TEXT_MESSAGE body is not valid UTF-8.',
        );
      }
      return null;
    case InnerMessageType.deliveryReceipt:
      if (body.length != ProtocolConstants.msgIdBytes) {
        return ProtocolFailure(
          code: 'INVALID_RECEIPT_BODY',
          message:
              'DELIVERY_RECEIPT body must be exactly '
              '${ProtocolConstants.msgIdBytes} bytes (got ${body.length}).',
        );
      }
      return null;
  }
}
