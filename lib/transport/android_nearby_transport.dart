import 'dart:async';

import 'package:flutter/services.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';
import 'package:meshtalk/core/utils/result.dart';

/// Platform channel constants shared with Android Kotlin `MainActivity.kt`.
abstract final class MeshTransportChannels {
  static const String methodChannelName = 'dev.taezeem14.meshtalk/transport';
  static const String eventChannelName =
      'dev.taezeem14.meshtalk/transport_events';

  /// Maximum framed payload bytes accepted by the native bridge (`16 KiB`
  /// envelope + framing headroom).
  static const int maxFramedPayloadBytes =
      ProtocolConstants.maxEnvelopeBytes + 128;
}

/// Production Android [MeshTransport] communicating with `NearbyBridge.kt` and
/// `MeshForegroundService.kt` via Flutter platform channels.
final class AndroidNearbyTransport implements MeshTransport {
  AndroidNearbyTransport({
    required this.localEndpointId,
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
    MeshClock? clock,
    RedactedLogger? logger,
  }) : _methodChannel =
           methodChannel ??
           const MethodChannel(MeshTransportChannels.methodChannelName),
       _eventChannel =
           eventChannel ??
           const EventChannel(MeshTransportChannels.eventChannelName),
       _clock = clock ?? const SystemMeshClock(),
       _logger = logger ?? RedactedLogger();

  @override
  final String localEndpointId;

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;
  final MeshClock _clock;
  final RedactedLogger _logger;

  final StreamController<TransportEvent> _events =
      StreamController<TransportEvent>.broadcast();

  StreamSubscription<dynamic>? _nativeEventSub;
  TransportHealth _health = TransportHealth.stopped;
  PowerMode _powerMode = PowerMode.balanced;
  bool _disposed = false;

  @override
  Stream<TransportEvent> get events => _events.stream;

  @override
  TransportHealth get health => _health;

  PowerMode get powerMode => _powerMode;

