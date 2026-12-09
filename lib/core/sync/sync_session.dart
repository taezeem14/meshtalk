import 'dart:typed_data';

import 'package:meshtalk/core/models/sync_frame.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/routing/bloom_filter.dart';

/// Lifecycle states of a bidirectional peer sync session (`docs/PROTOCOL.md` §7).
enum SyncSessionState {
  connected,
  helloSent,
  inventoryExchanged,
  negotiating,
  transferring,
  completed,
  aborted,
}

/// Action returned by [SyncSession] after processing an inbound [SyncFrame].
final class SyncStepOutput {
  const SyncStepOutput({
    this.outboundFrames = const <SyncFrame>[],
    this.requestedByPeerMsgIdHexes = const <String>[],
    this.inboundEnvelopeBytes,
    this.ackFrame,
    this.misbehaviorPenalty = 0,
    this.abortReason,
  });

  /// Frames to serialize and transmit back to the peer.
  final List<SyncFrame> outboundFrames;

  /// Message IDs (hex) the remote peer wants us to transmit (either requested
  /// via `WANT` or inferred by testing our inventory against a remote Bloom
  /// filter).
  final List<String> requestedByPeerMsgIdHexes;

  /// Raw envelope bytes carried by an inbound `ENVELOPE` frame for router
  /// validation and persistence.
  final Uint8List? inboundEnvelopeBytes;

  /// Inbound `ACK` frame notifying us that the peer stored/rejected an envelope.
  final AckFrame? ackFrame;

  /// Suggested misbehavior penalty points if the peer violated protocol rules.
  final int misbehaviorPenalty;

  /// Non-null when the session transitioned to [SyncSessionState.aborted].
  final String? abortReason;
}

/// Deterministic, pure-Dart state machine for one peer-to-peer sync link.
///
/// Protocol flow (`docs/PROTOCOL.md` §7):
/// `HELLO -> INVENTORY (exact or Bloom) -> WANT -> ENVELOPE* / ACK* -> DONE`.
final class SyncSession {
  SyncSession({
    required this.peerId,
    required Uint8List localSessionId,
    required BloomHashFunction hashFn,
    this.capabilitiesBitmask = 0,
    this.exactInventoryThreshold = ProtocolConstants.exactInventoryThreshold,
    this.maxBatchSize = ProtocolConstants.maxSyncBatchSize,
  }) : localSessionId = Uint8List.fromList(localSessionId).asUnmodifiableView(),
       _hashFn = hashFn;

  final String peerId;
  final Uint8List localSessionId;
  final BloomHashFunction _hashFn;
  final int capabilitiesBitmask;
  final int exactInventoryThreshold;
  final int maxBatchSize;

  SyncSessionState _state = SyncSessionState.connected;
  Uint8List? _remoteSessionId;
  bool _localDoneSent = false;
  bool _remoteDoneReceived = false;
  bool _remoteInventoryReceived = false;
  bool _remoteWantReceived = false;

  SyncSessionState get state => _state;
  Uint8List? get remoteSessionId => _remoteSessionId;
  bool get isTerminal =>
      _state == SyncSessionState.completed ||
      _state == SyncSessionState.aborted;

  /// Initiates the handshake by emitting our `HELLO` frame.
  SyncStepOutput start({required int localInventoryCount}) {
    if (_state != SyncSessionState.connected) {
      return const SyncStepOutput();
    }
    _state = SyncSessionState.helloSent;
    final clampedCount = localInventoryCount.clamp(0, 0xFFFF);
    return SyncStepOutput(
      outboundFrames: <SyncFrame>[
        HelloFrame(
          protocolVersion: ProtocolConstants.protocolVersion,
          sessionId: localSessionId,
          inventoryCount: clampedCount,
          capabilitiesBitmask: capabilitiesBitmask,
        ),
      ],
    );
  }

