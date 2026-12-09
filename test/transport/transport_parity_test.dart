import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/transport/transport.dart';

/// Parity test suite verifying that [TransportFake] (`InMemoryMeshTransport`)
/// and [AndroidNearbyTransport] uphold identical lifecycle, health, and
/// error-handling contracts.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('dev.taezeem14.meshtalk/parity_test');
  const eventChannel = EventChannel(
    'dev.taezeem14.meshtalk/parity_test_events',
  );

  void runContractSuite(
    String label, {
    required Future<MeshTransport> Function(ManualMeshClock clock) create,
    required Future<void> Function(MeshTransport t, String peerId) connectPeer,
    required Future<void> Function(MeshTransport t) cleanup,
  }) {
    group('MeshTransport parity contract — $label', () {
      late ManualMeshClock clock;
      late MeshTransport transport;

      setUp(() async {
        clock = ManualMeshClock(DateTime.utc(2026, 6, 15, 12));
        transport = await create(clock);
      });

      tearDown(() async {
        await cleanup(transport);
      });

      test(
        'starts stopped, transitions to running, and stops cleanly',
        () async {
          expect(transport.health, TransportHealth.stopped);
          expect(
            (await transport.start(powerMode: PowerMode.balanced)).isOk,
            isTrue,
          );
          expect(transport.health, TransportHealth.running);

          expect((await transport.setPowerMode(PowerMode.low)).isOk, isTrue);
          await transport.stop();
          expect(transport.health, TransportHealth.stopped);
        },
      );

      test(
        'rejects sendBytes while stopped and succeeds when connected',
        () async {
          final stoppedSend = await transport.sendBytes(
            'peer-1',
            Uint8List.fromList(<int>[1, 2, 3]),
          );
          expect(stoppedSend.isErr, isTrue);

          await transport.start(powerMode: PowerMode.balanced);
          await connectPeer(transport, 'peer-1');

          final okSend = await transport.sendBytes(
            'peer-1',
            Uint8List.fromList(<int>[1, 2, 3]),
          );
          expect(okSend.isOk, isTrue);
        },
      );

      test('rejects start and setPowerMode after dispose', () async {
        await transport.dispose();
        expect(
          (await transport.start(powerMode: PowerMode.balanced)).isErr,
          isTrue,
        );
        expect(
          (await transport.setPowerMode(PowerMode.maxReach)).isErr,
          isTrue,
        );
      });
    });
  }

  // 1. InMemoryMeshTransport (TransportFake)
  runContractSuite(
    'TransportFake',
    create: (clock) async {
      final peer = TransportFake(localEndpointId: 'peer-1', clock: clock);
      await peer.start(powerMode: PowerMode.balanced);
      return TransportFake(
        localEndpointId: 'local',
        clock: clock,
        onSend: (_, _, _) async => const Ok<void, Failure>(null),
      );
    },
    connectPeer: (t, peerId) async {
      (t as TransportFake).injectLinkUp(peerId);
    },
    cleanup: (t) => t.dispose(),
  );

  // 2. AndroidNearbyTransport (mocked platform channel)
  runContractSuite(
    'AndroidNearbyTransport',
    create: (clock) async {
      final connected = <String>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(methodChannel, (call) async {
          switch (call.method) {
            case 'start':
            case 'setPowerMode':
              return true;
            case 'sendBytes':
              final args = call.arguments as Map<Object?, Object?>;
              final peerId = args['peerId'] as String?;
              if (!connected.contains(peerId)) {
                throw PlatformException(
                  code: 'PEER_NOT_CONNECTED',
                  message: 'Not connected',
                );
              }
              return true;
            case 'connectTestPeer':
              connected.add(call.arguments as String);
              return true;
            default:
              return null;
          }
        })
        ..setMockMethodCallHandler(
          const MethodChannel('dev.taezeem14.meshtalk/parity_test_events'),
          (call) async => null,
        );

      return AndroidNearbyTransport(
        localEndpointId: 'local',
        methodChannel: methodChannel,
        eventChannel: eventChannel,
        clock: clock,
      );
    },
    connectPeer: (t, peerId) async {
      await methodChannel.invokeMethod<void>('connectTestPeer', peerId);
    },
    cleanup: (t) async {
      await t.dispose();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(methodChannel, null)
        ..setMockMethodCallHandler(
          const MethodChannel('dev.taezeem14.meshtalk/parity_test_events'),
          null,
        );
    },
  );
}
