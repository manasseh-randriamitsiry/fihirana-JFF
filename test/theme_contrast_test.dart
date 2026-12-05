import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fihirana/app/theme/color_controller.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';

/// The design system promises readable inks on every one of the twelve
/// palettes the user can pick. Until now that promise was only written in a
/// doc comment on [AppSurfaces]; here it is enforced, so a new palette (or a
/// brighter accent) cannot ship with a label that disappears into its stock.
///
/// The app never shows both brightnesses of one scheme: [ColorController] reads
/// the scheme's own background to decide which one is live, so each palette is
/// checked at the brightness it will actually be drawn at.
double _ratio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // WCAG AA: 4.5:1 for text, 3:1 for a focus ring or a meaningful graphic.
  const double textFloor = 4.5;
  const double graphicFloor = 3.0;

  testWidgets('every palette keeps its text readable', (tester) async {
    final schemes = ColorController().colorSchemes;
    expect(schemes, isNotEmpty);

    final failures = <String>[];

    for (final scheme in schemes) {
      final name = scheme['name'] as String;
      final controller = ColorController()
        ..primaryColor.value = scheme['primary'] as Color
        ..accentColor.value = scheme['accent'] as Color
        ..textColor.value = scheme['text'] as Color
        ..backgroundColor.value = scheme['background'] as Color
        ..iconColor.value = scheme['icon'] as Color;

      // The scheme's own background decides which brightness is ever drawn, so
      // check that one rather than a theme the app would never show.
      final theme = controller.themeMode == ThemeMode.dark
          ? controller.getDarkTheme()
          : controller.getLightTheme();
      final AppSurfaces s = AppSurfaces.from(theme.colorScheme);

      void check(String pair, Color ink, Color stock, double floor) {
        final double ratio = _ratio(ink, stock);
        if (ratio + 0.005 < floor) {
          failures.add('$name · $pair = ${ratio.toStringAsFixed(2)}:1 '
              '(needs $floor:1)');
        }
      }

      // Body and quiet inks on the page and on the sheet a hymn sits on.
      check('ink on paper', s.ink, s.paper, textFloor);
      check('ink2 on paper', s.ink2, s.paper, textFloor);
      check('muted on paper', s.muted, s.paper, textFloor);
      check('ink on sheet', s.ink, s.sheet, textFloor);
      check('ink on paper2', s.ink, s.paper2, textFloor);

      // A button's label sits on the accent fill, never beside it.
      check('onAccent on accent', s.onAccent, s.accent, textFloor);

      // The accent is used as ink for links, selected labels and figures.
      check('accent on paper', s.accent, s.paper, textFloor);

      // Non-text graphics: the focus ring and the firm rule.
      check('focus on paper', s.focus, s.paper, graphicFloor);
      check('ruleFirm on paper', s.ruleFirm, s.paper, 1.4);
    }

    expect(
      failures,
      isEmpty,
      reason: 'Palettes below the contrast floor:\n${failures.join('\n')}',
    );
  });
}
