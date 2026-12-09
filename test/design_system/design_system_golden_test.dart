import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/design_system/design_system.dart';

/// Visual matrix tests verifying Light/Dark x LTR/RTL layout integrity across
/// all core Design System components (no overflows, proper alignment, crisp themes).
void main() {
  Widget buildShowcase({
    required ThemeData theme,
    required TextDirection direction,
  }) {
    return MediaQuery(
      data: const MediaQueryData(
        size: Size(420, 820),
        disableAnimations: true,
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: Directionality(
          textDirection: direction,
          child: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsetsDirectional.all(MeshSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      PeerChip(
                        label: 'Amina',
                        subtitle: 'Direct',
                        isConnected: true,
                        isVerified: true,
                      ),
                      MeshVisualizer(
                        peerCount: 3,
                        isActive: true,
                        size: 72,
                      ),
                    ],
                  ),
                  SizedBox(height: MeshSpacing.md),
                  ChatBubble(
                    body: 'Offline mesh test message.',
                    timestampLabel: '10:15',
                    isOutgoing: false,
                    senderLabel: 'Amina',
                  ),
                  ChatBubble(
                    body: 'سلام! پیغام موصول ہو گیا — delivered via relay.',
                    timestampLabel: '10:16',
                    isOutgoing: true,
                    status: DeliveryTickState.delivered,
                  ),
                  SizedBox(height: MeshSpacing.md),
                  SafetyNumberView(
                    safetyNumber:
                        '12345 67890 11111 22222 33333 44444 55555 66666 77777 88888 99999 00000',
                    isVerified: true,
                  ),
                  SizedBox(height: MeshSpacing.md),
                  PrimaryButton(
                    label: 'Sync Nearby Peers',
                    icon: Icons.hub_outlined,
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('Design System Light/Dark x LTR/RTL Matrix', () {
    final cases = <(String, ThemeData, TextDirection)>[
      (
        'dark_ltr',
        MeshTheme.dark(locale: const Locale('en')),
        TextDirection.ltr,
      ),
      (
        'dark_rtl',
        MeshTheme.dark(locale: const Locale('ur')),
        TextDirection.rtl,
      ),
      (
        'light_ltr',
        MeshTheme.light(locale: const Locale('en')),
        TextDirection.ltr,
      ),
      (
        'light_rtl',
        MeshTheme.light(locale: const Locale('ur')),
        TextDirection.rtl,
      ),
    ];

    for (final (name, theme, direction) in cases) {
      testWidgets('renders cleanly for $name', (tester) async {
        tester.view.physicalSize = const Size(420, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildShowcase(theme: theme, direction: direction),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(PeerChip), findsOneWidget);
        expect(find.byType(MeshVisualizer), findsOneWidget);
        expect(find.byType(ChatBubble), findsNWidgets(2));
        expect(find.byType(SafetyNumberView), findsOneWidget);
        expect(find.byType(PrimaryButton), findsOneWidget);
      });
    }
  });
}
