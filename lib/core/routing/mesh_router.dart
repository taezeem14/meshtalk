import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/interfaces/dedup_store.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/models/sync_frame.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/inner_plaintext_codec.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/protocol/sync_frame_codec.dart';
import 'package:meshtalk/core/routing/contact_history_router.dart';
import 'package:meshtalk/core/routing/in_memory_dedup_store.dart';
import 'package:meshtalk/core/routing/rate_limiter.dart';
import 'package:meshtalk/core/routing/relay_queue.dart';
import 'package:meshtalk/core/routing/spray_and_wait.dart';
import 'package:meshtalk/core/sync/sync_session.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/feature_flags.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';
import 'package:meshtalk/core/utils/result.dart';

/// A decrypted, signature-verified incoming text message delivered to this node.
final class DeliveredMessage {
  DeliveredMessage({
    required this.msgIdHex,
    required Uint8List senderEd25519PublicKey,
    required this.body,
    required this.createdAtMs,
    required this.expiresAtMs,
    required this.hopsLeft,
    required this.isKnownContact,
    Uint8List? replyToMsgId,
  }) : senderEd25519PublicKey = Uint8List.fromList(
         senderEd25519PublicKey,
       ).asUnmodifiableView(),
       replyToMsgId = replyToMsgId == null
           ? null
           : Uint8List.fromList(replyToMsgId).asUnmodifiableView();

  final String msgIdHex;
  final Uint8List senderEd25519PublicKey;
  final String body;
  final int createdAtMs;
  final int expiresAtMs;
  final int hopsLeft;
  final bool isKnownContact;
  final Uint8List? replyToMsgId;
}

/// A verified signed delivery receipt acknowledging one of our sent messages.
final class VerifiedDeliveryReceipt {
  VerifiedDeliveryReceipt({
    required this.receiptMsgIdHex,
    required this.ackedMsgIdHex,
    required Uint8List senderEd25519PublicKey,
    required this.receivedAtEpochMs,
  }) : senderEd25519PublicKey = Uint8List.fromList(
         senderEd25519PublicKey,
       ).asUnmodifiableView();

  final String receiptMsgIdHex;
  final String ackedMsgIdHex;
  final Uint8List senderEd25519PublicKey;
  final int receivedAtEpochMs;
}

/// Live local telemetry counters (never transmitted off-device).
final class RouterMetrics {
  int envelopesSent = 0;
  int envelopesReceived = 0;
  int envelopesStoredForRelay = 0;
  int envelopesDelivered = 0;
  int receiptsSent = 0;
  int receiptsReceived = 0;
  int envelopesRejected = 0;
  int duplicatesIgnored = 0;
  int rateLimitedFrames = 0;
  int storageFullRejections = 0;
  int sprayAndWaitSkippedRelays = 0;
  int waitPhaseDirectDeliveries = 0;
  int totalWireBytesSent = 0;
  int totalWireBytesReceived = 0;
}

/// Callback returning whether [senderEd25519PublicKey] is in our local contacts.
typedef ContactLookupFn =
    FutureOr<bool> Function(Uint8List senderEd25519PublicKey);

/// Callback returning the X25519 encryption key of a contact for receipt replies
/// (or `null` if unknown or receipts are disabled for that contact).
typedef ReceiptRecipientResolver =
    FutureOr<Uint8List?> Function(Uint8List senderEd25519PublicKey);

/// Pure-Dart delay-tolerant mesh router orchestrating sync handshakes,
/// envelope validation, decryption, delivery receipts, deduplication,
/// rate limiting, and epidemic/spray-and-wait store-and-forward relaying.
final class MeshRouter {
  MeshRouter({
    required this.identity,
    required this.transport,
    required this.crypto,
    required this.clock,
    DedupStore? dedupStore,
    RelayStore? relayStore,
    PeerRateLimiter? rateLimiter,
    RedactedLogger? logger,
    FeatureFlags? featureFlags,
    SprayAndWaitPolicy? sprayAndWaitPolicy,
    ContactHistoryRouter? contactHistoryRouter,
    this.peerStatsRepo,
    this.isKnownContact,
    this.resolveReceiptTarget,
    this.defaultMaxHops = ProtocolConstants.defaultMaxHops,
    this.defaultTtlMs = ProtocolConstants.defaultTtlMs,
    this.defaultSprayCopies = SprayAndWaitPolicy.defaultInitialCopies,
  }) : dedupStore = dedupStore ?? InMemoryDedupStore(clock: clock),
       relayStore = relayStore ?? InMemoryRelayStore(clock: clock),
       rateLimiter = rateLimiter ?? PeerRateLimiter(clock: clock),
       logger = logger ?? RedactedLogger(clock: clock),
       featureFlags = featureFlags ?? FeatureFlags.defaults,
       sprayAndWaitPolicy =
           sprayAndWaitPolicy ??
           SprayAndWaitPolicy(
             initialCopies: defaultSprayCopies.clamp(
               SprayAndWaitPolicy.minCopies,
               SprayAndWaitPolicy.maxCopies,
             ),
           ),
       contactHistoryRouter = contactHistoryRouter ?? ContactHistoryRouter();

