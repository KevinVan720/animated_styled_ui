@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawInput;
import 'package:ui_core_test/ui_core_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/fonts.dart';

/// One way to look at all components.
class _Variant {
  const _Variant({
    this.isDark = false,
    this.textScale = 1,
    this.direction = TextDirection.ltr,
    this.theme,
    this.width = 500,
  });

  final bool isDark;
  final double textScale, width;
  final TextDirection direction;
  final StyledThemeData? theme;
}

const _variants = {
  'light': _Variant(),
  'dark': _Variant(isDark: true),
  'right to left': _Variant(direction: TextDirection.rtl),
  'twice as large, on a phone': _Variant(textScale: 2, width: 360),
  'three times as large, in the dark': _Variant(textScale: 3, isDark: true),
  'blue': _Variant(theme: StyledThemeData(accentColor: blue)),
  'yellow': _Variant(
    theme: StyledThemeData(accentColor: yellow, cornerRadius: 20),
  ),
  'yellow, in the dark': _Variant(
    isDark: true,
    theme: StyledThemeData(accentColor: yellow, cornerRadius: 0),
  ),
};

/// Everything that is easy to see: texts, icons, and the parts of a control.
const _levels = DesignContrastLevels(
  words: 4.5,
  largeWords: 3,
  icons: 3,
  hints: 4.5,
  controls: 3,
);

const _checks = <DesignCheck>[
  DesignTapTargetCheck(input: RawInput.touch),
  DesignContrastCheck(failUnder: _levels),
  DesignOverflowCheck(),
  DesignCursorCheck(web: false),
  DesignFaceInsetCheck(),
  DesignListSideCheck(),
  DesignControlNodesCheck(),
  DesignShadowClipCheck(),
  DesignFieldSemanticsCheck(),
  DesignTextFieldNameCheck(),
  DesignOverlayCheck(),
  DesignCheckableCheck(),
  DesignTooltipNodeCheck(),
  DesignDragCursorCheck(),
];

void main() {
  setUpAll(loadFonts);

  Future<void> check(WidgetTester tester, {String what = 'page'}) async {
    for (final check in _checks) {
      // A tooltip lies on whatever is beside its button until it goes away.
      if (what == 'tooltip' && check is DesignTapTargetCheck) continue;
      // A screen reader can't reach the page behind a dialog.
      final isInFront = {'dialog', 'alert', 'sheet'}.contains(what);
      expect(
        await tester.runDesignCheck(
          check,
          at: isInFront && check is DesignControlNodesCheck
              ? find.byType(Surface)
              : null,
        ),
        hasNoDesignProblems,
        reason: '$what, ${check.runtimeType}',
      );
    }
  }

  // The checks look at the pixels of the whole app, with the page behind them.
  Widget show(_Variant variant, Widget child, {Key? key}) => RepaintBoundary(
    child: app(
      key: key,
      isDark: variant.isDark,
      textScale: variant.textScale,
      direction: variant.direction,
      theme: variant.theme,
      fontFamily: 'Roboto',
      child,
    ),
  );

  for (final MapEntry(key: name, value: variant) in _variants.entries) {
    testWidgets('Everything on a page is well made, $name', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.resize(Size(variant.width, 9000));
      await tester.pumpWidget(
        show(
          variant,
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 24,
              children: [
                for (final build in components.values)
                  Row(children: [Flexible(child: build())]),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await check(tester);
      semantics.dispose();
    });
  }

  for (final MapEntry(key: name, value: variant) in _variants.entries) {
    testWidgets('Everything in front of a page is well made, $name', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.resize(Size(variant.width, 900));
      for (final MapEntry(key: what, value: open) in inFront.entries) {
        await tester.pumpWidget(
          show(
            variant,
            key: ValueKey(what),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 24,
                children: [
                  const Text('page', key: behind),
                  for (final name in [
                    'menu button',
                    'select',
                    'popover',
                    'tooltip',
                  ])
                    components[name]!(),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await open(tester);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 200));
        await check(tester, what: what);
        await tester.pump(const Duration(seconds: 5));
      }
      semantics.dispose();
    });
  }
}
