import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';
import 'package:meta/meta.dart';

const ListEquality<int> _syncByteEquality = ListEquality<int>();
const ListEquality<List<int>> _syncByteListEquality = ListEquality<List<int>>(
  _syncByteEquality,
);

/// Inventory encoding mode for `INVENTORY` (`0x11`) sync frames.
enum InventoryMode {
  exactList(0x01),
  bloomFilter(0x02)
  ;

  const InventoryMode(this.wireValue);

  final int wireValue;

  static InventoryMode? fromWireValue(int value) => switch (value) {
    0x01 => InventoryMode.exactList,
    0x02 => InventoryMode.bloomFilter,
    _ => null,
  };
}

/// Acknowledgement status for `ACK` (`0x14`) sync frames.
enum AckStatus {
  stored(0x00),
  duplicate(0x01),
  rejected(0x02)
  ;

  const AckStatus(this.wireValue);

  final int wireValue;

  static AckStatus? fromWireValue(int value) => switch (value) {
    0x00 => AckStatus.stored,
    0x01 => AckStatus.duplicate,
    0x02 => AckStatus.rejected,
    _ => null,
  };
}

/// Wire error code for `ERROR` (`0x16`) sync frames.
enum SyncErrorCode {
  unsupportedVersion(0x01),
  malformedFrame(0x02),
  rateLimited(0x03),
  unexpectedFrame(0x04),
  internalError(0x05)
  ;

  const SyncErrorCode(this.wireValue);

  final int wireValue;

  static SyncErrorCode? fromWireValue(int value) => switch (value) {
    0x01 => SyncErrorCode.unsupportedVersion,
    0x02 => SyncErrorCode.malformedFrame,
    0x03 => SyncErrorCode.rateLimited,
    0x04 => SyncErrorCode.unexpectedFrame,
    0x05 => SyncErrorCode.internalError,
    _ => null,
  };
}

/// Sealed hierarchy of peer sync handshake frames (`docs/PROTOCOL.md` §7).
@immutable
sealed class SyncFrame {
  const SyncFrame();

  /// Single-byte wire frame type discriminator (`0x10`..`0x16`).
  int get frameTypeCode;
}

/// `HELLO` (`0x10`) frame initiating a bidirectional peer sync session.
final class HelloFrame extends SyncFrame {
  HelloFrame({
    required this.protocolVersion,
    required Uint8List sessionId,
    required this.inventoryCount,
    required this.capabilitiesBitmask,
  }) : sessionId = Uint8List.fromList(sessionId).asUnmodifiableView();

  final int protocolVersion;

  /// 16-byte ephemeral session identifier.
  final Uint8List sessionId;

  /// Number of active envelopes currently held by the sender (`uint16_be`).
  final int inventoryCount;

  /// Protocol capability flags (`uint16_be`).
  final int capabilitiesBitmask;

  @override
  int get frameTypeCode => ProtocolConstants.frameHello;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is HelloFrame &&
        other.protocolVersion == protocolVersion &&
        _syncByteEquality.equals(other.sessionId, sessionId) &&
        other.inventoryCount == inventoryCount &&
        other.capabilitiesBitmask == capabilitiesBitmask;
  }

  @override
  int get hashCode => Object.hash(
    protocolVersion,
    _syncByteEquality.hash(sessionId),
    inventoryCount,
    capabilitiesBitmask,
  );

  @override
  String toString() =>
      'HelloFrame('
      'protocolVersion: $protocolVersion, '
      'sessionId: ${redactTag(sessionId)}, '
      'inventoryCount: $inventoryCount, '
      'capabilitiesBitmask: 0x${capabilitiesBitmask.toRadixString(16)})';
}

/// `INVENTORY` (`0x11`) frame advertising held envelopes via either an exact
/// list of message IDs or a salted Bloom filter.
final class InventoryFrame extends SyncFrame {
  InventoryFrame.exact(List<Uint8List> msgIds)
    : mode = InventoryMode.exactList,
      msgIds = List<Uint8List>.unmodifiable(
        msgIds.map((id) => Uint8List.fromList(id).asUnmodifiableView()),
      ),
      salt = null,
      hashCount = null,
      filterBytes = null;

  InventoryFrame.bloom({
    required Uint8List salt,
    required int this.hashCount,
    required Uint8List filterBytes,
  }) : mode = InventoryMode.bloomFilter,
       msgIds = const <Uint8List>[],
       salt = Uint8List.fromList(salt).asUnmodifiableView(),
       filterBytes = Uint8List.fromList(filterBytes).asUnmodifiableView();

  final InventoryMode mode;

  /// List of 32-byte message IDs when [mode] is [InventoryMode.exactList].
  final List<Uint8List> msgIds;

  /// 16-byte Bloom filter session salt when [mode] is [InventoryMode.bloomFilter].
  final Uint8List? salt;