  final IdentityKeyBundle identity;
  final MeshTransport transport;
  final CryptoService crypto;
  final MeshClock clock;
  final DedupStore dedupStore;
  final RelayStore relayStore;
  final PeerRateLimiter rateLimiter;
  final RedactedLogger logger;
  final FeatureFlags featureFlags;
  final SprayAndWaitPolicy sprayAndWaitPolicy;
  final ContactHistoryRouter contactHistoryRouter;
  final PeerStatsRepository? peerStatsRepo;
  final ContactLookupFn? isKnownContact;
  final ReceiptRecipientResolver? resolveReceiptTarget;
  final int defaultMaxHops;
  final int defaultTtlMs;
  final int defaultSprayCopies;

  final RouterMetrics metrics = RouterMetrics();

  final Map<String, SyncSession> _sessions = <String, SyncSession>{};
  final Set<String> _connectedPeers = <String>{};
  final Map<String, String?> _discoveredPeers = <String, String?>{};
  final Map<String, MessageDeliveryStatus> _outboxStatus =
      <String, MessageDeliveryStatus>{};

  final StreamController<DeliveredMessage> _deliveredController =
      StreamController<DeliveredMessage>.broadcast();
  final StreamController<VerifiedDeliveryReceipt> _receiptController =
      StreamController<VerifiedDeliveryReceipt>.broadcast();
  final StreamController<(String, MessageDeliveryStatus)> _statusController =
      StreamController<(String, MessageDeliveryStatus)>.broadcast();

  StreamSubscription<TransportEvent>? _transportSub;
  Future<void> _eventQueue = Future<void>.value();
  bool _started = false;
  bool _disposed = false;

  Stream<DeliveredMessage> get deliveredMessages => _deliveredController.stream;

  Stream<VerifiedDeliveryReceipt> get deliveryReceipts =>
      _receiptController.stream;

  Stream<(String, MessageDeliveryStatus)> get deliveryStatusChanges =>
      _statusController.stream;

  Set<String> get connectedPeers => Set<String>.unmodifiable(_connectedPeers);

  /// Currently advertising peers seen by the transport (`peerId -> name`).
  Map<String, String?> get discoveredPeers =>
      Map<String, String?>.unmodifiable(_discoveredPeers);

  MessageDeliveryStatus? statusOf(String msgIdHex) => _outboxStatus[msgIdHex];

  /// Starts the transport and begins listening for peer link events.
  Future<Result<void, Failure>> start({
    PowerMode powerMode = PowerMode.balanced,
  }) async {
    if (_disposed) {
      return const Err<void, Failure>(
        UnexpectedFailure(message: 'Router has already been disposed.'),
      );
    }
    if (_started) {
      return const Ok<void, Failure>(null);
    }
    _transportSub = transport.events.listen(_enqueueEvent);
    final result = await transport.start(powerMode: powerMode);
    if (result.isOk) {
      _started = true;
    } else {
      await _transportSub?.cancel();
      _transportSub = null;
    }
    return result;
  }

  /// Stops transport listening and aborts active sync sessions.
  Future<void> stop() async {
    _started = false;
    await _transportSub?.cancel();
    _transportSub = null;
    for (final session in _sessions.values) {
      session.abort('router_stopped');
    }
    _sessions.clear();
    _connectedPeers.clear();
    _discoveredPeers.clear();
    await transport.stop();
  }

