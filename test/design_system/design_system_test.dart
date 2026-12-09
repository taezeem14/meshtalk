import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/app.dart';
import 'package:meshtalk/design_system/design_system.dart';

void main() {
  group('MeshTalk Design System', () {
    testWidgets('renders dark-first gallery in LTR (en) without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(const MeshTalkApp());
      await tester.pump();

      expect(find.text('MeshTalk Design System'), findsOneWidget);
      expect(find.byType(MeshVisualizer), findsOneWidget);
      expect(find.byType(PeerChip), findsNWidgets(2));

      // Scroll through the ListView to verify lazy children build cleanly.
      await tester.scrollUntilVisible(
        find.byType(SafetyNumberView),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(SafetyNumberView), findsOneWidget);

      final theme = Theme.of(tester.element(find.byType(Scaffold)));
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, MeshColors.obsidianBg);
    });

    testWidgets('renders light theme and Urdu RTL locale cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MeshTalkApp(
          initialThemeMode: ThemeMode.light,
          initialLocale: Locale('ur'),
        ),
      );
      await tester.pump();

      final scaffoldContext = tester.element(find.byType(Scaffold));
      expect(Directionality.of(scaffoldContext), TextDirection.rtl);
      expect(Theme.of(scaffoldContext).brightness, Brightness.light);
      expect(
        Theme.of(scaffoldContext).textTheme.bodyMedium?.height,
        greaterThanOrEqualTo(1.9),
      );

      await tester.scrollUntilVisible(
        find.byType(SafetyNumberView),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      // Safety number digits must stay strictly LTR even inside Urdu RTL.
      final safetyViewFinder = find.byType(SafetyNumberView);
      final ltrDigits = find.descendant(
        of: safetyViewFinder,
        matching: find.byWidgetPredicate(
          (w) => w is Directionality && w.textDirection == TextDirection.ltr,
        ),
      );
      expect(ltrDigits, findsOneWidget);
    });

    testWidgets('honors 200% font scale and reduce-motion without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(412, 915),
            textScaler: TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: MaterialApp(
            theme: MeshTheme.dark(),
            home: const DesignSystemGalleryScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        MeshMotion.durationOf(
          tester.element(find.byType(DesignSystemGalleryScreen)),
          MeshMotion.normal,
        ),
        Duration.zero,
      );
    });

    testWidgets('PrimaryButton enforces >= 48dp minimum touch target', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: MeshTheme.dark(),
          home: Scaffold(
            body: Center(
              child: PrimaryButton(
                label: 'Send',
                expand: false,
                onPressed: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final size = tester.getSize(find.byType(PrimaryButton));
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(find.byType(PrimaryButton));
      expect(tapped, isTrue);
    });

    testWidgets('ChatBubble aligns outgoing to end in LTR and RTL', (
      tester,
    ) async {
      Widget buildCase(TextDirection direction) {
        return MaterialApp(
          theme: MeshTheme.dark(),
          home: Directionality(
            textDirection: direction,
            child: const Scaffold(
              body: Column(
                children: [
                  ChatBubble(
                    key: Key('out'),
                    body: 'Hello mesh',
                    timestampLabel: '12:00',
                    isOutgoing: true,
                    status: DeliveryTickState.relayed,
                  ),
                  ChatBubble(
                    key: Key('in'),
                    body: 'سلام دنیا',
                    timestampLabel: '12:01',
                    isOutgoing: false,
                  ),
                ],
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildCase(TextDirection.ltr));
      final outLtr = tester.getCenter(find.byKey(const Key('out'))).dx;
      final inLtr = tester.getCenter(find.byKey(const Key('in'))).dx;
      expect(outLtr, greaterThanOrEqualTo(inLtr));

      await tester.pumpWidget(buildCase(TextDirection.rtl));
      final outContainer = tester.widget<Align>(
        find.descendant(
          of: find.byKey(const Key('out')),
          matching: find.byType(Align),
        ),
      );
      expect(outContainer.alignment, AlignmentDirectional.centerEnd);
    });

    testWidgets('SafetyNumberView toggles verified state', (tester) async {
      await tester.pumpWidget(const MeshTalkApp());
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('Mark as unverified'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Mark as unverified'));
      await tester.pump();

      expect(find.text('Verified contact'), findsOneWidget);

      await tester.tap(find.text('Mark as unverified'));
      await tester.pump();
      expect(find.text('Not yet verified'), findsOneWidget);
    });
  });
}
