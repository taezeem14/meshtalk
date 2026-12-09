import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/routing/in_memory_dedup_store.dart';
import 'package:meshtalk/core/routing/mesh_router.dart';
import 'package:meshtalk/core/routing/rate_limiter.dart';
import 'package:meshtalk/core/routing/relay_queue.dart';
import 'package:meshtalk/core/routing/spray_and_wait.dart';
import 'package:meshtalk/core/sim/in_memory_transport.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/feature_flags.dart';
import 'package:meshtalk/core/utils/result.dart';

/// A simulated MeshTalk device node inside [FakeMeshNetwork].
final class SimulatedNode {
  SimulatedNode({
    required this.id,
    required this.identity,
    required this.transport,
    required this.relayStore,
    required this.dedupStore,
    required this.rateLimiter,
    required this.router,
  }) {
    _deliveredSub = router.deliveredMessages.listen((msg) {
      delivered.add(msg);
      deliveryTimesMs[msg.msgIdHex] = router.clock.nowEpochMs();
    });
    _receiptSub = router.deliveryReceipts.listen(receipts.add);
  }

  final String id;
  final IdentityKeyBundle identity;
  final InMemoryMeshTransport transport;
  final InMemoryRelayStore relayStore;
  final InMemoryDedupStore dedupStore;
  final PeerRateLimiter rateLimiter;
  final MeshRouter router;

  final List<DeliveredMessage> delivered = <DeliveredMessage>[];
  final List<VerifiedDeliveryReceipt> receipts = <VerifiedDeliveryReceipt>[];
  final Map<String, int> deliveryTimesMs = <String, int>{};

  late final StreamSubscription<DeliveredMessage> _deliveredSub;
  late final StreamSubscription<VerifiedDeliveryReceipt> _receiptSub;

  Future<void> dispose() async {
    await _deliveredSub.cancel();
    await _receiptSub.cancel();
    await router.dispose();
    await transport.dispose();
  }
}

/// Summary statistics from a multi-node simulation run.
final class SimulationStats {
  const SimulationStats({
    required this.nodeCount,
    required this.messagesSent,
    required this.messagesDelivered,
    required this.deliveryRatio,
    required this.averageLatencyMs,
    required this.maxLatencyMs,
    required this.totalFramesTransferred,
    required this.totalFramesDropped,
  });

  final int nodeCount;
  final int messagesSent;
  final int messagesDelivered;
  final double deliveryRatio;
  final double averageLatencyMs;
  final int maxLatencyMs;
  final int totalFramesTransferred;
  final int totalFramesDropped;

  @override
  String toString() =>
      'SimulationStats(nodes=$nodeCount, sent=$messagesSent, '
      'delivered=$messagesDelivered, '
      'ratio=${(deliveryRatio * 100).toStringAsFixed(1)}%, '
      'avgLatencyMs=${averageLatencyMs.toStringAsFixed(1)}, '
      'maxLatencyMs=$maxLatencyMs, frames=$totalFramesTransferred, '
      'dropped=$totalFramesDropped)';
}

/// Deterministic N-node in-memory mesh simulator with seeded randomness,
/// controllable contact topology, packet drop/latency injection, and
/// malicious-peer hooks (`docs/TESTING.md` & Section 11).
final class FakeMeshNetwork {
  FakeMeshNetwork({
    int seed = 42,
    ManualMeshClock? clock,
    this.packetLossRate = 0.0,
    this.linkLatency = Duration.zero,
    this.featureFlags = FeatureFlags.defaults,
    this.defaultSprayCopies = SprayAndWaitPolicy.defaultInitialCopies,
  }) : _random = math.Random(seed),
       _crypto = FakeCryptoService(seed: seed),
       clock = clock ?? ManualMeshClock(DateTime.utc(2026, 6, 15, 12));

  final math.Random _random;
  final FakeCryptoService _crypto;
  final ManualMeshClock clock;
  final double packetLossRate;
  final Duration linkLatency;
  final FeatureFlags featureFlags;
  final int defaultSprayCopies;

  final Map<String, SimulatedNode> _nodes = <String, SimulatedNode>{};
  final Set<String> _activeLinks = <String>{};
  final Map<String, Uint8List> _edToX25519 = <String, Uint8List>{};

