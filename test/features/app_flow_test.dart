import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/app.dart';
import 'package:meshtalk/core/core.dart';
import 'package:meshtalk/data/data.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/transport/transport.dart';

MeshAppController _buildTestController({
  required String id,
  required ManualMeshClock clock,
  required FakeCryptoService crypto,
  required TransportFake transport,
}) {
  final logger = RedactedLogger(clock: clock);
  final deps = MeshAppDependencies(
    crypto: crypto,
    secureKeyStore: InMemorySecureKeyStore(),
    transport: transport,
    permissionBridge: AndroidPermissionBridge(),
    identityRepo: InMemoryIdentityRepository(),
    contactRepo: InMemoryContactRepository(),
    messageRepo: InMemoryMessageRepository(),
    relayStore: InMemoryRelayStore(clock: clock),
    dedupStore: InMemoryDedupStore(clock: clock),
    peerStatsRepo: InMemoryPeerStatsRepository(),
    settingsRepo: InMemorySettingsRepository(),
    notifications: NoopLocalNotificationService(),
    clock: clock,
    logger: logger,
    expiryCleanupInterval: const Duration(hours: 24),
  );
  return MeshAppController(deps);
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 15}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End MeshTalk Product Flow (Section 12)', () {
    testWidgets(
      'first run -> onboarding -> identity -> QR pair -> E2EE send/receive '
      'over TransportFake -> Mesh Status -> Settings -> Panic Wipe',
      (tester) async {
        final clock = ManualMeshClock(DateTime.utc(2026, 6, 15, 14));
        final cryptoA = FakeCryptoService(seed: 1001);
        final cryptoB = FakeCryptoService(seed: 2002);
        final transportA = TransportFake(
          localEndpointId: 'PhoneA',
          clock: clock,
        );
        final transportB = TransportFake(
          localEndpointId: 'PhoneB',
          clock: clock,
        );

        final ctrlA = _buildTestController(
          id: 'A',
          clock: clock,
          crypto: cryptoA,
          transport: transportA,
        );
        final ctrlB = _buildTestController(
          id: 'B',
          clock: clock,
          crypto: cryptoB,
          transport: transportB,
        );
        try {
          await ctrlA.initialize();
          await ctrlB.initialize();
          // Phone B already has an identity ready to exchange QR & receive chat.
          expect((await ctrlB.createIdentity('Tariq')).isOk, isTrue);
          final tariqQrUri = ctrlB.buildMyQrUri()!;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                meshControllerProvider.overrideWithValue(ctrlA),
              ],
              child: MeshTalkApp(
                controller: ctrlA,
                enableCameraScanner: false,
              ),
            ),
          );
          await _pumpFrames(tester);

          // 1. Honest Onboarding screen
          expect(find.text('Welcome to MeshTalk'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Continue to Permissions'),
            250,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .last,
          );
          await tester.tap(find.text('Continue to Permissions'));
          await _pumpFrames(tester);

          // 2. Permissions walkthrough -> Create Identity
          expect(find.text('Permissions & Radio Setup'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.byKey(const Key('permissions_continue_button')),
            250,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .last,
          );
          await tester.tap(
            find.byKey(const Key('permissions_continue_button')),
          );
          await _pumpFrames(tester);

          // 3. Create Identity for Amina
          await tester.enterText(
            find.byKey(const Key('identity_display_name_field')),
            'Amina',
          );
          await tester.tap(find.byKey(const Key('create_identity_button')));
          await _pumpFrames(tester);

          // Landed in Chats shell!
          expect(find.text('No conversations yet'), findsOneWidget);

          // Phone B also adds Amina so B sends signed delivery receipts back.
          expect(
            (await ctrlB.addContactFromQrUri(ctrlA.buildMyQrUri()!)).isOk,
            isTrue,
          );

          // 4. Add Tariq via QR URI paste tab
          await tester.tap(find.text('Pair First Contact'));
          await _pumpFrames(tester);
          await tester.tap(find.text('Add / Scan'));
          await _pumpFrames(tester);
          await tester.enterText(
            find.byKey(const Key('qr_uri_input_field')),
            tariqQrUri,
          );
          await tester.tap(find.byKey(const Key('qr_uri_add_button')));
          await _pumpFrames(tester);

          // 5. Safety Number verification screen -> mark verified & open chat
          expect(find.byType(SafetyNumberView), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Mark as verified'),
            200,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .last,
          );
          await tester.tap(find.text('Mark as verified'));
          await _pumpFrames(tester);
          expect(find.text('Verified contact'), findsOneWidget);
          // Allow the floating MeshToast snackbar to dismiss before tapping the
          // bottom button underneath it.
          await tester.pump(const Duration(seconds: 4));
          await _pumpFrames(tester);

          await tester.scrollUntilVisible(
            find.text('Open Encrypted Chat'),
            200,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .last,
          );
          await tester.ensureVisible(find.text('Open Encrypted Chat'));
          await _pumpFrames(tester);
          await tester.tap(find.text('Open Encrypted Chat'));
          await _pumpFrames(tester);

          // 6. Send encrypted message while offline, then pair PhoneA <-> PhoneB!
          await tester.enterText(
            find.byKey(const Key('chat_composer_field')),
            'Assalam-o-Alaikum Tariq! Mesh works offline.',
          );
          await tester.tap(find.byKey(const Key('chat_send_button')));
          await _pumpFrames(tester);

          expect(
            find.text('Assalam-o-Alaikum Tariq! Mesh works offline.'),
            findsOneWidget,
          );

          // Connect Phone A & Phone B over TransportFake and drain mesh sync.
          TransportFake.pairDirectly(transportA, transportB);
          for (var i = 0; i < 6; i++) {
            await ctrlA.router!.drainEvents();
            await ctrlB.router!.drainEvents();
            await tester.pump();
          }
          await ctrlB.syncNow();
          for (var i = 0; i < 6; i++) {
            await ctrlA.router!.drainEvents();
            await ctrlB.router!.drainEvents();
            await tester.pump();
          }

          // Verify Tariq received and decrypted the exact plaintext!
          final bContacts = await ctrlB.deps.contactRepo.getAll();
          final bMsgs = await ctrlB.deps.messageRepo.getByConversation(
            bContacts.single.id,
          );
          expect(bMsgs, hasLength(1));
          expect(
            bMsgs.single.body,
            'Assalam-o-Alaikum Tariq! Mesh works offline.',
          );

          // Verify Amina's message transitioned all the way to delivered!
          final aContacts = await ctrlA.deps.contactRepo.getAll();
          final aMsgs = await ctrlA.deps.messageRepo.getByConversation(
            aContacts.single.id,
          );
          expect(aMsgs.single.status, MessageDeliveryStatus.delivered);

          // 7. Navigate back -> Mesh Status -> Settings -> Security -> Panic Wipe
          await tester.pageBack();
          await _pumpFrames(tester);

          await tester.tap(find.text('Mesh'));
          await _pumpFrames(tester);
          expect(find.text('Mesh Status'), findsOneWidget);
          expect(find.byType(MeshVisualizer), findsOneWidget);

          await tester.tap(find.text('Settings'));
          await _pumpFrames(tester);
          await tester.scrollUntilVisible(
            find.text('Security & Panic Wipe'),
            250,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .last,
          );
          await tester.tap(find.text('Security & Panic Wipe'));
          await _pumpFrames(tester);

          await tester.scrollUntilVisible(
            find.byKey(const Key('panic_wipe_trigger_button')),
            250,
            scrollable: find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .last,
          );
          await tester.ensureVisible(
            find.byKey(const Key('panic_wipe_trigger_button')),
          );
          await _pumpFrames(tester);
          await tester.tap(find.byKey(const Key('panic_wipe_trigger_button')));
          await _pumpFrames(tester);

          await tester.tap(find.byKey(const Key('confirm_panic_wipe_button')));
          // Wait for AlertDialog pop animation, flush real-zone async wipe
          // futures, then pump the resulting GoRouter redirect to /onboarding.
          await tester.pump(const Duration(milliseconds: 400));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await _pumpFrames(tester);

          // Panic Wipe returned to Onboarding and left ZERO keys/contacts/messages!
          expect(ctrlA.state.hasIdentity, isFalse);
          expect(await ctrlA.deps.contactRepo.getAll(), isEmpty);
          expect(
            (await ctrlA.deps.secureKeyStore.loadIdentity()).valueOrNull,
            isNull,
          );
          expect(find.text('Welcome to MeshTalk'), findsOneWidget);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          ctrlA.dispose();
          ctrlB.dispose();
          await transportA.dispose();
          await transportB.dispose();
        }
      },
    );
  });
}
