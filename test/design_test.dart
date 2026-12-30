@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/page.dart';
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
    this.targets = const RawTapTargets(),
    this.theme,
    this.width = 500,
  });

  final bool isDark;
  final double textScale, width;
  final TextDirection direction;
  final RawTapTargets targets;
  final StyledThemeData? theme;
}

const _variants = {
  'light': _Variant(),
  'dark': _Variant(isDark: true),
  'right to left': _Variant(direction: TextDirection.rtl),
  'twice as large, on a phone': _Variant(textScale: 2, width: 360),
  'three times as large, in the dark': _Variant(textScale: 3, isDark: true),
  'easier to hit': _Variant(targets: RawTapTargets.material),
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

  // The checks look at the pixels of the whole app, with the page behind them.
  Widget show(_Variant variant, Widget child, {Key? key}) => RepaintBoundary(
    child: app(
      key: key,
      isDark: variant.isDark,
      textScale: variant.textScale,
      direction: variant.direction,
      theme: variant.theme,
      fontFamily: 'Roboto',
      RawTapTargetScope(
        targets: variant.targets,
        child: Padding(padding: const EdgeInsets.all(24), child: child),
      ),
    ),
  );

  for (final MapEntry(key: groupName, value: group) in groups.entries) {
    for (final MapEntry(key: name, value: variant) in _variants.entries) {
      if (group.onPage.isEmpty) continue;
      testWidgets('The $groupName are well made, $name', (tester) async {
        final semantics = tester.ensureSemantics();
        const page = ValueKey('the whole page');
        Widget all() => show(
          variant,
          SingleChildScrollView(
            child: Column(
              key: page,
              mainAxisSize: MainAxisSize.min,
              spacing: 24,
              children: [
                for (final MapEntry(key: name, value: build)
                    in group.onPage.entries)
                  Row(
                    key: ValueKey(name),
                    children: [Flexible(child: build())],
                  ),
              ],
            ),
          ),
        );
        tester.resize(Size(variant.width, 900));
        await tester.pumpWidget(all());
        final height = tester.getSize(find.byKey(page)).height + 48;
        tester.resize(Size(variant.width, height.ceilToDouble()));
        await tester.pumpAndSettle();
        for (final check in _checks) {
          final others = switch (check) {
            DesignDragCursorCheck() => group.scales,
            // Nobody can press it for now. But a finger can still ask for its
            // name, and the check takes that for something that it does.
            DesignCursorCheck() => const {'busy icon button'},
            _ => const <String>{},
          };
          final names = group.onPage.keys;
          for (final at in [
            if (!names.any(others.contains))
              null
            else
              for (final name in names)
                if (!others.contains(name)) find.byKey(ValueKey(name)),
          ]) {
            expect(
              await tester.runDesignCheck(check, at: at),
              hasNoDesignProblems,
              reason: '${check.runtimeType}',
            );
          }
        }
        semantics.dispose();
      });
    }

    for (final MapEntry(key: name, value: opening) in group.inFront.entries) {
      testWidgets('The $name is well made', (tester) async {
        final semantics = tester.ensureSemantics();
        for (final MapEntry(key: variantName, value: variant)
            in _variants.entries) {
          tester.resize(Size(variant.width, 900));
          await tester.pumpWidget(
            show(variant, key: ValueKey(variantName), pageFor(opening)),
          );
          await tester.pumpAndSettle();
          await opening.open(tester);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(milliseconds: 200));
          for (final check in _checks) {
            // It is at a word in its field, and in front of what comes next.
            if (name == 'list of mentions' && check is DesignTapTargetCheck) {
              continue;
            }
            // A screen reader can't reach the page behind it.
            final isPart = opening.isModal && check is DesignControlNodesCheck;
            expect(
              await tester.runDesignCheck(
                check,
                at: isPart ? find.byType(LikePage).last : null,
              ),
              hasNoDesignProblems,
              reason: '$variantName, ${check.runtimeType}',
            );
          }
          await tester.pump(const Duration(seconds: 5));
        }
        semantics.dispose();
      });
    }
  }
}