  /// Processes one decoded inbound [frame] given our current active inventory
  /// [localActiveMsgIds] (ordered by priority) and a fast membership lookup
  /// [hasLocalOrSeen] returning `true` if we already hold or have seen a
  /// given 32-byte `msgId`.
  SyncStepOutput onFrame(
    SyncFrame frame, {
    required List<Uint8List> localActiveMsgIds,
    required bool Function(String msgIdHex) hasLocalOrSeen,
  }) {
    if (isTerminal) {
      // Allow trailing ACK frames arriving right after DONE crossed on the wire.
      if (_state == SyncSessionState.completed && frame is AckFrame) {
        return SyncStepOutput(ackFrame: frame);
      }
      return const SyncStepOutput();
    }

    return switch (frame) {
      HelloFrame() => _handleHello(frame, localActiveMsgIds),
      InventoryFrame() => _handleInventory(
        frame,
        localActiveMsgIds: localActiveMsgIds,
        hasLocalOrSeen: hasLocalOrSeen,
      ),
      WantFrame() => _handleWant(frame),
      EnvelopeFrame() => _handleEnvelope(frame),
      AckFrame() => _handleAck(frame),
      DoneFrame() => _handleDone(),
      ErrorFrame() => _abort('remote_error_${frame.code.name}'),
    };
  }

  /// Marks that we have finished sending all requested envelopes and emits
  /// `DONE` (transitioning to [SyncSessionState.completed] if the remote peer
  /// has also sent `DONE`).
  SyncStepOutput markLocalDone() {
    if (isTerminal || _localDoneSent) {
      return const SyncStepOutput();
    }
    _localDoneSent = true;
    if (_remoteDoneReceived) {
      _state = SyncSessionState.completed;
    } else if (_state == SyncSessionState.inventoryExchanged ||
        _state == SyncSessionState.negotiating) {
      _state = SyncSessionState.transferring;
    }
    return const SyncStepOutput(outboundFrames: <SyncFrame>[DoneFrame()]);
  }

  /// Aborts the session due to link drop or timeout.
  void abort(String reason) {
    if (!isTerminal) {
      _state = SyncSessionState.aborted;
    }
  }

  SyncStepOutput _handleHello(
    HelloFrame frame,
    List<Uint8List> localActiveMsgIds,
  ) {
    if (_state != SyncSessionState.helloSent &&
        _state != SyncSessionState.connected) {
      return _protocolError(
        SyncErrorCode.unexpectedFrame,
        penalty: 15,
        reason: 'unexpected_hello',
      );
    }

    if (frame.protocolVersion != ProtocolConstants.protocolVersion) {
      return _protocolError(
        SyncErrorCode.unsupportedVersion,
        penalty: 5,
        reason: 'unsupported_version_${frame.protocolVersion}',
      );
    }

    _remoteSessionId = frame.sessionId;
    final outbound = <SyncFrame>[];
    if (_state == SyncSessionState.connected) {
      outbound.add(
        HelloFrame(
          protocolVersion: ProtocolConstants.protocolVersion,
          sessionId: localSessionId,
          inventoryCount: localActiveMsgIds.length.clamp(0, 0xFFFF),
          capabilitiesBitmask: capabilitiesBitmask,
        ),
      );
    }

    outbound.add(_buildLocalInventoryFrame(localActiveMsgIds));
    _state = SyncSessionState.inventoryExchanged;
    return SyncStepOutput(outboundFrames: outbound);
  }

  SyncStepOutput _handleInventory(
    InventoryFrame frame, {
    required List<Uint8List> localActiveMsgIds,
    required bool Function(String msgIdHex) hasLocalOrSeen,
  }) {
    if (_state != SyncSessionState.inventoryExchanged ||
        _remoteInventoryReceived) {
      return _protocolError(
        SyncErrorCode.unexpectedFrame,
        penalty: 15,
        reason: 'unexpected_inventory',
      );
    }

    _remoteInventoryReceived = true;
    _state = SyncSessionState.negotiating;

    switch (frame.mode) {
      case InventoryMode.exactList:
        final wanted = <Uint8List>[];
        for (final id in frame.msgIds) {
          if (wanted.length >= ProtocolConstants.maxWantCount) {
            break;
          }
          final hex = _bytesToHex(id);
          if (!hasLocalOrSeen(hex)) {
            wanted.add(id);
          }
        }
        return SyncStepOutput(
          outboundFrames: <SyncFrame>[WantFrame(wanted)],
        );

      case InventoryMode.bloomFilter:
        final filterBytes = frame.filterBytes;
        final hashCount = frame.hashCount;
        final salt = frame.salt;
        if (filterBytes == null ||
            hashCount == null ||
            salt == null ||
            salt.length != MeshBloomFilter.saltBytes ||
            filterBytes.length < MeshBloomFilter.minFilterBytes ||
            filterBytes.length > MeshBloomFilter.defaultMaxBytes ||
            hashCount < MeshBloomFilter.minHashCount ||
            hashCount > MeshBloomFilter.maxHashCount) {
          return _protocolError(
            SyncErrorCode.malformedFrame,
            penalty: 25,
            reason: 'invalid_bloom_parameters',
          );
        }
        final remoteBloom = MeshBloomFilter.fromBytes(
          bytes: filterBytes,
          hashCount: hashCount,
          salt: salt,
          hashFn: _hashFn,
        );

        // Push local envelopes absent from the remote Bloom filter, capped at
        // maxBatchSize per session burst (`docs/PROTOCOL.md` §7).
        final toPush = <String>[];
        for (final localId in localActiveMsgIds) {
          if (toPush.length >= maxBatchSize) {
            break;
          }
          if (!remoteBloom.mightContain(localId)) {
            toPush.add(_bytesToHex(localId));
          }
        }
        _state = SyncSessionState.transferring;
        return SyncStepOutput(
          outboundFrames: <SyncFrame>[WantFrame(const <Uint8List>[])],
          requestedByPeerMsgIdHexes: toPush,
        );
    }
  }

