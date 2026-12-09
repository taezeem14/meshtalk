import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meshtalk/app.dart';
import 'package:meshtalk/core/core.dart';
import 'package:meshtalk/data/data.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/transport/transport.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const clock = SystemMeshClock();
  final logger = RedactedLogger(clock: clock);
  final sodium = await loadNativeSodium();
  final crypto = SodiumCryptoService(sodium);
  final secureKeyStore = FlutterSecureKeyStore();

  final appDir = await getApplicationDocumentsDirectory();
  final dbFile = File(p.join(appDir.path, 'meshtalk_v1.sqlite'));
  final database = MeshDatabase.openFile(dbFile);

  final endpointBytes = crypto.randomBytes(6);
  final ephemeralEndpoint = endpointBytes
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();

  final transport = AndroidNearbyTransport(
    localEndpointId: 'MT-$ephemeralEndpoint',
    clock: clock,
    logger: logger,
  );
  final permissionBridge = AndroidPermissionBridge();
  final notifications = FlutterLocalNotificationService();

  final deps = MeshAppDependencies(
    crypto: crypto,
    secureKeyStore: secureKeyStore,
    transport: transport,
    permissionBridge: permissionBridge,
    identityRepo: DriftIdentityRepository(database),
    contactRepo: DriftContactRepository(database),
    messageRepo: DriftMessageRepository(database),
    relayStore: DriftRelayStore(database, clock: clock),
    dedupStore: DriftDedupStore(database),
    peerStatsRepo: DriftPeerStatsRepository(database),
    settingsRepo: DriftSettingsRepository(database),
    notifications: notifications,
    clock: clock,
    logger: logger,
    extraWipeHook: () async {
      await database.wipeAllTables();
    },
  );

  final controller = MeshAppController(deps);
  unawaited(controller.initialize());

  runApp(
    ProviderScope(
      overrides: [
        meshControllerProvider.overrideWithValue(controller),
      ],
      child: MeshTalkApp(controller: controller),
    ),
  );
}
