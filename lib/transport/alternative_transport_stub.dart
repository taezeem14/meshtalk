import 'dart:async';
import 'dart:typed_data';

import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/utils/result.dart';

/// Feature-flagged placeholder seam for future non-Play-Services transports
/// (raw BLE GATT, Wi-Fi Direct, Wi-Fi Aware / NAN) tracked in GitHub issue #9.
///
/// Only instantiated when `FeatureFlags.enableAlternativeTransports` is true.
final class AlternativeTransportStub implements MeshTransport {
  AlternativeTransportStub({required this.localEndpointId});

  @override
  final String localEndpointId;

  final StreamController<TransportEvent> _events =
      StreamController<TransportEvent>.broadcast();

  @override
  Stream<TransportEvent> get events => _events.stream;

  @override
  TransportHealth get health => TransportHealth.stopped;

  @override
  Future<Result<void, Failure>> start({required PowerMode powerMode}) async {
    return const Err<void, Failure>(
      TransportFailure(
        code: 'ALTERNATIVE_TRANSPORT_UNAVAILABLE',
        message:
            'Alternative transports (raw BLE / Wi-Fi Direct / Wi-Fi Aware) are '
            'planned for v1.1 (GitHub issue #9).',
      ),
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<Result<void, Failure>> setPowerMode(PowerMode mode) async {
    return const Err<void, Failure>(
      TransportFailure(
        code: 'ALTERNATIVE_TRANSPORT_UNAVAILABLE',
        message: 'Alternative transports are not yet implemented.',
      ),
    );
  }

  @override
  Future<Result<void, Failure>> sendBytes(
    String peerId,
    Uint8List payload,
  ) async {
    return const Err<void, Failure>(
      TransportFailure(
        code: 'ALTERNATIVE_TRANSPORT_UNAVAILABLE',
        message: 'Alternative transports are not yet implemented.',
      ),
    );
  }

  @override
  Future<void> disconnectPeer(String peerId) async {}

  @override
  Future<void> dispose() async {
    await _events.close();
  }
}
