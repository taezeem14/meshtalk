import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/app.dart';
import 'package:meshtalk/core/core.dart';
import 'package:meshtalk/data/data.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/features/security/app_lock_screen.dart';
import 'package:meshtalk/features/security/security_screen.dart';
import 'package:meshtalk/transport/transport.dart';

Future<MeshAppController> _makeController({
  required FakeAppLockService lockService,
  String? localeCode,
  bool appLockEnabled = false,
}) async {
  final clock = ManualMeshClock(DateTime.utc(2026, 7, 1, 12));
  final settingsRepo = InMemorySettingsRepository();
  final deps = MeshAppDependencies(
    crypto: FakeCryptoService(seed: 4242),
    secureKeyStore: InMemorySecureKeyStore(),
    transport: TransportFake(localEndpointId: 'PhoneLock', clock: clock),
    permissionBridge: AndroidPermissionBridge(),
    identityRepo: InMemoryIdentityRepository(),
    contactRepo: InMemoryContactRepository(),
    messageRepo: InMemoryMessageRepository(),
    relayStore: InMemoryRelayStore(clock: clock),
    dedupStore: InMemoryDedupStore(clock: clock),
    peerStatsRepo: InMemoryPeerStatsRepository(),
    settingsRepo: settingsRepo,
    notifications: NoopLocalNotificationService(),
    appLockService: lockService,
    clock: clock,
    logger: RedactedLogger(clock: clock),
    expiryCleanupInterval: const Duration(hours: 24),
  );
  if (localeCode != null || appLockEnabled) {
    await settingsRepo.save(
      AppSettingsRecord(
        localeCode: localeCode,
        appLockEnabled: appLockEnabled,
      ),
    );
  }
  return MeshAppController(deps);
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('Phase 6: App Lock, Encrypted Backup Restore, L10n & A11y', () {
    testWidgets(
      'App Lock locks on backgrounding, blocks failed auth, and unlocks on '
      'successful biometric/PIN auth with >= 48dp target',
      (tester) async {
        final lockService = FakeAppLockService(shouldSucceed: false);
        final ctrl = await _makeController(
          lockService: lockService,
          appLockEnabled: true,
        );
        try {
          await ctrl.initialize();
          expect((await ctrl.createIdentity('Zara')).isOk, isTrue);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [meshControllerProvider.overrideWithValue(ctrl)],
              child: MeshTalkApp(
                controller: ctrl,
                enableCameraScanner: false,
              ),
            ),
          );
          await _pumpFrames(tester);
          expect(find.byType(AppLockScreen), findsNothing);

          // Moving to background locks the session immediately.
          await ctrl.setAppForeground(isForeground: false);
          await _pumpFrames(tester);
          expect(ctrl.state.isLocked, isTrue);
          expect(find.byType(AppLockScreen), findsOneWidget);
          expect(find.text('MeshTalk is Locked'), findsOneWidget);

          // Verify >= 48dp accessible touch target on unlock button.
          final unlockBtn = find.byKey(const Key('app_lock_unlock_button'));
          final size = tester.getSize(unlockBtn);
          expect(size.height, greaterThanOrEqualTo(48));

          // Failed auth keeps lock screen active.
          await tester.tap(unlockBtn);
          await _pumpFrames(tester);
          expect(lockService.attemptCount, 1);
          expect(ctrl.state.isLocked, isTrue);

          // Successful auth unlocks the app.
          lockService.shouldSucceed = true;
          await tester.tap(unlockBtn);
          await _pumpFrames(tester);
          expect(lockService.attemptCount, 2);
          expect(ctrl.state.isLocked, isFalse);
          expect(find.byType(AppLockScreen), findsNothing);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          ctrl.dispose();
          await ctrl.deps.transport.dispose();
        }
      },
    );

    testWidgets(
      'SecurityScreen exports Argon2id encrypted backup and restores it cleanly',
      (tester) async {
        final ctrl = await _makeController(lockService: FakeAppLockService());
        try {
          await ctrl.initialize();
          expect((await ctrl.createIdentity('Hassan')).isOk, isTrue);
          final originalPub = ctrl.state.identity!.signingPublicKey;

          // Export backup directly via controller, wipe identity, then restore via UI.
          final exported = await ctrl.exportEncryptedIdentityBackup(
            'strong-pass-1234',
          );
          expect(exported.isOk, isTrue);
          final b64 = base64Encode(exported.valueOrNull!);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [meshControllerProvider.overrideWithValue(ctrl)],
              child: MaterialApp(
                home: const SecurityScreen(),
                theme: ThemeData.dark(useMaterial3: true),
              ),
            ),
          );
          await _pumpFrames(tester);

          await tester.scrollUntilVisible(
            find.byKey(const Key('backup_restore_blob_field')),
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.enterText(
            find.byKey(const Key('backup_restore_blob_field')),
            b64,
          );
          await tester.enterText(
            find.byKey(const Key('backup_restore_passphrase_field')),
            'strong-pass-1234',
          );
          await tester.scrollUntilVisible(
            find.byKey(const Key('backup_restore_button')),
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.ensureVisible(
            find.byKey(const Key('backup_restore_button')),
          );
          await _pumpFrames(tester);
          await tester.tap(find.byKey(const Key('backup_restore_button')));
          await _pumpFrames(tester);

          expect(ctrl.state.identity?.displayName, 'Hassan');
          expect(ctrl.state.identity?.signingPublicKey, originalPub);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          ctrl.dispose();
          await ctrl.deps.transport.dispose();
        }
      },
    );

    for (final entry in const <(String code, TextDirection dir, String title)>[
      ('en', TextDirection.ltr, 'Welcome to MeshTalk'),
      ('ur', TextDirection.rtl, 'میش ٹاک میں خوش آمدید'),
      ('hi', TextDirection.ltr, 'मेशटॉक में आपका स्वागत है'),
      ('ar', TextDirection.rtl, 'مرحبًا بك في ميش توك'),
    ]) {
      testWidgets(
        'renders locale ${entry.$1} (${entry.$2.name}) cleanly at 200% font '
        'scale with zero layout exceptions',
        (tester) async {
          final ctrl = await _makeController(
            lockService: FakeAppLockService(),
            localeCode: entry.$1,
          );
          try {
            await ctrl.initialize();
            await tester.pumpWidget(
              MediaQuery(
                data: const MediaQueryData(
                  size: Size(412, 915),
                  textScaler: TextScaler.linear(2),
                ),
                child: ProviderScope(
                  overrides: [meshControllerProvider.overrideWithValue(ctrl)],
                  child: MeshTalkApp(
                    controller: ctrl,
                    enableCameraScanner: false,
                  ),
                ),
              ),
            );
            await _pumpFrames(tester);

            expect(find.text(entry.$3), findsOneWidget);
            final ctx = tester.element(find.text(entry.$3));
            expect(Directionality.of(ctx), entry.$2);
            expect(tester.takeException(), isNull);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            ctrl.dispose();
            await ctrl.deps.transport.dispose();
          }
        },
      );
    }
  });
}
