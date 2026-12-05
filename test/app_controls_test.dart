import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_theme.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';

void main() {
  Widget harness(Widget child) => MaterialApp(
        theme: buildFihiranaTheme(
          ColorScheme.fromSeed(seedColor: const Color(0xFF2F6FED)),
        ),
        home: Scaffold(body: Center(child: child)),
      );

  group('AppButton', () {
    testWidgets('fires onPressed and gathers under the finger', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(
        AppButton(label: 'Play', onPressed: () => taps++),
      ));

      final gesture = await tester.startGesture(
        tester.getCenter(find.widgetWithText(AppButton, 'Play')),
      );
      await tester.pump(AppScale.durPress);
      expect(tester.takeException(), isNull);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('a null callback disables the control', (tester) async {
      await tester.pumpWidget(harness(
        const AppButton(label: 'Disabled', onPressed: null),
      ));

      final pressable =
          tester.widget<AppPressable>(find.byType(AppPressable).first);
      expect(pressable.enabled, isFalse);
      expect(pressable.onPressed, isNull);
    });

    testWidgets('loading shows a spinner and blocks taps', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(
        AppButton(label: 'Saving', isLoading: true, onPressed: () => taps++),
      ));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final pressable =
          tester.widget<AppPressable>(find.byType(AppPressable).first);
      expect(pressable.onPressed, isNull);

      await tester.tap(find.byType(AppButton));
      await tester.pump(const Duration(milliseconds: 200));
      expect(taps, 0);
    });

    testWidgets('expanded stretches across its parent', (tester) async {
      await tester.pumpWidget(harness(
        SizedBox(
          width: 300,
          child: AppButton(
            label: 'Continue',
            expanded: true,
            onPressed: () {},
          ),
        ),
      ));

      expect(tester.getSize(find.byType(AppButton)).width, 300);
    });
  });

  group('AppIconButton', () {
    testWidgets('exposes a tooltip and fires', (tester) async {
      var taps = 0;
      await tester.pumpWidget(harness(
        AppIconButton(
          icon: Icons.add_rounded,
          tooltip: 'New playlist',
          onPressed: () => taps++,
        ),
      ));

      expect(find.byTooltip('New playlist'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('loading swaps the glyph for a spinner', (tester) async {
      await tester.pumpWidget(harness(
        AppIconButton(
          icon: Icons.add_rounded,
          isLoading: true,
          onPressed: () {},
        ),
      ));

      expect(find.byIcon(Icons.add_rounded), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  test('every platform pushes on the same transition', () {
    for (final platform in TargetPlatform.values) {
      expect(
        appPageTransitionsTheme.builders[platform],
        isA<AppPageTransitionBuilder>(),
        reason: 'no push transition for $platform',
      );
    }
  });
}