  SyncStepOutput _handleWant(WantFrame frame) {
    if (_state != SyncSessionState.inventoryExchanged &&
        _state != SyncSessionState.negotiating &&
        _state != SyncSessionState.transferring) {
      return _protocolError(
        SyncErrorCode.unexpectedFrame,
        penalty: 15,
        reason: 'unexpected_want',
      );
    }
    if (_remoteWantReceived) {
      return _protocolError(
        SyncErrorCode.unexpectedFrame,
        penalty: 15,
        reason: 'duplicate_want',
      );
    }
    _remoteWantReceived = true;
    _state = SyncSessionState.transferring;

    final requested = <String>[];
    final seen = <String>{};
    for (final id in frame.msgIds) {
      if (requested.length >= maxBatchSize) {
        break;
      }
      final hex = _bytesToHex(id);
      if (seen.add(hex)) {
        requested.add(hex);
      }
    }
    return SyncStepOutput(requestedByPeerMsgIdHexes: requested);
  }

  SyncStepOutput _handleEnvelope(EnvelopeFrame frame) {
    if (_state != SyncSessionState.negotiating &&
        _state != SyncSessionState.transferring &&
        _state != SyncSessionState.inventoryExchanged) {
      return _protocolError(
        SyncErrorCode.unexpectedFrame,
        penalty: 20,
        reason: 'unexpected_envelope',
      );
    }
    _state = SyncSessionState.transferring;
    return SyncStepOutput(inboundEnvelopeBytes: frame.envelopeBytes);
  }

  SyncStepOutput _handleAck(AckFrame frame) {
    if (_state != SyncSessionState.transferring &&
        _state != SyncSessionState.negotiating) {
      return _protocolError(
        SyncErrorCode.unexpectedFrame,
        penalty: 10,
        reason: 'unexpected_ack',
      );
    }
    return SyncStepOutput(ackFrame: frame);
  }

  SyncStepOutput _handleDone() {
    if (_state == SyncSessionState.connected ||
        _state == SyncSessionState.helloSent) {
      return _protocolError(
        SyncErrorCode.unexpectedFrame,
        penalty: 10,
        reason: 'premature_done',
      );
    }
    _remoteDoneReceived = true;
    if (_localDoneSent) {
      _state = SyncSessionState.completed;
    } else {
      _state = SyncSessionState.transferring;
    }
    return const SyncStepOutput();
  }

  InventoryFrame _buildLocalInventoryFrame(List<Uint8List> localActiveMsgIds) {
    if (localActiveMsgIds.length <= exactInventoryThreshold) {
      return InventoryFrame.exact(localActiveMsgIds);
    }
    final bloom = MeshBloomFilter.forItemCount(
      localActiveMsgIds.length,
      salt: localSessionId,
      hashFn: _hashFn,
    );
    localActiveMsgIds.forEach(bloom.add);
    return InventoryFrame.bloom(
      salt: bloom.salt,
      hashCount: bloom.hashCount,
      filterBytes: bloom.bytes,
    );
  }

  SyncStepOutput _protocolError(
    SyncErrorCode code, {
    required int penalty,
    required String reason,
  }) {
    _state = SyncSessionState.aborted;
    return SyncStepOutput(
      outboundFrames: <SyncFrame>[ErrorFrame(code)],
      misbehaviorPenalty: penalty,
      abortReason: reason,
    );
  }

  SyncStepOutput _abort(String reason) {
    _state = SyncSessionState.aborted;
    return SyncStepOutput(abortReason: reason);
  }

  static String _bytesToHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