  int _totalFramesTransferred = 0;
  int _totalFramesDropped = 0;

  List<SimulatedNode> get nodes =>
      List<SimulatedNode>.unmodifiable(_nodes.values);

  SimulatedNode node(String id) =>
      _nodes[id] ?? (throw ArgumentError('Unknown simulated node: $id'));

  int get totalFramesTransferred => _totalFramesTransferred;
  int get totalFramesDropped => _totalFramesDropped;

  /// Creates and starts a new [SimulatedNode] with optional custom storage cap
  /// or rate limiter settings.
  Future<SimulatedNode> addNode(
    String id, {
    int maxRelayBytes = InMemoryRelayStore.defaultMaxBytes,
    int maxRelayEnvelopes = InMemoryRelayStore.defaultMaxEnvelopes,
    bool sendReceipts = true,
    PeerRateLimiter? rateLimiter,
    PeerStatsRepository? peerStatsRepo,
  }) async {
    final idRes = await _crypto.generateIdentity();
    final identity = idRes.valueOrNull!;
    final edHex = _bytesToHex(identity.signing.publicKey);
    _edToX25519[edHex] = identity.encryption.publicKey;

    final transport = InMemoryMeshTransport(
      localEndpointId: id,
      clock: clock,
      onSend: _routeFrame,
    );
    final relayStore = InMemoryRelayStore(
      clock: clock,
      maxBytes: maxRelayBytes,
      maxEnvelopes: maxRelayEnvelopes,
    );
    final dedupStore = InMemoryDedupStore(clock: clock);
    final limiter = rateLimiter ?? PeerRateLimiter(clock: clock);

    final router = MeshRouter(
      identity: identity,
      transport: transport,
      crypto: _crypto,
      clock: clock,
      dedupStore: dedupStore,
      relayStore: relayStore,
      rateLimiter: limiter,
      featureFlags: featureFlags,
      peerStatsRepo: peerStatsRepo,
      defaultSprayCopies: defaultSprayCopies,
      isKnownContact: (edPub) => _edToX25519.containsKey(_bytesToHex(edPub)),
      resolveReceiptTarget: sendReceipts
          ? (edPub) => _edToX25519[_bytesToHex(edPub)]
          : null,
    );

    final simNode = SimulatedNode(
      id: id,
      identity: identity,
      transport: transport,
      relayStore: relayStore,
      dedupStore: dedupStore,
      rateLimiter: limiter,
      router: router,
    );
    _nodes[id] = simNode;
    await router.start();
    return simNode;
  }

  /// Brings up a bidirectional link between [idA] and [idB], immediately
  /// triggering their sync handshake.
  Future<void> connect(String idA, String idB) async {
    if (idA == idB) return;
    final key = _linkKey(idA, idB);
    if (!_activeLinks.add(key)) return;
    final a = node(idA);
    final b = node(idB);
    a.transport.injectLinkUp(idB);
    b.transport.injectLinkUp(idA);
    await settle();
  }

  /// Tears down the link between [idA] and [idB].
  Future<void> disconnect(String idA, String idB, {String? reason}) async {
    final key = _linkKey(idA, idB);
    if (!_activeLinks.remove(key)) return;
    final a = node(idA);
    final b = node(idB);
    a.transport.injectLinkDown(idB, reason: reason ?? 'out_of_range');
    b.transport.injectLinkDown(idA, reason: reason ?? 'out_of_range');
    await settle();
  }

  /// Disconnects all currently active links across the network.
  Future<void> disconnectAll() async {
    final links = _activeLinks.toList(growable: false);
    for (final key in links) {
      final parts = key.split('|');
      await disconnect(parts[0], parts[1]);
    }
  }

  /// Advances the shared deterministic clock by [duration] and purges expired
  /// envelopes on every node if [purgeExpired] is true.
  Future<void> advance(Duration duration, {bool purgeExpired = false}) async {
    clock.advance(duration);
    if (purgeExpired) {
      for (final n in _nodes.values) {
        await n.router.purgeExpired();
      }
    }
  }

  /// Sends a text message from [senderId] to [recipientId] and settles any
  /// currently connected links.
  Future<Result<Envelope, Failure>> sendText({
    required String senderId,
    required String recipientId,
    required String text,
    int? ttlMs,
    int? maxHops,
  }) async {
    final sender = node(senderId);
    final recipient = node(recipientId);
    final res = await sender.router.sendTextMessage(
      recipientX25519PublicKey: recipient.identity.encryption.publicKey,
      text: text,
      ttlMs: ttlMs,
      maxHops: maxHops,
    );
    await settle();
    return res;
  }

