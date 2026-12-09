import 'dart:typed_data';

import 'package:meshtalk/core/models/sync_frame.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';

const int _helloFrameBytes = 22;
const int _exactInventoryHeaderBytes = 4;
const int _bloomInventoryHeaderBytes = 21;
const int _wantHeaderBytes = 3;
const int _ackFrameBytes = 34;
const int _doneFrameBytes = 1;
const int _errorFrameBytes = 2;

/// Encodes a [SyncFrame] into its canonical MeshTalk v1 wire representation
/// (`docs/PROTOCOL.md` §7).
Result<Uint8List, ProtocolFailure> encodeSyncFrame(SyncFrame frame) {
  return switch (frame) {
    HelloFrame() => _encodeHello(frame),
    InventoryFrame() => _encodeInventory(frame),
    WantFrame() => _encodeWant(frame),
    EnvelopeFrame() => _encodeEnvelopeFrame(frame),
    AckFrame() => _encodeAck(frame),
    DoneFrame() => Ok<Uint8List, ProtocolFailure>(
      Uint8List.fromList(<int>[ProtocolConstants.frameDone]),
    ),
    ErrorFrame() => Ok<Uint8List, ProtocolFailure>(
      Uint8List.fromList(<int>[
        ProtocolConstants.frameError,
        frame.code.wireValue,
      ]),
    ),
  };
}

/// Strictly decodes untrusted wire [bytes] into a [SyncFrame]
/// (`docs/PROTOCOL.md` §7).
///
/// Handles every frame type `0x10`..`0x16` with strict length and value checks
/// and never throws an unhandled exception on hostile, random, truncated, or
/// oversized inputs.
Result<SyncFrame, ProtocolFailure> decodeSyncFrame(Uint8List bytes) {
  if (bytes.isEmpty) {
    return const Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'EMPTY_FRAME',
        message: 'Sync frame cannot be empty.',
      ),
    );
  }

  return switch (bytes[0]) {
    ProtocolConstants.frameHello => _decodeHello(bytes),
    ProtocolConstants.frameInventory => _decodeInventory(bytes),
    ProtocolConstants.frameWant => _decodeWant(bytes),
    ProtocolConstants.frameEnvelope => _decodeEnvelopeFrame(bytes),
    ProtocolConstants.frameAck => _decodeAck(bytes),
    ProtocolConstants.frameDone => _decodeDone(bytes),
    ProtocolConstants.frameError => _decodeError(bytes),
    final int unknown => Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'UNKNOWN_FRAME_TYPE',
        message: 'Unknown sync frame type: 0x${unknown.toRadixString(16)}.',
      ),
    ),
  };
}

Result<Uint8List, ProtocolFailure> _encodeHello(HelloFrame frame) {
  if (frame.protocolVersion < 0 || frame.protocolVersion > 0xFF) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_HELLO_VERSION',
        message: 'HelloFrame protocolVersion must fit in uint8.',
      ),
    );
  }
  if (frame.sessionId.length != ProtocolConstants.sessionIdBytes) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_SESSION_ID',
        message: 'HelloFrame sessionId must be 16 bytes.',
      ),
    );
  }
  if (frame.inventoryCount < 0 || frame.inventoryCount > 0xFFFF) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_INVENTORY_COUNT',
        message: 'HelloFrame inventoryCount must fit in uint16.',
      ),
    );
  }
  if (frame.capabilitiesBitmask < 0 || frame.capabilitiesBitmask > 0xFFFF) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_CAPABILITIES',
        message: 'HelloFrame capabilitiesBitmask must fit in uint16.',
      ),
    );
  }

  final out = Uint8List(_helloFrameBytes);
  final bd = ByteData.sublistView(out);
  out[0] = ProtocolConstants.frameHello;
  out[1] = frame.protocolVersion;
  out.setRange(2, 18, frame.sessionId);
  bd
    ..setUint16(18, frame.inventoryCount)
    ..setUint16(20, frame.capabilitiesBitmask);
  return Ok<Uint8List, ProtocolFailure>(out);
}

Result<SyncFrame, ProtocolFailure> _decodeHello(Uint8List bytes) {
  if (bytes.length != _helloFrameBytes) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_HELLO_LENGTH',
        message:
            'HELLO frame must be exactly $_helloFrameBytes bytes '
            '(got ${bytes.length}).',
      ),
    );
  }

  final bd = ByteData.sublistView(bytes);
  return Ok<SyncFrame, ProtocolFailure>(
    HelloFrame(
      protocolVersion: bytes[1],
      sessionId: bytes.sublist(2, 18),
      inventoryCount: bd.getUint16(18),
      capabilitiesBitmask: bd.getUint16(20),
    ),
  );
}

