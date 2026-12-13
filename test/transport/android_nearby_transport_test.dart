import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/transport/transport.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel(MeshTransportChannels.methodChannelName);
  const eventChannel = EventChannel(MeshTransportChannels.eventChannelName);

  late List<MethodCall> recordedCalls;
  late ManualMeshClock clock;
  late AndroidNearbyTransport transport;

  Future<void> emitNativeEvent(Map<String, Object?> event) async {
    final encoded = const StandardMethodCodec().encodeSuccessEnvelope(event);
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          MeshTransportChannels.eventChannelName,
          encoded,
          (_) {},
        );
  }

  setUp(() {
    recordedCalls = <MethodCall>[];
    clock = ManualMeshClock(DateTime.utc(2026, 6, 15, 12));

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(methodChannel, (call) async {
        recordedCalls.add(call);
        switch (call.method) {
          case 'start':
          case 'setPowerMode':
          case 'forceRediscover':
          case 'sendBytes':
          case 'setAutoStartOnBoot':
          case 'openBatteryOptimizationSettings':
          case 'openAppSettings':
            return true;
          case 'stop':
          case 'disconnectPeer':
            return null;
          case 'checkPermissions':
            return <String, Object>{
              'granted': true,
              'missing': <String>[],
              'permanentlyDenied': <String>[],
              'sdkInt': 35,
            };
          case 'requestPermissions':
            return <String, Object>{
              'granted': false,
              'missing': <String>['android.permission.BLUETOOTH_SCAN'],
              'permanentlyDenied': <String>[],
              'sdkInt': 35,
            };
          case 'checkPlayServices':
            return <String, Object>{
              'available': true,
              'statusCode': 0,
              'statusMessage': 'SUCCESS',
            };
          default:
            return null;
        }
      })
      ..setMockMethodCallHandler(
        const MethodChannel(MeshTransportChannels.eventChannelName),
        (call) async => null,
      );

    transport = AndroidNearbyTransport(
      localEndpointId: 'mesh-node-01',
      methodChannel: methodChannel,
      eventChannel: eventChannel,
      clock: clock,
    );
  });

  tearDown(() async {
    await transport.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(methodChannel, null)
      ..setMockMethodCallHandler(
        const MethodChannel(MeshTransportChannels.eventChannelName),
        null,
      );
  });

  group('AndroidNearbyTransport', () {
    test('start, setPowerMode, sendBytes, disconnectPeer, and stop', () async {
      final startRes = await transport.start(powerMode: PowerMode.balanced);
      expect(startRes.isOk, isTrue);
      expect(transport.health, TransportHealth.running);
      expect(transport.powerMode, PowerMode.balanced);

      final pmRes = await transport.setPowerMode(PowerMode.maxReach);
      expect(pmRes.isOk, isTrue);
      expect(transport.powerMode, PowerMode.maxReach);

      final scanRes = await transport.forceRediscover();
      expect(scanRes.isOk, isTrue);

      final payload = Uint8List.fromList(<int>[0x10, 0x01, 0x02, 0x03]);
      final sendRes = await transport.sendBytes('peer-9', payload);
      expect(sendRes.isOk, isTrue);

      await transport.disconnectPeer('peer-9');
      await transport.stop();
      expect(transport.health, TransportHealth.stopped);

      expect(
        recordedCalls.map((c) => c.method).toList(),
        <String>[
          'start',
          'setPowerMode',
          'forceRediscover',
          'sendBytes',
          'disconnectPeer',
          'stop',
        ],
      );
    });

    test(
      'rejects empty or oversized payloads before invoking native code',
      () async {
        await transport.start(powerMode: PowerMode.balanced);
        recordedCalls.clear();

        final emptyRes = await transport.sendBytes('p1', Uint8List(0));
        expect(emptyRes.isErr, isTrue);
        expect(emptyRes.failureOrNull!.code, 'PAYLOAD_TOO_LARGE');

        final hugeRes = await transport.sendBytes(
          'p1',
          Uint8List(MeshTransportChannels.maxFramedPayloadBytes + 1),
        );
        expect(hugeRes.isErr, isTrue);
        expect(hugeRes.failureOrNull!.code, 'PAYLOAD_TOO_LARGE');
        expect(recordedCalls, isEmpty);
      },
    );

    test(
      'maps PLAY_SERVICES_MISSING, PERMISSION_DENIED, and BLUETOOTH_OFF',
      () async {
        for (final (code, expectedHealth, expectPermFailure)
            in <(String, TransportHealth, bool)>[
              (
                'PLAY_SERVICES_MISSING',
                TransportHealth.playServicesMissing,
                false,
              ),
              ('PERMISSION_DENIED', TransportHealth.permissionDenied, true),
              ('BLUETOOTH_OFF', TransportHealth.bluetoothOff, false),
            ]) {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(methodChannel, (call) async {
                throw PlatformException(code: code, message: 'msg-$code');
              });

          final res = await transport.start(powerMode: PowerMode.low);
          expect(res.isErr, isTrue);
          expect(transport.health, expectedHealth);
          if (expectPermFailure) {
            expect(res.failureOrNull, isA<PermissionFailure>());
          } else {
            expect(res.failureOrNull, isA<TransportFailure>());
          }
        }
      },
    );

    test('translates all 6 native EventChannel events cleanly', () async {
      final events = <TransportEvent>[];
      final sub = transport.events.listen(events.add);
      addTearDown(sub.cancel);

      await transport.start(powerMode: PowerMode.balanced);
      events.clear();

      final ts = DateTime.utc(2026, 6, 15, 13).millisecondsSinceEpoch;
      await emitNativeEvent(<String, Object?>{
        'type': 'peerDiscovered',
        'peerId': 'ep-1',
        'endpointName': 'PhoneB',
        'timestampMs': ts,
      });
      await emitNativeEvent(<String, Object?>{
        'type': 'linkUp',
        'peerId': 'ep-1',
        'timestampMs': ts,
      });
      await emitNativeEvent(<String, Object?>{
        'type': 'bytesReceived',
        'peerId': 'ep-1',
        'payload': Uint8List.fromList(<int>[1, 2, 3]),
        'timestampMs': ts,
      });
      await emitNativeEvent(<String, Object?>{
        'type': 'linkDown',
        'peerId': 'ep-1',
        'reason': 'out_of_range',
        'timestampMs': ts,
      });
      await emitNativeEvent(<String, Object?>{
        'type': 'peerLost',
        'peerId': 'ep-1',
        'timestampMs': ts,
      });
      await emitNativeEvent(<String, Object?>{
        'type': 'healthChanged',
        'health': 'bluetoothOff',
        'detail': 'Adapter turned off',
        'timestampMs': ts,
      });
      await Future<void>.delayed(Duration.zero);

      expect(events.whereType<PeerDiscovered>(), hasLength(1));
      expect(events.whereType<LinkUp>(), hasLength(1));
      expect(events.whereType<BytesReceived>(), hasLength(1));
      expect(events.whereType<LinkDown>(), hasLength(1));
      expect(events.whereType<PeerLost>(), hasLength(1));
      expect(transport.health, TransportHealth.bluetoothOff);
    });
  });

  group('AndroidPermissionBridge & AlternativeTransportStub', () {
    test(
      'checks permissions, requests permissions, Play Services, and settings',
      () async {
        final bridge = AndroidPermissionBridge(methodChannel: methodChannel);

        final check = await bridge.checkPermissions();
        expect(check.isOk, isTrue);
        expect(check.valueOrNull!.granted, isTrue);
        expect(check.valueOrNull!.sdkInt, 35);

        final req = await bridge.requestPermissions();
        expect(req.isOk, isTrue);
        expect(req.valueOrNull!.granted, isFalse);
        expect(
          req.valueOrNull!.missingPermissions,
          contains('android.permission.BLUETOOTH_SCAN'),
        );

        final gms = await bridge.checkPlayServices();
        expect(gms.isOk, isTrue);
        expect(gms.valueOrNull!.available, isTrue);

        expect(await bridge.setAutoStartOnBoot(enabled: true), isTrue);
        expect(await bridge.openBatteryOptimizationSettings(), isTrue);
        expect(await bridge.openAppSettings(), isTrue);
      },
    );

    test(
      'AlternativeTransportStub fails cleanly with roadmap error code',
      () async {
        final stub = AlternativeTransportStub(localEndpointId: 'stub-1');
        addTearDown(stub.dispose);

        final startRes = await stub.start(powerMode: PowerMode.balanced);
        expect(startRes.isErr, isTrue);
        expect(
          startRes.failureOrNull!.code,
          'ALTERNATIVE_TRANSPORT_UNAVAILABLE',
        );
        expect((await stub.setPowerMode(PowerMode.low)).isErr, isTrue);
        expect((await stub.sendBytes('p', Uint8List(4))).isErr, isTrue);
        await stub.stop();
      },
    );
  });
}