  /// Runs [rounds] of deterministic random mobility encounters where random
  /// pairs of nodes meet, sync, and part ways.
  Future<void> runRandomMobility({
    required int rounds,
    required int encountersPerRound,
    Duration roundStep = const Duration(minutes: 2),
  }) async {
    final ids = _nodes.keys.toList(growable: false);
    if (ids.length < 2) return;
    for (var r = 0; r < rounds; r++) {
      clock.advance(roundStep);
      final pairs = <(String, String)>[];
      for (var e = 0; e < encountersPerRound; e++) {
        final i = _random.nextInt(ids.length);
        var j = _random.nextInt(ids.length - 1);
        if (j >= i) j++;
        pairs.add((ids[i], ids[j]));
      }
      for (final (a, b) in pairs) {
        await connect(a, b);
      }
      await settle();
      for (final (a, b) in pairs) {
        await disconnect(a, b);
      }
    }
  }

  /// Drains all in-flight asynchronous router events across every node until
  /// the network reaches quiescence.
  Future<void> settle({int maxPasses = 12}) async {
    for (var pass = 0; pass < maxPasses; pass++) {
      final before = _totalFramesTransferred;
      for (final n in _nodes.values) {
        await n.router.drainEvents();
      }
      await Future<void>.delayed(Duration.zero);
      for (final n in _nodes.values) {
        await n.router.drainEvents();
      }
      if (_totalFramesTransferred == before && pass >= 1) {
        break;
      }
    }
  }

  /// Computes delivery ratio and latency statistics for a set of tracked
  /// `(msgIdHex, recipientId, sentAtMs)` probes.
  SimulationStats computeStats(
    List<(String msgIdHex, String recipientId, int sentAtMs)> probes,
  ) {
    var deliveredCount = 0;
    var totalLatencyMs = 0;
    var maxLatencyMs = 0;
    for (final (msgIdHex, recipientId, sentAtMs) in probes) {
      final deliveredAt = node(recipientId).deliveryTimesMs[msgIdHex];
      if (deliveredAt != null) {
        deliveredCount++;
        final latency = (deliveredAt - sentAtMs).clamp(0, 1 << 50);
        totalLatencyMs += latency;
        if (latency > maxLatencyMs) {
          maxLatencyMs = latency;
        }
      }
    }
    return SimulationStats(
      nodeCount: _nodes.length,
      messagesSent: probes.length,
      messagesDelivered: deliveredCount,
      deliveryRatio: probes.isEmpty ? 1.0 : deliveredCount / probes.length,
      averageLatencyMs: deliveredCount == 0
          ? 0.0
          : totalLatencyMs / deliveredCount,
      maxLatencyMs: maxLatencyMs,
      totalFramesTransferred: _totalFramesTransferred,
      totalFramesDropped: _totalFramesDropped,
    );
  }

  /// Disposes every node in the network.
  Future<void> dispose() async {
    for (final n in _nodes.values) {
      await n.dispose();
    }
    _nodes.clear();
    _activeLinks.clear();
  }

  Future<Result<void, Failure>> _routeFrame(
    String fromId,
    String toId,
    Uint8List payload,
  ) async {
    if (!_activeLinks.contains(_linkKey(fromId, toId))) {
      return Err<void, Failure>(
        TransportFailure(
          message: 'Link $fromId<->$toId is down.',
          code: 'LINK_DOWN',
        ),
      );
    }
    if (packetLossRate > 0 && _random.nextDouble() < packetLossRate) {
      _totalFramesDropped++;
      return const Err<void, Failure>(
        TransportFailure(
          message: 'Simulated packet drop.',
          code: 'SIMULATED_DROP',
        ),
      );
    }
    if (linkLatency > Duration.zero) {
      clock.advance(linkLatency);
    }
    _totalFramesTransferred++;
    node(toId).transport.injectBytesReceived(fromId, payload);
    return const Ok<void, Failure>(null);
  }

  static String _linkKey(String a, String b) =>
      a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  static String _bytesToHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
