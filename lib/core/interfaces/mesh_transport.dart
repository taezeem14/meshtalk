import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meta/meta.dart';

const ListEquality<int> _payloadEquality = ListEquality<int>();

/// Duty-cycle / radio aggressiveness profile controlling battery vs. reach.
enum PowerMode {
  low,
  balanced,
  maxReach,
}

/// Health and lifecycle state of the underlying mesh transport.
enum TransportHealth {
  stopped,
  starting,
  running,
  playServicesMissing,
  permissionDenied,
  bluetoothOff,
  error,
}

/// Sealed event stream emitted by a [MeshTransport] implementation.
@immutable
sealed class TransportEvent {
  const TransportEvent({required this.timestampUtc});

  final DateTime timestampUtc;
}

/// Emitted when a nearby MeshTalk endpoint is discovered.
final class PeerDiscovered extends TransportEvent {
  const PeerDiscovered({
    required this.peerId,
    required super.timestampUtc,
    this.endpointName,
    this.rssi,
  });

  final String peerId;
  final String? endpointName;
  final int? rssi;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PeerDiscovered &&
        other.peerId == peerId &&
        other.endpointName == endpointName &&
        other.rssi == rssi &&
        other.timestampUtc == timestampUtc;
  }

  @override
  int get hashCode => Object.hash(peerId, endpointName, rssi, timestampUtc);

  @override
  String toString() =>
      'PeerDiscovered(peerId: $peerId, endpointName: $endpointName, '
      'rssi: $rssi, timestampUtc: $timestampUtc)';
}

/// Emitted when a previously discovered peer is no longer reachable.
final class PeerLost extends TransportEvent {
  const PeerLost({
    required this.peerId,
    required super.timestampUtc,
  });

  final String peerId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PeerLost &&
        other.peerId == peerId &&
        other.timestampUtc == timestampUtc;
  }

  @override
  int get hashCode => Object.hash(peerId, timestampUtc);

  @override
  String toString() => 'PeerLost(peerId: $peerId, timestampUtc: $timestampUtc)';
}

/// Emitted when a bidirectional link with [peerId] has been established.
final class LinkUp extends TransportEvent {
  const LinkUp({
    required this.peerId,
    required super.timestampUtc,
  });

  final String peerId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LinkUp &&
        other.peerId == peerId &&
        other.timestampUtc == timestampUtc;
  }

  @override
  int get hashCode => Object.hash(peerId, timestampUtc);

  @override
  String toString() => 'LinkUp(peerId: $peerId, timestampUtc: $timestampUtc)';
}

/// Emitted when an active link with [peerId] disconnects or drops.
final class LinkDown extends TransportEvent {
  const LinkDown({
    required this.peerId,
    required super.timestampUtc,
    this.reason,
  });

  final String peerId;
  final String? reason;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LinkDown &&
        other.peerId == peerId &&
        other.reason == reason &&
        other.timestampUtc == timestampUtc;
  }

  @override
  int get hashCode => Object.hash(peerId, reason, timestampUtc);

  @override
  String toString() =>
      'LinkDown(peerId: $peerId, reason: $reason, timestampUtc: $timestampUtc)';
}

/// Emitted when a complete byte frame arrives from a connected [peerId].
///
/// [toString] intentionally logs only payload length and never raw bytes.
final class BytesReceived extends TransportEvent {
  BytesReceived({
    required this.peerId,
    required Uint8List payload,
    required super.timestampUtc,
  }) : payload = Uint8List.fromList(payload);

  final String peerId;
  final Uint8List payload;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is BytesReceived &&
        other.peerId == peerId &&
        _payloadEquality.equals(other.payload, payload) &&
        other.timestampUtc == timestampUtc;
  }

  @override
  int get hashCode => Object.hash(
    peerId,
    _payloadEquality.hash(payload),
    timestampUtc,
  );

  @override
  String toString() =>
      'BytesReceived(peerId: $peerId, bytes: ${payload.length}, '
      'timestampUtc: $timestampUtc)';
}

/// Emitted whenever [MeshTransport.health] transitions to a new state.
final class HealthChanged extends TransportEvent {
  const HealthChanged({
    required this.health,
    required super.timestampUtc,
    this.detail,
  });

  final TransportHealth health;
  final String? detail;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is HealthChanged &&
        other.health == health &&
        other.detail == detail &&
        other.timestampUtc == timestampUtc;
  }

  @override
  int get hashCode => Object.hash(health, detail, timestampUtc);

  @override
  String toString() =>
      'HealthChanged(health: ${health.name}, detail: $detail, '
      'timestampUtc: $timestampUtc)';
}

/// Platform-independent mesh transport contract.
///
/// Implemented in production by Android Google Nearby Connections (Phase 3),
/// by future alternative transports (raw BLE / Wi-Fi Aware), and by in-memory
/// fakes for the deterministic network simulator.
abstract interface class MeshTransport {
  /// Broadcast stream of transport lifecycle, peer, and incoming byte events.
  Stream<TransportEvent> get events;

  /// Current health state of the transport.
  TransportHealth get health;

  /// Ephemeral local endpoint identifier advertised to nearby peers.
  String get localEndpointId;

  /// Starts advertising and discovery using the requested [powerMode].
  Future<Result<void, Failure>> start({required PowerMode powerMode});

  /// Stops advertising, discovery, and closes active links.
  Future<void> stop();

  /// Updates the active radio duty-cycle profile.
  Future<Result<void, Failure>> setPowerMode(PowerMode mode);

  /// Sends a single byte payload to a currently connected [peerId].
  Future<Result<void, Failure>> sendBytes(String peerId, Uint8List payload);

  /// Actively disconnects from [peerId] (e.g. on protocol violation or abuse).
  Future<void> disconnectPeer(String peerId);

  /// Releases all streams and native resources.
  Future<void> dispose();
}
