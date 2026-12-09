import 'dart:async';
import 'dart:typed_data';

import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/result.dart';

/// Callback invoked by [InMemoryMeshTransport] when a node transmits a frame.
typedef InMemorySendHook =
    Future<Result<void, Failure>> Function(
      String fromPeerId,
      String toPeerId,
      Uint8List payload,
    );

/// Pure-Dart in-memory [MeshTransport] implementation used by unit tests,
/// integration tests, and the mesh simulator.
final class InMemoryMeshTransport implements MeshTransport {
  InMemoryMeshTransport({
    required this.localEndpointId,
    MeshClock? clock,
    InMemorySendHook? onSend,
  }) : _clock = clock ?? const SystemMeshClock(),
       sendHook = onSend;

  @override
  final String localEndpointId;

  final MeshClock _clock;

  /// Hook invoked whenever this node transmits a frame.
  InMemorySendHook? sendHook;

  final StreamController<TransportEvent> _events =
      StreamController<TransportEvent>.broadcast();

  final Set<String> _discoveredPeers = <String>{};
  final Set<String> _connectedPeers = <String>{};

  TransportHealth _health = TransportHealth.stopped;
  PowerMode _powerMode = PowerMode.balanced;
  bool _disposed = false;

  /// Direct peer-to-peer partner for simple 2-node tests without a broker.
  InMemoryMeshTransport? _directPartner;

  @override
  Stream<TransportEvent> get events => _events.stream;

  @override
  TransportHealth get health => _health;

  PowerMode get powerMode => _powerMode;

  Set<String> get discoveredPeers => Set<String>.unmodifiable(_discoveredPeers);

  Set<String> get connectedPeers => Set<String>.unmodifiable(_connectedPeers);

  /// Links two [InMemoryMeshTransport] instances directly for simple 2-node tests.
  static void pairDirectly(
    InMemoryMeshTransport a,
    InMemoryMeshTransport b,
  ) {
    a._directPartner = b;
    b._directPartner = a;
    a
      ..injectPeerDiscovered(b.localEndpointId)
      ..injectLinkUp(b.localEndpointId);
    b
      ..injectPeerDiscovered(a.localEndpointId)
      ..injectLinkUp(a.localEndpointId);
  }

  @override
  Future<Result<void, Failure>> start({required PowerMode powerMode}) async {
    if (_disposed) {
      return const Err<void, Failure>(
        TransportFailure(message: 'Transport has already been disposed.'),
      );
    }
    _powerMode = powerMode;
    _setHealth(TransportHealth.running);
    return const Ok<void, Failure>(null);
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    final peers = _connectedPeers.toList(growable: false);
    for (final peer in peers) {
      injectLinkDown(peer, reason: 'transport_stopped');
    }
    _discoveredPeers.clear();
    _setHealth(TransportHealth.stopped);
  }

  @override
  Future<Result<void, Failure>> setPowerMode(PowerMode mode) async {
    if (_disposed) {
      return const Err<void, Failure>(
        TransportFailure(message: 'Transport has already been disposed.'),
      );
    }
    _powerMode = mode;
    return const Ok<void, Failure>(null);
  }

  @override
  Future<Result<void, Failure>> sendBytes(
    String peerId,
    Uint8List payload,
  ) async {
    if (_disposed || _health != TransportHealth.running) {
      return const Err<void, Failure>(
        TransportFailure(
          message: 'Cannot send bytes while transport is not running.',
          code: 'TRANSPORT_NOT_RUNNING',
        ),
      );
    }
    if (!_connectedPeers.contains(peerId)) {
      return Err<void, Failure>(
        TransportFailure(
          message: 'Peer $peerId is not connected.',
          code: 'PEER_NOT_CONNECTED',
        ),
      );
    }

    final copy = Uint8List.fromList(payload);
    final hook = sendHook;
    if (hook != null) {
      return hook(localEndpointId, peerId, copy);
    }

    final partner = _directPartner;
    if (partner != null && partner.localEndpointId == peerId) {
      partner.injectBytesReceived(localEndpointId, copy);
      return const Ok<void, Failure>(null);
    }

    return Err<void, Failure>(
      TransportFailure(
        message: 'No delivery route configured for peer $peerId.',
        code: 'NO_ROUTE',
      ),
    );
  }

  @override
  Future<void> disconnectPeer(String peerId) async {
    if (_connectedPeers.remove(peerId)) {
      _emit(
        LinkDown(
          peerId: peerId,
          timestampUtc: _clock.nowUtc(),
          reason: 'local_disconnect',
        ),
      );
      final partner = _directPartner;
      if (partner != null && partner.localEndpointId == peerId) {
        partner.injectLinkDown(localEndpointId, reason: 'remote_disconnect');
      }
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _events.close();
  }

  /// Injects a peer discovery event (used by tests and the mesh simulator).
  void injectPeerDiscovered(String peerId, {String? endpointName}) {
    if (_disposed) return;
    if (_discoveredPeers.add(peerId)) {
      _emit(
        PeerDiscovered(
          peerId: peerId,
          timestampUtc: _clock.nowUtc(),
          endpointName: endpointName,
        ),
      );
    }
  }

  /// Injects a peer lost event.
  void injectPeerLost(String peerId) {
    if (_disposed) return;
    if (_connectedPeers.contains(peerId)) {
      injectLinkDown(peerId, reason: 'peer_lost');
    }
    if (_discoveredPeers.remove(peerId)) {
      _emit(PeerLost(peerId: peerId, timestampUtc: _clock.nowUtc()));
    }
  }

  /// Injects a link-up event.
  void injectLinkUp(String peerId) {
    if (_disposed) return;
    _discoveredPeers.add(peerId);
    if (_connectedPeers.add(peerId)) {
      _emit(LinkUp(peerId: peerId, timestampUtc: _clock.nowUtc()));
    }
  }

  /// Injects a link-down event.
  void injectLinkDown(String peerId, {String? reason}) {
    if (_disposed) return;
    if (_connectedPeers.remove(peerId)) {
      _emit(
        LinkDown(
          peerId: peerId,
          timestampUtc: _clock.nowUtc(),
          reason: reason,
        ),
      );
    }
  }

  /// Injects inbound payload bytes from [peerId].
  void injectBytesReceived(String peerId, Uint8List payload) {
    if (_disposed || _health != TransportHealth.running) return;
    if (!_connectedPeers.contains(peerId)) return;
    _emit(
      BytesReceived(
        peerId: peerId,
        payload: Uint8List.fromList(payload),
        timestampUtc: _clock.nowUtc(),
      ),
    );
  }

  /// Simulates a transport health transition (e.g. Bluetooth turned off).
  void injectHealth(TransportHealth newHealth, {String? detail}) {
    if (_disposed) return;
    _setHealth(newHealth, detail: detail);
  }

  void _setHealth(TransportHealth next, {String? detail}) {
    if (_health == next) return;
    _health = next;
    _emit(
      HealthChanged(
        health: next,
        timestampUtc: _clock.nowUtc(),
        detail: detail,
      ),
    );
  }

  void _emit(TransportEvent event) {
    if (!_disposed && !_events.isClosed) {
      _events.add(event);
    }
  }
}