Result<Uint8List, ProtocolFailure> _encodeInventory(InventoryFrame frame) {
  switch (frame.mode) {
    case InventoryMode.exactList:
      if (frame.msgIds.length > ProtocolConstants.exactInventoryThreshold) {
        return const Err<Uint8List, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVENTORY_EXACT_LIMIT_EXCEEDED',
            message:
                'EXACT_LIST inventory cannot exceed '
                '${ProtocolConstants.exactInventoryThreshold} msgIds.',
          ),
        );
      }
      for (final id in frame.msgIds) {
        if (id.length != ProtocolConstants.msgIdBytes) {
          return const Err<Uint8List, ProtocolFailure>(
            ProtocolFailure(
              code: 'INVALID_MSG_ID_LENGTH',
              message: 'Every INVENTORY msgId must be 32 bytes.',
            ),
          );
        }
      }
      final totalLen =
          _exactInventoryHeaderBytes +
          frame.msgIds.length * ProtocolConstants.msgIdBytes;
      final out = Uint8List(totalLen);
      final bd = ByteData.sublistView(out);
      out[0] = ProtocolConstants.frameInventory;
      out[1] = InventoryMode.exactList.wireValue;
      bd.setUint16(2, frame.msgIds.length);
      var offset = _exactInventoryHeaderBytes;
      for (final id in frame.msgIds) {
        out.setRange(offset, offset + ProtocolConstants.msgIdBytes, id);
        offset += ProtocolConstants.msgIdBytes;
      }
      return Ok<Uint8List, ProtocolFailure>(out);

    case InventoryMode.bloomFilter:
      final salt = frame.salt;
      final hashCount = frame.hashCount;
      final filterBytes = frame.filterBytes;
      if (salt == null || salt.length != ProtocolConstants.bloomSaltBytes) {
        return const Err<Uint8List, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVALID_BLOOM_SALT',
            message: 'BLOOM_FILTER salt must be 16 bytes.',
          ),
        );
      }
      if (hashCount == null ||
          hashCount < ProtocolConstants.minBloomHashCount ||
          hashCount > ProtocolConstants.maxBloomHashCount) {
        return const Err<Uint8List, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVALID_BLOOM_HASH_COUNT',
            message:
                'BLOOM_FILTER hashCount must be between '
                '${ProtocolConstants.minBloomHashCount} and '
                '${ProtocolConstants.maxBloomHashCount}.',
          ),
        );
      }
      if (filterBytes == null ||
          filterBytes.isEmpty ||
          filterBytes.length > ProtocolConstants.maxBloomFilterBytes) {
        return const Err<Uint8List, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVALID_BLOOM_LENGTH',
            message:
                'BLOOM_FILTER length must be 1..'
                '${ProtocolConstants.maxBloomFilterBytes} bytes.',
          ),
        );
      }

      final totalLen = _bloomInventoryHeaderBytes + filterBytes.length;
      final out = Uint8List(totalLen);
      final bd = ByteData.sublistView(out);
      out[0] = ProtocolConstants.frameInventory;
      out[1] = InventoryMode.bloomFilter.wireValue;
      out.setRange(2, 18, salt);
      out[18] = hashCount;
      bd.setUint16(19, filterBytes.length);
      out.setRange(_bloomInventoryHeaderBytes, totalLen, filterBytes);
      return Ok<Uint8List, ProtocolFailure>(out);
  }
}