  @override
  Future<Result<void, Failure>> start({required PowerMode powerMode}) async {
    if (_disposed) {
      return const Err<void, Failure>(
        TransportFailure(
          code: 'TRANSPORT_DISPOSED',
          message: 'Transport has already been disposed.',
        ),
      );
    }

    _powerMode = powerMode;
    _setHealth(TransportHealth.starting);
    _ensureEventSubscription();

    try {
      await _methodChannel.invokeMethod<bool>('start', <String, Object>{
        'powerMode': _powerModeWireName(powerMode),
        'localEndpointName': localEndpointId,
      });
      _setHealth(TransportHealth.running);
      return const Ok<void, Failure>(null);
    } on PlatformException catch (e) {
      final mappedHealth = _healthForErrorCode(e.code);
      _setHealth(mappedHealth, detail: e.message);
      return Err<void, Failure>(_failureFromPlatformException(e));
    } on MissingPluginException {
      _setHealth(TransportHealth.error, detail: 'Android plugin unavailable.');
      return const Err<void, Failure>(
        TransportFailure(
          code: 'UNSUPPORTED_PLATFORM',
          message: 'Nearby Connections transport is only available on Android.',
        ),
      );
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    try {
      await _methodChannel.invokeMethod<void>('stop');
    } on PlatformException catch (e) {
      _logger.warning('Transport', 'stop() error: ${e.code}');
    } on MissingPluginException {
      // Ignore on non-Android host environments.
    } finally {
      await _nativeEventSub?.cancel();
      _nativeEventSub = null;
      _setHealth(TransportHealth.stopped);
    }
  }

  @override
  Future<Result<void, Failure>> setPowerMode(PowerMode mode) async {
    if (_disposed) {
      return const Err<void, Failure>(
        TransportFailure(
          code: 'TRANSPORT_DISPOSED',
          message: 'Transport has already been disposed.',
        ),
      );
    }
    _powerMode = mode;
    try {
      await _methodChannel.invokeMethod<bool>('setPowerMode', <String, Object>{
        'powerMode': _powerModeWireName(mode),
      });
      return const Ok<void, Failure>(null);
    } on PlatformException catch (e) {
      return Err<void, Failure>(_failureFromPlatformException(e));
    } on MissingPluginException {
      return const Err<void, Failure>(
        TransportFailure(
          code: 'UNSUPPORTED_PLATFORM',
          message: 'Nearby Connections transport is only available on Android.',
        ),
      );
    }
  }

  @override
  Future<Result<void, Failure>> sendBytes(
    String peerId,
    Uint8List payload,
  ) async {
    if (_disposed || _health != TransportHealth.running) {
      return const Err<void, Failure>(
        TransportFailure(
          code: 'TRANSPORT_NOT_RUNNING',
          message: 'Cannot send payload while transport is not running.',
        ),
      );
    }
    if (payload.isEmpty ||
        payload.length > MeshTransportChannels.maxFramedPayloadBytes) {
      return Err<void, Failure>(
        TransportFailure(
          code: 'PAYLOAD_TOO_LARGE',
          message:
              'Payload size ${payload.length}B outside allowed bounds '
              '(1..${MeshTransportChannels.maxFramedPayloadBytes}B).',
        ),
      );
    }
    try {
      await _methodChannel.invokeMethod<bool>('sendBytes', <String, Object>{
        'peerId': peerId,
        'payload': payload,
      });
      return const Ok<void, Failure>(null);
    } on PlatformException catch (e) {
      return Err<void, Failure>(_failureFromPlatformException(e));
    } on MissingPluginException {
      return const Err<void, Failure>(
        TransportFailure(
          code: 'UNSUPPORTED_PLATFORM',
          message: 'Nearby Connections transport is only available on Android.',
        ),
      );
    }
  }

  /// Requests the native Nearby bridge to refresh discovery and retry
  /// connecting to any discovered-but-unconnected peers.
  Future<Result<void, Failure>> forceRediscover() async {
    if (_disposed) {
      return const Err<void, Failure>(
        TransportFailure(
          code: 'TRANSPORT_DISPOSED',
          message: 'Transport has already been disposed.',
        ),
      );
    }
    try {
      await _methodChannel.invokeMethod<bool>('forceRediscover');
      return const Ok<void, Failure>(null);
    } on PlatformException catch (e) {
      return Err<void, Failure>(_failureFromPlatformException(e));
    } on MissingPluginException {
      return const Ok<void, Failure>(null);
    }
  }

  @override
  Future<void> disconnectPeer(String peerId) async {
    if (_disposed) return;
    try {
      await _methodChannel.invokeMethod<void>(
        'disconnectPeer',
        <String, Object>{'peerId': peerId},
      );
    } on PlatformException catch (e) {
      _logger.warning('Transport', 'disconnectPeer($peerId) error: ${e.code}');
    } on MissingPluginException {
      // Ignore on non-Android host environments.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _events.close();
  }

  void _ensureEventSubscription() {
    if (_nativeEventSub != null) return;
    _nativeEventSub = _eventChannel.receiveBroadcastStream().listen(
      _handleNativeEvent,
      onError: (Object error) {
        _logger.warning('Transport', 'Native event stream error: $error');
        _setHealth(TransportHealth.error, detail: error.toString());
      },
    );
  }

  void _handleNativeEvent(dynamic raw) {
    if (_disposed || raw is! Map) return;
    final type = raw['type'] as String?;
    final tsMs = raw['timestampMs'] as int?;
    final timestamp = tsMs != null
        ? DateTime.fromMillisecondsSinceEpoch(tsMs, isUtc: true)
        : _clock.nowUtc();

    switch (type) {
      case 'peerDiscovered':
        final peerId = raw['peerId'] as String?;
        if (peerId != null && peerId.isNotEmpty) {
          _emit(
            PeerDiscovered(
              peerId: peerId,
              endpointName: raw['endpointName'] as String?,
              timestampUtc: timestamp,
            ),
          );
        }
      case 'peerLost':
        final peerId = raw['peerId'] as String?;
        if (peerId != null && peerId.isNotEmpty) {
          _emit(PeerLost(peerId: peerId, timestampUtc: timestamp));
        }
      case 'linkUp':
        final peerId = raw['peerId'] as String?;
        if (peerId != null && peerId.isNotEmpty) {
          _emit(LinkUp(peerId: peerId, timestampUtc: timestamp));
        }
      case 'linkDown':
        final peerId = raw['peerId'] as String?;
        if (peerId != null && peerId.isNotEmpty) {
          _emit(
            LinkDown(
              peerId: peerId,
              reason: raw['reason'] as String?,
              timestampUtc: timestamp,
            ),
          );
        }
      case 'bytesReceived':
        final peerId = raw['peerId'] as String?;
        final payload = raw['payload'];
        if (peerId != null &&
            peerId.isNotEmpty &&
            payload is Uint8List &&
            payload.isNotEmpty &&
            payload.length <= MeshTransportChannels.maxFramedPayloadBytes) {
          _emit(
            BytesReceived(
              peerId: peerId,
              payload: payload,
              timestampUtc: timestamp,
            ),
          );
        }
      case 'healthChanged':
        final healthName = raw['health'] as String?;
        final next = _parseHealth(healthName);
        if (next != null) {
          _setHealth(
            next,
            detail: raw['detail'] as String?,
            timestamp: timestamp,
          );
        }
      default:
        _logger.debug('Transport', 'Ignoring unknown native event type: $type');
    }
  }

  void _setHealth(
    TransportHealth next, {
    String? detail,
    DateTime? timestamp,
  }) {
    if (_health == next && detail == null) return;
    _health = next;
    _emit(
      HealthChanged(
        health: next,
        detail: detail,
        timestampUtc: timestamp ?? _clock.nowUtc(),
      ),
    );
  }

  void _emit(TransportEvent event) {
    if (!_disposed && !_events.isClosed) {
      _events.add(event);
    }
  }

  static String _powerModeWireName(PowerMode mode) => switch (mode) {
    PowerMode.low => 'low',
    PowerMode.balanced => 'balanced',
    PowerMode.maxReach => 'maxReach',
  };

  static TransportHealth? _parseHealth(String? raw) => switch (raw) {
    'stopped' => TransportHealth.stopped,
    'starting' => TransportHealth.starting,
    'running' => TransportHealth.running,
    'playServicesMissing' => TransportHealth.playServicesMissing,
    'permissionDenied' => TransportHealth.permissionDenied,
    'bluetoothOff' => TransportHealth.bluetoothOff,
    'error' => TransportHealth.error,
    _ => null,
  };

  static TransportHealth _healthForErrorCode(String code) => switch (code) {
    'PLAY_SERVICES_MISSING' => TransportHealth.playServicesMissing,
    'PERMISSION_DENIED' => TransportHealth.permissionDenied,
    'BLUETOOTH_OFF' => TransportHealth.bluetoothOff,
    _ => TransportHealth.error,
  };

  static Failure _failureFromPlatformException(PlatformException e) {
    if (e.code == 'PERMISSION_DENIED') {
      return PermissionFailure(
        code: e.code,
        message: e.message ?? 'Required nearby/Bluetooth permissions denied.',
      );
    }
    return TransportFailure(
      code: e.code,
      message: e.message ?? 'Android Nearby Connections transport error.',
    );
  }
}