  /// Number of Bloom hash functions (`1..16`) when [mode] is
  /// [InventoryMode.bloomFilter].
  final int? hashCount;

  /// Raw Bloom filter bit array (`<= 8192` bytes) when [mode] is
  /// [InventoryMode.bloomFilter].
  final Uint8List? filterBytes;

  @override
  int get frameTypeCode => ProtocolConstants.frameInventory;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is InventoryFrame &&
        other.mode == mode &&
        _syncByteListEquality.equals(other.msgIds, msgIds) &&
        _nullableByteEqual(other.salt, salt) &&
        other.hashCount == hashCount &&
        _nullableByteEqual(other.filterBytes, filterBytes);
  }

  @override
  int get hashCode => Object.hash(
    mode,
    _syncByteListEquality.hash(msgIds),
    salt == null ? null : _syncByteEquality.hash(salt),
    hashCount,
    filterBytes == null ? null : _syncByteEquality.hash(filterBytes),
  );

  @override
  String toString() => switch (mode) {
    InventoryMode.exactList => 'InventoryFrame.exact(count: ${msgIds.length})',
    InventoryMode.bloomFilter =>
      'InventoryFrame.bloom(hashCount: $hashCount, '
          'filterBytes: ${filterBytes?.length ?? 0}B)',
  };

  static bool _nullableByteEqual(Uint8List? a, Uint8List? b) {
    if (a == null && b == null) {
      return true;
    }
    if (a == null || b == null) {
      return false;
    }
    return _syncByteEquality.equals(a, b);
  }
}

/// `WANT` (`0x12`) frame requesting specific missing message IDs from a peer.
final class WantFrame extends SyncFrame {
  WantFrame(List<Uint8List> msgIds)
    : msgIds = List<Uint8List>.unmodifiable(
        msgIds.map((id) => Uint8List.fromList(id).asUnmodifiableView()),
      );

  /// Requested 32-byte message IDs.
  final List<Uint8List> msgIds;

  @override
  int get frameTypeCode => ProtocolConstants.frameWant;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is WantFrame &&
        _syncByteListEquality.equals(other.msgIds, msgIds);
  }

  @override
  int get hashCode => _syncByteListEquality.hash(msgIds);

  @override
  String toString() => 'WantFrame(count: ${msgIds.length})';
}

/// `ENVELOPE` (`0x13`) frame carrying raw serialized v1 envelope bytes.
final class EnvelopeFrame extends SyncFrame {
  EnvelopeFrame(Uint8List envelopeBytes)
    : envelopeBytes = Uint8List.fromList(envelopeBytes).asUnmodifiableView();

  /// Raw v1 wire envelope bytes (`132..16384` bytes).
  final Uint8List envelopeBytes;

  @override
  int get frameTypeCode => ProtocolConstants.frameEnvelope;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is EnvelopeFrame &&
        _syncByteEquality.equals(other.envelopeBytes, envelopeBytes);
  }

  @override
  int get hashCode => _syncByteEquality.hash(envelopeBytes);

  @override
  String toString() => 'EnvelopeFrame(bytes: ${envelopeBytes.length})';
}

/// `ACK` (`0x14`) frame acknowledging receipt/validation of a single envelope.
final class AckFrame extends SyncFrame {
  AckFrame({
    required Uint8List msgId,
    required this.status,
  }) : msgId = Uint8List.fromList(msgId).asUnmodifiableView();

  /// 32-byte message ID of the acknowledged envelope.
  final Uint8List msgId;

  /// Storage/validation disposition.
  final AckStatus status;

  @override
  int get frameTypeCode => ProtocolConstants.frameAck;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AckFrame &&
        _syncByteEquality.equals(other.msgId, msgId) &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(_syncByteEquality.hash(msgId), status);

  @override
  String toString() =>
      'AckFrame(msgId: ${redactTag(msgId)}, status: ${status.name})';
}

/// `DONE` (`0x15`) frame signaling that the sender has finished streaming
/// requested envelopes for the current sync session.
final class DoneFrame extends SyncFrame {
  const DoneFrame();

  @override
  int get frameTypeCode => ProtocolConstants.frameDone;

  @override
  bool operator ==(Object other) => other is DoneFrame;

  @override
  int get hashCode => ProtocolConstants.frameDone.hashCode;

  @override
  String toString() => 'DoneFrame()';
}

/// `ERROR` (`0x16`) frame signaling a protocol or session error before aborting.
final class ErrorFrame extends SyncFrame {
  const ErrorFrame(this.code);

  final SyncErrorCode code;

  @override
  int get frameTypeCode => ProtocolConstants.frameError;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ErrorFrame && other.code == code;
  }

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'ErrorFrame(code: ${code.name})';
}