Result<SyncFrame, ProtocolFailure> _decodeInventory(Uint8List bytes) {
  if (bytes.length < 2) {
    return const Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVENTORY_TOO_SHORT',
        message: 'INVENTORY frame truncated before mode byte.',
      ),
    );
  }

  final mode = InventoryMode.fromWireValue(bytes[1]);
  if (mode == null) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_INVENTORY_MODE',
        message: 'Unknown INVENTORY mode: 0x${bytes[1].toRadixString(16)}.',
      ),
    );
  }

  final bd = ByteData.sublistView(bytes);
  switch (mode) {
    case InventoryMode.exactList:
      if (bytes.length < _exactInventoryHeaderBytes) {
        return const Err<SyncFrame, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVENTORY_TOO_SHORT',
            message: 'EXACT_LIST INVENTORY frame truncated before count.',
          ),
        );
      }
      final count = bd.getUint16(2);
      if (count > ProtocolConstants.exactInventoryThreshold) {
        return Err<SyncFrame, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVENTORY_EXACT_LIMIT_EXCEEDED',
            message:
                'EXACT_LIST count ($count) exceeds threshold '
                '(${ProtocolConstants.exactInventoryThreshold}).',
          ),
        );
      }
      final expectedLen =
          _exactInventoryHeaderBytes + count * ProtocolConstants.msgIdBytes;
      if (bytes.length != expectedLen) {
        return Err<SyncFrame, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVENTORY_LENGTH_MISMATCH',
            message:
                'EXACT_LIST frame length (${bytes.length}) does not match '
                'expected $expectedLen bytes.',
          ),
        );
      }
      final ids = <Uint8List>[];
      var offset = _exactInventoryHeaderBytes;
      for (var i = 0; i < count; i++) {
        ids.add(bytes.sublist(offset, offset + ProtocolConstants.msgIdBytes));
        offset += ProtocolConstants.msgIdBytes;
      }
      return Ok<SyncFrame, ProtocolFailure>(InventoryFrame.exact(ids));

    case InventoryMode.bloomFilter:
      if (bytes.length < _bloomInventoryHeaderBytes) {
        return const Err<SyncFrame, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVENTORY_TOO_SHORT',
            message: 'BLOOM_FILTER INVENTORY frame truncated before header.',
          ),
        );
      }
      final salt = bytes.sublist(2, 18);
      final hashCount = bytes[18];
      final filterLen = bd.getUint16(19);

      if (hashCount < ProtocolConstants.minBloomHashCount ||
          hashCount > ProtocolConstants.maxBloomHashCount) {
        return Err<SyncFrame, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVALID_BLOOM_HASH_COUNT',
            message:
                'BLOOM_FILTER hashCount ($hashCount) outside allowed range '
                '${ProtocolConstants.minBloomHashCount}..'
                '${ProtocolConstants.maxBloomHashCount}.',
          ),
        );
      }
      if (filterLen == 0 || filterLen > ProtocolConstants.maxBloomFilterBytes) {
        return Err<SyncFrame, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVALID_BLOOM_LENGTH',
            message:
                'BLOOM_FILTER length ($filterLen) outside allowed range '
                '1..${ProtocolConstants.maxBloomFilterBytes}.',
          ),
        );
      }
      final expectedLen = _bloomInventoryHeaderBytes + filterLen;
      if (bytes.length != expectedLen) {
        return Err<SyncFrame, ProtocolFailure>(
          ProtocolFailure(
            code: 'INVENTORY_LENGTH_MISMATCH',
            message:
                'BLOOM_FILTER frame length (${bytes.length}) does not match '
                'expected $expectedLen bytes.',
          ),
        );
      }

      return Ok<SyncFrame, ProtocolFailure>(
        InventoryFrame.bloom(
          salt: salt,
          hashCount: hashCount,
          filterBytes: bytes.sublist(_bloomInventoryHeaderBytes, expectedLen),
        ),
      );
  }
}

Result<Uint8List, ProtocolFailure> _encodeWant(WantFrame frame) {
  if (frame.msgIds.length > ProtocolConstants.maxWantCount) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'WANT_LIMIT_EXCEEDED',
        message:
            'WANT frame cannot exceed ${ProtocolConstants.maxWantCount} msgIds.',
      ),
    );
  }
  for (final id in frame.msgIds) {
    if (id.length != ProtocolConstants.msgIdBytes) {
      return const Err<Uint8List, ProtocolFailure>(
        ProtocolFailure(
          code: 'INVALID_MSG_ID_LENGTH',
          message: 'Every WANT msgId must be 32 bytes.',
        ),
      );
    }
  }

  final totalLen =
      _wantHeaderBytes + frame.msgIds.length * ProtocolConstants.msgIdBytes;
  final out = Uint8List(totalLen);
  final bd = ByteData.sublistView(out);
  out[0] = ProtocolConstants.frameWant;
  bd.setUint16(1, frame.msgIds.length);
  var offset = _wantHeaderBytes;
  for (final id in frame.msgIds) {
    out.setRange(offset, offset + ProtocolConstants.msgIdBytes, id);
    offset += ProtocolConstants.msgIdBytes;
  }
  return Ok<Uint8List, ProtocolFailure>(out);
}