  /// Disposes router resources and closes event streams.
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _deliveredController.close();
    await _receiptController.close();
    await _statusController.close();
  }

  /// Waits for all queued inbound transport events to finish processing.
  Future<void> drainEvents() => _eventQueue;

  /// Seals, signs, persists, and queues a new end-to-end encrypted text
  /// message for [recipientX25519PublicKey].
  Future<Result<Envelope, Failure>> sendTextMessage({
    required Uint8List recipientX25519PublicKey,
    required String text,
    Uint8List? replyToMsgId,
    int? ttlMs,
    int? maxHops,
  }) async {
    final bodyBytes = Uint8List.fromList(utf8.encode(text));
    return _sealAndQueue(
      recipientX25519PublicKey: recipientX25519PublicKey,
      messageType: InnerMessageType.textMessage,
      body: bodyBytes,
      replyToMsgId: replyToMsgId,
      ttlMs: ttlMs ?? defaultTtlMs,
      maxHops: maxHops ?? defaultMaxHops,
      priority: RelayPriority.ownUndelivered,
      isOwnMessage: true,
    );
  }

  /// Purges expired envelopes from both [relayStore] and [dedupStore], marking
  /// any expired own outbox messages as [MessageDeliveryStatus.expired].
  Future<int> purgeExpired() async {
    final nowMs = clock.nowEpochMs();
    final allBefore = await relayStore.listAll();
    for (final item in allBefore) {
      if (item.isOwnMessage &&
          item.expiresAtEpochMs <= nowMs &&
          _outboxStatus[item.msgIdHex] != MessageDeliveryStatus.delivered) {
        _setOutboxStatus(item.msgIdHex, MessageDeliveryStatus.expired);
      }
    }
    final purgedRelay = await relayStore.purgeExpired(nowMs);
    await dedupStore.purgeExpired(nowMs);
    return purgedRelay;
  }

  /// Triggers a fresh sync session with every currently connected peer that
  /// does not already have an active sync session in flight.
  Future<void> syncConnectedPeers({String? excludePeerId}) async {
    for (final peerId in _connectedPeers.toList(growable: false)) {
      if (peerId == excludePeerId || rateLimiter.isBlocked(peerId)) {
        continue;
      }
      final existing = _sessions[peerId];
      if (existing != null && !existing.isTerminal) {
        continue;
      }
      await _startSyncSession(peerId);
    }
  }

  void _enqueueEvent(TransportEvent event) {
    _eventQueue = _eventQueue.then((_) => _handleTransportEvent(event));
  }

  Future<void> _handleTransportEvent(TransportEvent event) async {
    if (_disposed) return;
    switch (event) {
      case PeerDiscovered():
        _discoveredPeers[event.peerId] = event.endpointName;
        logger.debug('Router', 'Peer discovered: ${event.peerId}');
      case PeerLost():
        // PeerLost only indicates the remote advertising beacon is no longer
        // visible (which happens normally during Wi-Fi Direct upgrades or
        // discovery pauses). Never tear down a live connected link here; only
        // LinkDown signals an actual transport disconnect.
        _discoveredPeers.remove(event.peerId);
        logger.debug('Router', 'Peer beacon lost: ${event.peerId}');
      case LinkUp():
        if (rateLimiter.isBlocked(event.peerId)) {
          logger.warning(
            'Router',
            'Ignoring LinkUp from blocked peer ${event.peerId}',
          );
          await transport.disconnectPeer(event.peerId);
          return;
        }
        _connectedPeers.add(event.peerId);
        if (featureFlags.enableContactHistoryRouting) {
          contactHistoryRouter.recordEncounter(
            event.peerId,
            nowEpochMs: clock.nowEpochMs(),
          );
        }
        await _startSyncSession(event.peerId);
      case LinkDown():
        _connectedPeers.remove(event.peerId);
        _sessions.remove(event.peerId)?.abort(event.reason ?? 'link_down');
      case BytesReceived():
        await _handleInboundBytes(event.peerId, event.payload);
      case HealthChanged():
        logger.info('Router', 'Transport health: ${event.health.name}');
    }
  }

  Future<void> _startSyncSession(String peerId) async {
    await purgeExpired();
    final sessionId = crypto.randomBytes(ProtocolConstants.sessionIdBytes);
    final active = await relayStore.listActive(clock.nowEpochMs());
    final session = SyncSession(
      peerId: peerId,
      localSessionId: sessionId,
      hashFn: crypto.blake2b256,
    );
    _sessions[peerId] = session;
    final step = session.start(localInventoryCount: active.length);
    await _sendSyncFrames(peerId, step.outboundFrames);
  }

  Future<void> _handleInboundBytes(String peerId, Uint8List rawBytes) async {
    metrics.totalWireBytesReceived += rawBytes.length;
    if (rateLimiter.isBlocked(peerId)) {
      metrics.rateLimitedFrames++;
      await transport.disconnectPeer(peerId);
      return;
    }
    if (!rateLimiter.allowFrame(peerId, byteCost: rawBytes.length)) {
      metrics.rateLimitedFrames++;
      await _recordPeerMisbehavior(
        peerId,
        20,
        reason: 'rate_limit_exceeded',
      );
      await _sendSyncFrames(
        peerId,
        const <SyncFrame>[ErrorFrame(SyncErrorCode.rateLimited)],
      );
      if (rateLimiter.isBlocked(peerId)) {
        _sessions.remove(peerId)?.abort('peer_blocked');
        await transport.disconnectPeer(peerId);
      }
      return;
    }

    final decoded = decodeSyncFrame(rawBytes);
    if (decoded case Err<SyncFrame, ProtocolFailure>(:final failure)) {
      metrics.envelopesRejected++;
      await _recordPeerMisbehavior(peerId, 25, reason: failure.code);
      await _sendSyncFrames(
        peerId,
        const <SyncFrame>[ErrorFrame(SyncErrorCode.malformedFrame)],
      );
      if (rateLimiter.isBlocked(peerId)) {
        _sessions.remove(peerId)?.abort('malformed_frame_block');
        await transport.disconnectPeer(peerId);
      }
      return;
    }

    final frame = decoded.valueOrNull!;
    var session = _sessions[peerId];
    if (frame is AckFrame &&
        session != null &&
        session.state == SyncSessionState.completed) {
      await _handleInboundAck(frame);
      return;
    }
    if (session == null || session.isTerminal) {
      if (frame is! HelloFrame) {
        metrics.envelopesRejected++;
        rateLimiter.recordMisbehavior(
          peerId,
          10,
          reason: 'frame_without_hello',
        );
        return;
      }
      session = SyncSession(
        peerId: peerId,
        localSessionId: crypto.randomBytes(ProtocolConstants.sessionIdBytes),
        hashFn: crypto.blake2b256,
      );
      _sessions[peerId] = session;
    }

    final nowMs = clock.nowEpochMs();
    final activeEnvelopes = await relayStore.listActive(nowMs);
    final localActiveIds = <Uint8List>[];
    final localKnownHex = <String>{};
    for (final stored in activeEnvelopes) {
      final idBytes = _hexToBytes(stored.msgIdHex);
      if (idBytes != null) {
        localActiveIds.add(idBytes);
        localKnownHex.add(stored.msgIdHex);
      }
    }

    if (frame is InventoryFrame && frame.mode == InventoryMode.exactList) {
      for (final id in frame.msgIds) {
        final hex = _bytesToHex(id);
        if (!localKnownHex.contains(hex) && await dedupStore.hasSeen(hex)) {
          localKnownHex.add(hex);
        }
      }
    }

    final step = session.onFrame(
      frame,
      localActiveMsgIds: localActiveIds,
      hasLocalOrSeen: localKnownHex.contains,
    );

    if (step.misbehaviorPenalty > 0) {
      await _recordPeerMisbehavior(
        peerId,
        step.misbehaviorPenalty,
        reason: step.abortReason,
      );
    }

    await _sendSyncFrames(peerId, step.outboundFrames);

    if (step.requestedByPeerMsgIdHexes.isNotEmpty) {
      await _transmitRequestedEnvelopes(
        peerId,
        session,
        step.requestedByPeerMsgIdHexes,
      );
    } else if (frame is WantFrame) {
      final doneStep = session.markLocalDone();
      await _sendSyncFrames(peerId, doneStep.outboundFrames);
    }

    if (step.inboundEnvelopeBytes != null) {
      await _handleInboundEnvelope(peerId, step.inboundEnvelopeBytes!);
    }

    if (step.ackFrame != null) {
      await _handleInboundAck(step.ackFrame!);
    }

    if (rateLimiter.isBlocked(peerId)) {
      _sessions.remove(peerId)?.abort('blocked');
      await transport.disconnectPeer(peerId);
    }
  }

  Future<void> _transmitRequestedEnvelopes(
    String peerId,
    SyncSession session,
    List<String> requestedHexes,
  ) async {
    final nowMs = clock.nowEpochMs();
    final candidates = <StoredRelayEnvelope>[];
    for (final msgIdHex in requestedHexes) {
      final stored = await relayStore.get(msgIdHex);
      if (stored == null || stored.expiresAtEpochMs <= nowMs) {
        continue;
      }
      if (!stored.isOwnMessage && stored.hopsLeft <= 0) {
        continue;
      }
      candidates.add(stored);
    }

    final ordered = featureFlags.enableContactHistoryRouting
        ? contactHistoryRouter.selectOutboundBatch(
            candidates,
            peerId: peerId,
            maxBatchSize: ProtocolConstants.maxSyncBatchSize,
            nowEpochMs: nowMs,
          )
        : candidates;

    var sentInBatch = 0;
    var bytesSentInBatch = 0;

    for (final stored in ordered) {
      if (!_connectedPeers.contains(peerId) || session.isTerminal) {
        break;
      }

      var wireBytesToSend = stored.rawBytes;
      var isWaitPhaseDirect = false;

      if (featureFlags.enableSprayAndWait) {
        final isWaitPhase = stored.copiesLeft <= 1;
        final isReceiptBypass =
            sprayAndWaitPolicy.alwaysRelayReceipts &&
            stored.priority == RelayPriority.receipt;

        if (isWaitPhase && !isReceiptBypass) {
          // Wait phase: NEVER spawn new multi-hop relays. Send a final-hop
          // direct-delivery envelope (`hopsLeft = 1`) so if this peer IS the
          // recipient they still decrypt & deliver without announcing tags in
          // HELLO, while non-recipients decrement to 0 and do not store/relay.
          final decoded = decodeEnvelope(stored.rawBytes).valueOrNull;
          if (decoded == null || decoded.hopsLeft <= 0) {
            metrics.sprayAndWaitSkippedRelays++;
            continue;
          }
          wireBytesToSend = encodeEnvelope(decoded.withHopsLeft(1));
          isWaitPhaseDirect = true;
        }
      }

      final sendResult = await _sendSyncFrames(
        peerId,
        <SyncFrame>[EnvelopeFrame(wireBytesToSend)],
      );
      if (sendResult) {
        metrics.envelopesSent++;
        sentInBatch++;
        bytesSentInBatch += wireBytesToSend.length;
        if (isWaitPhaseDirect) {
          metrics.waitPhaseDirectDeliveries++;
        } else if (featureFlags.enableSprayAndWait && stored.copiesLeft > 1) {
          final split = sprayAndWaitPolicy.binarySplit(stored.copiesLeft);
          await relayStore.updateCopiesLeft(
            stored.msgIdHex,
            split.retainedCopies,
          );
        }
      }
    }

    if (sentInBatch > 0) {
      if (featureFlags.enableContactHistoryRouting) {
        contactHistoryRouter.recordEncounter(
          peerId,
          nowEpochMs: nowMs,
          envelopesExchanged: sentInBatch,
        );
      }
      await _recordPeerTraffic(
        peerId,
        nowEpochMs: nowMs,
        bytesSentDelta: bytesSentInBatch,
        envelopesRelayedDelta: sentInBatch,
      );
    }

    final doneStep = session.markLocalDone();
    await _sendSyncFrames(peerId, doneStep.outboundFrames);
  }

  Future<void> _handleInboundEnvelope(
    String peerId,
    Uint8List rawEnvelopeBytes,
  ) async {
    final decoded = decodeEnvelope(rawEnvelopeBytes);
    if (decoded case Err<Envelope, ProtocolFailure>(:final failure)) {
      metrics.envelopesRejected++;
      await _recordPeerMisbehavior(peerId, 30, reason: failure.code);
      return;
    }

    final envelope = decoded.valueOrNull!;
    final nowMs = clock.nowEpochMs();

    final validated = validateEnvelope(
      envelope,
      nowEpochMs: nowMs,
      blake2b256: crypto.blake2b256,
    );
    if (validated case Err<Envelope, ProtocolFailure>(:final failure)) {
      metrics.envelopesRejected++;
      await _recordPeerMisbehavior(peerId, 30, reason: failure.code);
      await _sendSyncFrames(
        peerId,
        <SyncFrame>[
          AckFrame(msgId: envelope.msgId, status: AckStatus.rejected),
        ],
      );
      return;
    }

    final msgIdHex = envelope.msgIdHex;
    if (await dedupStore.hasSeen(msgIdHex) ||
        await relayStore.contains(msgIdHex)) {
      metrics.duplicatesIgnored++;
      await _sendSyncFrames(
        peerId,
        <SyncFrame>[
          AckFrame(msgId: envelope.msgId, status: AckStatus.duplicate),
        ],
      );
      return;
    }

    metrics.envelopesReceived++;

    if (_matchesMyRecipientTag(envelope.recipientTag)) {
      final opened = await _tryOpenForMe(envelope);
      if (opened case Ok<InnerPlaintext, Failure>(:final value)) {
        await dedupStore.markSeen(msgIdHex, envelope.expiresAtMs);
        await _sendSyncFrames(
          peerId,
          <SyncFrame>[
            AckFrame(msgId: envelope.msgId, status: AckStatus.stored),
          ],
        );
        await _dispatchDeliveredPlaintext(envelope, value);
        return;
      } else {
        metrics.envelopesRejected++;
        await _recordPeerMisbehavior(
          peerId,
          40,
          reason: 'aead_or_sig_verification_failed',
        );
        await _sendSyncFrames(
          peerId,
          <SyncFrame>[
            AckFrame(msgId: envelope.msgId, status: AckStatus.rejected),
          ],
        );
        return;
      }
    }

    await dedupStore.markSeen(msgIdHex, envelope.expiresAtMs);
    if (envelope.hopsLeft > 0) {
      final forwarded = envelope.decrementHops();
      if (forwarded.hopsLeft > 0) {
        final rawForwarded = encodeEnvelope(forwarded);
        final stored = StoredRelayEnvelope(
          msgIdHex: msgIdHex,
          rawBytes: rawForwarded,
          expiresAtEpochMs: forwarded.expiresAtMs,
          hopsLeft: forwarded.hopsLeft,
          copiesLeft: featureFlags.enableSprayAndWait
              ? sprayAndWaitPolicy.initialCopiesForRelayedEnvelope(
                  hopsLeft: forwarded.hopsLeft,
                  maxHops: defaultMaxHops,
                )
              : 1,
          priority: RelayPriority.relay,
          firstSeenAtEpochMs: nowMs,
        );
        final putOk = await _putIntoRelayStore(stored);
        if (putOk) {
          metrics.envelopesStoredForRelay++;
        } else {
          metrics.storageFullRejections++;
        }
      }
    }

    await _sendSyncFrames(
      peerId,
      <SyncFrame>[AckFrame(msgId: envelope.msgId, status: AckStatus.stored)],
    );

    if (_connectedPeers.length > 1) {
      await syncConnectedPeers(excludePeerId: peerId);
    }
  }

  Future<void> _handleInboundAck(AckFrame ack) async {
    final msgIdHex = _bytesToHex(ack.msgId);
    if (ack.status == AckStatus.stored || ack.status == AckStatus.duplicate) {
      final store = relayStore;
      if (store is InMemoryRelayStore) {
        await store.markForwarded(msgIdHex);
      }
      final current = _outboxStatus[msgIdHex];
      if (current == MessageDeliveryStatus.queued) {
        _setOutboxStatus(msgIdHex, MessageDeliveryStatus.relayed);
      }
    }
  }

  Future<void> _dispatchDeliveredPlaintext(
    Envelope envelope,
    InnerPlaintext payload,
  ) async {
    switch (payload.messageType) {
      case InnerMessageType.textMessage:
        metrics.envelopesDelivered++;
        final known =
            isKnownContact == null ||
            await isKnownContact!(payload.senderEd25519PublicKey);
        final delivered = DeliveredMessage(
          msgIdHex: envelope.msgIdHex,
          senderEd25519PublicKey: payload.senderEd25519PublicKey,
          body: payload.bodyAsUtf8,
          createdAtMs: envelope.createdAtMs,
          expiresAtMs: envelope.expiresAtMs,
          hopsLeft: envelope.hopsLeft,
          isKnownContact: known,
          replyToMsgId: payload.replyToMsgId,
        );
        if (!_deliveredController.isClosed) {
          _deliveredController.add(delivered);
        }

        if (resolveReceiptTarget != null) {
          final targetX25519 = await resolveReceiptTarget!(
            payload.senderEd25519PublicKey,
          );
          if (targetX25519 != null) {
            final receiptRes = await _sealAndQueue(
              recipientX25519PublicKey: targetX25519,
              messageType: InnerMessageType.deliveryReceipt,
              body: envelope.msgId,
              ttlMs: ProtocolConstants.receiptDefaultTtlMs,
              maxHops: defaultMaxHops,
              priority: RelayPriority.receipt,
              isOwnMessage: false,
            );
            if (receiptRes.isOk) {
              metrics.receiptsSent++;
            }
          }
        }

      case InnerMessageType.deliveryReceipt:
        if (payload.body.length != ProtocolConstants.msgIdBytes) {
          return;
        }
        final ackedHex = _bytesToHex(payload.body);
        metrics.receiptsReceived++;
        _setOutboxStatus(ackedHex, MessageDeliveryStatus.delivered);
        await relayStore.remove(ackedHex);
        if (!_receiptController.isClosed) {
          _receiptController.add(
            VerifiedDeliveryReceipt(
              receiptMsgIdHex: envelope.msgIdHex,
              ackedMsgIdHex: ackedHex,
              senderEd25519PublicKey: payload.senderEd25519PublicKey,
              receivedAtEpochMs: clock.nowEpochMs(),
            ),
          );
        }
    }
  }

  Future<Result<Envelope, Failure>> _sealAndQueue({
    required Uint8List recipientX25519PublicKey,
    required InnerMessageType messageType,
    required Uint8List body,
    required int ttlMs,
    required int maxHops,
    required RelayPriority priority,
    required bool isOwnMessage,
    Uint8List? replyToMsgId,
  }) async {
    final createdAtMs = clock.nowEpochMs();
    final clampedTtl = ttlMs.clamp(1000, ProtocolConstants.maxTtlMs);
    final expiresAtMs = createdAtMs + clampedTtl;
    final clampedHops = maxHops.clamp(1, ProtocolConstants.defaultMaxHops);

    final unsignedInner = InnerPlaintext(
      messageType: messageType,
      senderEd25519PublicKey: identity.signing.publicKey,
      senderSignature: Uint8List(ProtocolConstants.ed25519SignatureBytes),
      replyToMsgId: replyToMsgId,
      body: body,
    );
    final sigInput = computeSignatureInput(
      version: ProtocolConstants.protocolVersion,
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      recipientX25519PublicKey: recipientX25519PublicKey,
      payload: unsignedInner,
    );
    final sigRes = await crypto.sign(
      message: sigInput,
      privateKey: identity.signing.privateKey,
    );
    if (sigRes case Err<Uint8List, Failure>(:final failure)) {
      return Err<Envelope, Failure>(failure);
    }

    final signedInner = InnerPlaintext(
      messageType: messageType,
      senderEd25519PublicKey: identity.signing.publicKey,
      senderSignature: sigRes.valueOrNull!,
      replyToMsgId: replyToMsgId,
      body: body,
    );
    final innerEncoded = encodeInnerPlaintext(signedInner);
    if (innerEncoded case Err<Uint8List, ProtocolFailure>(:final failure)) {
      return Err<Envelope, Failure>(failure);
    }

    final dayNumber = createdAtMs ~/ Duration.millisecondsPerDay;
    final recipientTag = crypto.computeRecipientTag(
      recipientX25519PublicKey: recipientX25519PublicKey,
      dayNumber: dayNumber,
    );

    final ephRes = await crypto.generateEncryptionKeyPair();
    if (ephRes case Err<KeyPairBytes, Failure>(:final failure)) {
      return Err<Envelope, Failure>(failure);
    }
    final ephemeral = ephRes.valueOrNull!;

    final sharedRes = await crypto.deriveSharedKey(
      localPrivateKey: ephemeral.privateKey,
      remotePublicKey: recipientX25519PublicKey,
    );
    if (sharedRes case Err<Uint8List, Failure>(:final failure)) {
      return Err<Envelope, Failure>(failure);
    }
    final aeadKey = _deriveEnvelopeAeadKey(
      sharedSecret: sharedRes.valueOrNull!,
      ephemeralPublicKey: ephemeral.publicKey,
      recipientX25519PublicKey: recipientX25519PublicKey,
    );

    final nonce = crypto.randomBytes(ProtocolConstants.nonceBytes);
    final aad = computeEnvelopeAad(
      version: ProtocolConstants.protocolVersion,
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      recipientTag: recipientTag,
    );
    final encRes = await crypto.aeadEncrypt(
      key: aeadKey,
      nonce: nonce,
      plaintext: innerEncoded.valueOrNull!,
      associatedData: aad,
    );
    if (encRes case Err<AeadEncrypted, Failure>(:final failure)) {
      return Err<Envelope, Failure>(failure);
    }
    final ciphertext = encRes.valueOrNull!.ciphertext;

    final msgIdInput = computeMsgIdInput(
      version: ProtocolConstants.protocolVersion,
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      recipientTag: recipientTag,
      ephemeralPublicKey: ephemeral.publicKey,
      nonce: nonce,
      ciphertext: ciphertext,
    );
    final msgId = crypto.blake2b256(msgIdInput);

    final envelope = Envelope(
      msgId: msgId,
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      hopsLeft: clampedHops,
      recipientTag: recipientTag,
      ephemeralPublicKey: ephemeral.publicKey,
      nonce: nonce,
      ciphertext: ciphertext,
    );
    final rawBytes = encodeEnvelope(envelope);
    final stored = StoredRelayEnvelope(
      msgIdHex: envelope.msgIdHex,
      rawBytes: rawBytes,
      expiresAtEpochMs: expiresAtMs,
      hopsLeft: clampedHops,
      copiesLeft: featureFlags.enableSprayAndWait ? defaultSprayCopies : 1,
      priority: priority,
      firstSeenAtEpochMs: createdAtMs,
      isOwnMessage: isOwnMessage,
    );

    final putOk = await _putIntoRelayStore(stored);
    if (!putOk) {
      metrics.storageFullRejections++;
      if (isOwnMessage) {
        _setOutboxStatus(envelope.msgIdHex, MessageDeliveryStatus.failed);
      }
      return const Err<Envelope, Failure>(
        StorageFailure(
          code: 'RELAY_STORAGE_FULL',
          message: 'Relay storage cap reached.',
        ),
      );
    }
    await dedupStore.markSeen(envelope.msgIdHex, expiresAtMs);
    if (isOwnMessage) {
      _setOutboxStatus(envelope.msgIdHex, MessageDeliveryStatus.queued);
    }

    if (_connectedPeers.isNotEmpty) {
      await syncConnectedPeers();
    }

    return Ok<Envelope, Failure>(envelope);
  }

  bool _matchesMyRecipientTag(Uint8List tag) {
    final today = clock.currentDayNumber();
    for (final day in <int>[today - 1, today, today + 1]) {
      final expected = crypto.computeRecipientTag(
        recipientX25519PublicKey: identity.encryption.publicKey,
        dayNumber: day,
      );
      if (constantTimeEquals(tag, expected)) {
        return true;
      }
    }
    return false;
  }

  Future<Result<InnerPlaintext, Failure>> _tryOpenForMe(
    Envelope envelope,
  ) async {
    final sharedRes = await crypto.deriveSharedKey(
      localPrivateKey: identity.encryption.privateKey,
      remotePublicKey: envelope.ephemeralPublicKey,
    );
    if (sharedRes case Err<Uint8List, Failure>(:final failure)) {
      return Err<InnerPlaintext, Failure>(failure);
    }

    final aeadKey = _deriveEnvelopeAeadKey(
      sharedSecret: sharedRes.valueOrNull!,
      ephemeralPublicKey: envelope.ephemeralPublicKey,
      recipientX25519PublicKey: identity.encryption.publicKey,
    );

    final aad = computeEnvelopeAad(
      version: envelope.version,
      createdAtMs: envelope.createdAtMs,
      expiresAtMs: envelope.expiresAtMs,
      recipientTag: envelope.recipientTag,
    );
    final decRes = await crypto.aeadDecrypt(
      key: aeadKey,
      nonce: envelope.nonce,
      ciphertext: envelope.ciphertext,
      associatedData: aad,
    );
    if (decRes case Err<Uint8List, Failure>(:final failure)) {
      return Err<InnerPlaintext, Failure>(failure);
    }

    final innerRes = decodeInnerPlaintext(decRes.valueOrNull!);
    if (innerRes case Err<InnerPlaintext, ProtocolFailure>(:final failure)) {
      return Err<InnerPlaintext, Failure>(failure);
    }
    final inner = innerRes.valueOrNull!;

    final sigInput = computeSignatureInput(
      version: envelope.version,
      createdAtMs: envelope.createdAtMs,
      expiresAtMs: envelope.expiresAtMs,
      recipientX25519PublicKey: identity.encryption.publicKey,
      payload: inner,
    );
    final verifyRes = await crypto.verify(
      message: sigInput,
      signature: inner.senderSignature,
      publicKey: inner.senderEd25519PublicKey,
    );
    if (verifyRes case Err<bool, Failure>(:final failure)) {
      return Err<InnerPlaintext, Failure>(failure);
    }
    if (!(verifyRes.valueOrNull ?? false)) {
      return const Err<InnerPlaintext, Failure>(
        CryptoFailure(
          code: 'INVALID_SIGNATURE',
          message: 'Inner Ed25519 signature verification failed.',
        ),
      );
    }

    return Ok<InnerPlaintext, Failure>(inner);
  }

  Uint8List _deriveEnvelopeAeadKey({
    required Uint8List sharedSecret,
    required Uint8List ephemeralPublicKey,
    required Uint8List recipientX25519PublicKey,
  }) {
    final domain = ProtocolConstants.domainAead;
    final info =
        Uint8List(
            domain.length +
                ephemeralPublicKey.length +
                recipientX25519PublicKey.length,
          )
          ..setRange(0, domain.length, domain)
          ..setRange(
            domain.length,
            domain.length + ephemeralPublicKey.length,
            ephemeralPublicKey,
          )
          ..setRange(
            domain.length + ephemeralPublicKey.length,
            domain.length +
                ephemeralPublicKey.length +
                recipientX25519PublicKey.length,
            recipientX25519PublicKey,
          );
    return crypto.blake2b256(info, key: sharedSecret);
  }

  Future<bool> _sendSyncFrames(String peerId, List<SyncFrame> frames) async {
    var allOk = true;
    for (final frame in frames) {
      final encoded = encodeSyncFrame(frame);
      if (encoded case Ok<Uint8List, ProtocolFailure>(:final value)) {
        final sendRes = await transport.sendBytes(peerId, value);
        if (sendRes.isErr) {
          allOk = false;
        } else {
          metrics.totalWireBytesSent += value.length;
        }
      } else {
        allOk = false;
      }
    }
    return allOk;
  }

  Future<void> _recordPeerMisbehavior(
    String peerId,
    int penalty, {
    String? reason,
  }) async {
    rateLimiter.recordMisbehavior(peerId, penalty, reason: reason);
    final repo = peerStatsRepo;
    if (repo != null) {
      await repo.recordMisbehavior(
        peerId,
        delta: penalty,
        blockedUntilEpochMs: rateLimiter.blockedUntilEpochMs(peerId),
      );
    }
  }

  Future<void> _recordPeerTraffic(
    String peerId, {
    required int nowEpochMs,
    int bytesSentDelta = 0,
    int bytesReceivedDelta = 0,
    int envelopesRelayedDelta = 0,
  }) async {
    final repo = peerStatsRepo;
    if (repo == null) return;
    final existing = await repo.get(peerId);
    await repo.upsert(
      PeerStatRecord(
        ephemeralNodeId: peerId,
        lastSeenAtEpochMs: nowEpochMs,
        bytesSent: (existing?.bytesSent ?? 0) + bytesSentDelta,
        bytesReceived: (existing?.bytesReceived ?? 0) + bytesReceivedDelta,
        envelopesRelayed:
            (existing?.envelopesRelayed ?? 0) + envelopesRelayedDelta,
        misbehaviorScore: existing?.misbehaviorScore ?? 0,
        blockedUntilEpochMs: existing?.blockedUntilEpochMs,
      ),
    );
  }

  void _setOutboxStatus(String msgIdHex, MessageDeliveryStatus status) {
    if (_outboxStatus[msgIdHex] == status) return;
    _outboxStatus[msgIdHex] = status;
    if (!_statusController.isClosed) {
      _statusController.add((msgIdHex, status));
    }
  }

  Future<bool> _putIntoRelayStore(StoredRelayEnvelope stored) async {
    final store = relayStore;
    if (store is InMemoryRelayStore) {
      final res = await store.put(stored);
      return res.isOk;
    }
    await store.put(stored);
    return true;
  }

  static String _bytesToHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static Uint8List? _hexToBytes(String hex) {
    if (hex.length.isOdd) return null;
    final out = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      final byte = int.tryParse(hex.substring(i * 2, i * 2 + 2), radix: 16);
      if (byte == null) return null;
      out[i] = byte;
    }
    return out;
  }
}
