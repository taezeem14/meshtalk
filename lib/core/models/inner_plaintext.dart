import 'dart:convert';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meta/meta.dart';

const ListEquality<int> _innerByteEquality = ListEquality<int>();

/// Inner encrypted payload message types (`docs/PROTOCOL.md` §4.2).
enum InnerMessageType {
  textMessage(0x01),
  deliveryReceipt(0x02)
  ;

  const InnerMessageType(this.wireValue);

  final int wireValue;

  /// Resolves a wire byte value to its corresponding [InnerMessageType], or
  /// returns `null` if the wire byte is unrecognized.
  static InnerMessageType? fromWireValue(int value) => switch (value) {
    0x01 => InnerMessageType.textMessage,
    0x02 => InnerMessageType.deliveryReceipt,
    _ => null,
  };
}

/// Immutable decrypted MeshTalk inner plaintext payload (`docs/PROTOCOL.md` §4.2).
///
/// [toString] is strictly redacted and NEVER prints message body text, raw
/// keys, or raw signatures.
@immutable
final class InnerPlaintext {
  InnerPlaintext({
    required this.messageType,
    required Uint8List senderEd25519PublicKey,
    required Uint8List senderSignature,
    required Uint8List body,
    this.innerVersion = ProtocolConstants.innerVersion,
    Uint8List? replyToMsgId,
    this.paddingLength = 0,
  }) : senderEd25519PublicKey = Uint8List.fromList(
         senderEd25519PublicKey,
       ).asUnmodifiableView(),
       senderSignature = Uint8List.fromList(
         senderSignature,
       ).asUnmodifiableView(),
       replyToMsgId = replyToMsgId == null
           ? null
           : Uint8List.fromList(replyToMsgId).asUnmodifiableView(),
       body = Uint8List.fromList(body).asUnmodifiableView();

  /// Inner payload schema version (must be `0x01` in v1).
  final int innerVersion;

  /// Payload discriminator (`TEXT_MESSAGE` or `DELIVERY_RECEIPT`).
  final InnerMessageType messageType;

  /// 32-byte sender long-term Ed25519 public key.
  final Uint8List senderEd25519PublicKey;

  /// 64-byte detached Ed25519 signature over the domain-separated transcript.
  final Uint8List senderSignature;

  /// Optional 32-byte message ID being replied to (present iff `flags & 0x01 != 0`).
  final Uint8List? replyToMsgId;

  /// UTF-8 message body (for [InnerMessageType.textMessage]) or 32-byte
  /// acknowledged `msgId` (for [InnerMessageType.deliveryReceipt]).
  final Uint8List body;

  /// Number of zero-padding bytes (`0x00`) appended for coarse size bucketing.
  final int paddingLength;

  /// Whether [replyToMsgId] is set.
  bool get hasReplyTo => replyToMsgId != null;

  /// Encoded `flags` byte (`0x01` when [hasReplyTo] is `true`, else `0x00`).
  int get flags => hasReplyTo ? ProtocolConstants.innerFlagHasReplyTo : 0;

  /// Decodes [body] strictly as UTF-8 text.
  ///
  /// Intended for [InnerMessageType.textMessage] payloads; throws
  /// [FormatException] if [body] contains invalid UTF-8 sequences.
  String get bodyAsUtf8 => utf8.decode(body);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is InnerPlaintext &&
        other.innerVersion == innerVersion &&
        other.messageType == messageType &&
        _innerByteEquality.equals(
          other.senderEd25519PublicKey,
          senderEd25519PublicKey,
        ) &&
        _innerByteEquality.equals(other.senderSignature, senderSignature) &&
        _nullableBytesEqual(other.replyToMsgId, replyToMsgId) &&
        _innerByteEquality.equals(other.body, body) &&
        other.paddingLength == paddingLength;
  }

  @override
  int get hashCode => Object.hash(
    innerVersion,
    messageType,
    _innerByteEquality.hash(senderEd25519PublicKey),
    _innerByteEquality.hash(senderSignature),
    replyToMsgId == null ? null : _innerByteEquality.hash(replyToMsgId),
    _innerByteEquality.hash(body),
    paddingLength,
  );

  @override
  String toString() =>
      'InnerPlaintext('
      'innerVersion: $innerVersion, '
      'messageType: ${messageType.name}, '
      'senderEd25519PublicKey: [REDACTED ${senderEd25519PublicKey.length}B], '
      'senderSignature: [REDACTED ${senderSignature.length}B], '
      'hasReplyTo: $hasReplyTo, '
      'bodyBytes: ${body.length}, '
      'paddingLength: $paddingLength)';

  static bool _nullableBytesEqual(Uint8List? a, Uint8List? b) {
    if (a == null && b == null) {
      return true;
    }
    if (a == null || b == null) {
      return false;
    }
    return _innerByteEquality.equals(a, b);
  }
}