Result<SyncFrame, ProtocolFailure> _decodeWant(Uint8List bytes) {
  if (bytes.length < _wantHeaderBytes) {
    return const Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'WANT_TOO_SHORT',
        message: 'WANT frame truncated before count.',
      ),
    );
  }

  final bd = ByteData.sublistView(bytes);
  final count = bd.getUint16(1);
  if (count > ProtocolConstants.maxWantCount) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'WANT_LIMIT_EXCEEDED',
        message:
            'WANT count ($count) exceeds maximum '
            '(${ProtocolConstants.maxWantCount}).',
      ),
    );
  }

  final expectedLen = _wantHeaderBytes + count * ProtocolConstants.msgIdBytes;
  if (bytes.length != expectedLen) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'WANT_LENGTH_MISMATCH',
        message:
            'WANT frame length (${bytes.length}) does not match expected '
            '$expectedLen bytes.',
      ),
    );
  }

  final ids = <Uint8List>[];
  var offset = _wantHeaderBytes;
  for (var i = 0; i < count; i++) {
    ids.add(bytes.sublist(offset, offset + ProtocolConstants.msgIdBytes));
    offset += ProtocolConstants.msgIdBytes;
  }
  return Ok<SyncFrame, ProtocolFailure>(WantFrame(ids));
}

Result<Uint8List, ProtocolFailure> _encodeEnvelopeFrame(EnvelopeFrame frame) {
  final payloadLen = frame.envelopeBytes.length;
  if (payloadLen < ProtocolConstants.minEnvelopeBytes ||
      payloadLen > ProtocolConstants.maxEnvelopeBytes) {
    return Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_ENVELOPE_FRAME_LENGTH',
        message:
            'ENVELOPE frame payload ($payloadLen bytes) outside allowed range '
            '[${ProtocolConstants.minEnvelopeBytes}, '
            '${ProtocolConstants.maxEnvelopeBytes}].',
      ),
    );
  }

  final out = Uint8List(1 + payloadLen);
  out[0] = ProtocolConstants.frameEnvelope;
  out.setRange(1, out.length, frame.envelopeBytes);
  return Ok<Uint8List, ProtocolFailure>(out);
}

Result<SyncFrame, ProtocolFailure> _decodeEnvelopeFrame(Uint8List bytes) {
  final payloadLen = bytes.length - 1;
  if (payloadLen < ProtocolConstants.minEnvelopeBytes ||
      payloadLen > ProtocolConstants.maxEnvelopeBytes) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_ENVELOPE_FRAME_LENGTH',
        message:
            'ENVELOPE frame payload ($payloadLen bytes) outside allowed range '
            '[${ProtocolConstants.minEnvelopeBytes}, '
            '${ProtocolConstants.maxEnvelopeBytes}].',
      ),
    );
  }

  return Ok<SyncFrame, ProtocolFailure>(EnvelopeFrame(bytes.sublist(1)));
}

Result<Uint8List, ProtocolFailure> _encodeAck(AckFrame frame) {
  if (frame.msgId.length != ProtocolConstants.msgIdBytes) {
    return const Err<Uint8List, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_MSG_ID_LENGTH',
        message: 'ACK msgId must be 32 bytes.',
      ),
    );
  }
  final out = Uint8List(_ackFrameBytes);
  out[0] = ProtocolConstants.frameAck;
  out.setRange(1, 33, frame.msgId);
  out[33] = frame.status.wireValue;
  return Ok<Uint8List, ProtocolFailure>(out);
}

Result<SyncFrame, ProtocolFailure> _decodeAck(Uint8List bytes) {
  if (bytes.length != _ackFrameBytes) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_ACK_LENGTH',
        message:
            'ACK frame must be exactly $_ackFrameBytes bytes '
            '(got ${bytes.length}).',
      ),
    );
  }
  final status = AckStatus.fromWireValue(bytes[33]);
  if (status == null) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_ACK_STATUS',
        message: 'Unknown ACK status: 0x${bytes[33].toRadixString(16)}.',
      ),
    );
  }
  return Ok<SyncFrame, ProtocolFailure>(
    AckFrame(msgId: bytes.sublist(1, 33), status: status),
  );
}

Result<SyncFrame, ProtocolFailure> _decodeDone(Uint8List bytes) {
  if (bytes.length != _doneFrameBytes) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_DONE_LENGTH',
        message:
            'DONE frame must be exactly $_doneFrameBytes byte '
            '(got ${bytes.length}).',
      ),
    );
  }
  return const Ok<SyncFrame, ProtocolFailure>(DoneFrame());
}

Result<SyncFrame, ProtocolFailure> _decodeError(Uint8List bytes) {
  if (bytes.length != _errorFrameBytes) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_ERROR_LENGTH',
        message:
            'ERROR frame must be exactly $_errorFrameBytes bytes '
            '(got ${bytes.length}).',
      ),
    );
  }
  final code = SyncErrorCode.fromWireValue(bytes[1]);
  if (code == null) {
    return Err<SyncFrame, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_ERROR_CODE',
        message: 'Unknown ERROR code: 0x${bytes[1].toRadixString(16)}.',
      ),
    );
  }
  return Ok<SyncFrame, ProtocolFailure>(ErrorFrame(code));
}
