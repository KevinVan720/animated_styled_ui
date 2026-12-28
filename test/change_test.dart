import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/pixels.dart';

/// Something is changed while it is on the screen. When it has stopped moving,
/// it has to look like a new one that was like that from the start.
void main() {
  // Everything has another size.
  final theme = themeOf(
    {for (final MapEntry(:key, :value) in allParts.entries) key: value.other},
    accentColor: blue,
    cornerRadius: 3,
  );

  for (final group in groups.values) {
    for (final MapEntry(key: name, value: build) in group.onPage.entries) {
      testWidgets('$name can change while it is on the screen', (tester) async {
        Future<Pixels> show(_Page page, Object key) async {
          tester.resize(
            Size(group.size.width + page.wider, max(300, group.size.height)),
          );
          await tester.pumpWidget(
            pictured(
              app(
                key: ValueKey(key),
                isDark: page.isDark,
                theme: page.hasTheme ? theme : null,
                direction: page.direction,
                textScale: page.textScale,
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: RawTapTargetScope(
                    targets: page.targets,
                    child: build(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          return picture(tester);
        }

        for (final (what, page) in const [
          ('the theme', _Page(hasTheme: true)),
          ('the direction', _Page(direction: TextDirection.rtl)),
          ('larger letters', _Page(textScale: 1.6)),
          ('larger targets', _Page(targets: RawTapTargets.material)),
          ('a dark page', _Page(isDark: true)),
          ('a wider window', _Page(wider: 120)),
        ]) {
          // There, and back again.
          for (final (from, to) in [
            (const _Page(), page),
            (page, const _Page()),
          ]) {
            final before = await show(from, 'old');
            final changed = await show(to, 'old');
            final fresh = await show(to, 'new');
            expect(_differences(changed, fresh), 0, reason: what);
            // Otherwise, this wouldn't say anything.
            if (page.hasTheme) {
              expect(_differences(before, fresh), isNot(0), reason: what);
            }
          }
        }
        // A browser would run out of memory with so many pictures.
      }, skip: kIsWeb);

      testWidgets('$name keeps the focus when it is built again', (
        tester,
      ) async {
        tester.resize(Size(group.size.width, max(300, group.size.height)));
        await tester.pumpWidget(app(build()));
        await tester.pumpAndSettle();
        final seen = <FocusNode?>{};
        for (var i = 0; i < 4; i++) {
          await tester.pressKey(LogicalKeyboardKey.tab);
          final focused = FocusManager.instance.primaryFocus;
          if (!seen.add(focused)) break;
          _buildAgain(tester);
          await tester.pumpAndSettle();
          expect(FocusManager.instance.primaryFocus, focused);
        }
      });

      // The texts of a page take a while to get light, for example. Nothing on
      // it may wait for them, or follow them.
      testWidgets('$name knows its new look as soon as its page does', (
        tester,
      ) async {
        tester.resize(Size(group.size.width, max(300, group.size.height)));
        Widget page(Color color, Color texts) => StyledApp(
          theme: StyledThemeData(
            pageColor: color,
            textStyle: TextStyle(color: texts),
          ),
          home: Padding(
            padding: const EdgeInsets.all(8),
            child: Align(child: build()),
          ),
        );
        // The marks of a chart move by themselves. They get another style for
        // each frame.
        Map<Element, Style> looks() => {
          for (final element in find.byType(StyledContainer).evaluate())
            if ((element.widget as StyledContainer).style case final style
                when style.motion != StyleMotion.none)
              element: style,
        };
        await tester.pumpWidget(page(paper, ink));
        await tester.pumpAndSettle();
        await tester.pumpWidget(page(ink, paper));
        final first = looks();
        expect(first, isNotEmpty);
        await tester.pump(const Duration(milliseconds: 16));
        expect(await _followers(tester), isEmpty);
        await tester.pumpAndSettle();
        for (final MapEntry(key: element, value: look) in looks().entries) {
          expect(first[element] ?? look, look);
        }
      });
    }
  }
}

/// What builds itself again in each frame while the texts of its page fade to
/// another color, although it doesn't have to.
Future<Set<String>> _followers(WidgetTester tester) async {
  const mayFollow = {
    // They show a text, or something that has the same color.
    ...{'StyledContainer', 'LazyContainer', 'Builder', 'InText', 'Text'},
    ...{'RawArrivingText', 'RawTextField', 'Icon', 'IconsLikeText'},
    ...{'_Drawing', '_Mark'},
    // This follows something that moves by itself, such as the marks of a chart.
    'ListenableBuilder',
    // `ui_core` measures the letters in there.
    ...{'StyledAvatarGroup', 'StyledCounter'},
  };
  await tester.pump(const Duration(milliseconds: 16));
  final before = {for (final it in tester.allElements) it: it.widget};
  final followers = <String>{};
  debugOnRebuildDirtyWidget = (element, _) {
    // Otherwise, something around it has built it again.
    if (identical(before[element], element.widget)) {
      followers.add('${element.widget.runtimeType}'.split('<').first);
    }
  };
  await tester.pump(const Duration(milliseconds: 16));
  debugOnRebuildDirtyWidget = null;
  return followers.difference(mayFollow);
}

/// Does what Flutter does when an app builds everything again without a `const`.
void _buildAgain(WidgetTester tester) {
  final all = find.byElementPredicate(
    (element) =>
        element is StatefulElement &&
        '${element.widget.runtimeType}'.startsWith('Styled'),
  );
  for (final element in all.evaluate().toList().cast<StatefulElement>()) {
    // ignore: invalid_use_of_protected_member
    element.state.didUpdateWidget(element.widget as StatefulWidget);
    element.markNeedsBuild();
  }
}

int _differences(Pixels a, Pixels b) {
  if (a.data.length != b.data.length) return -1;
  var count = 0;
  for (var i = 0; i < a.data.length; i++) {
    if (a.data[i] != b.data[i]) count++;
  }
  return count;
}

class _Page {
  const _Page({
    this.hasTheme = false,
    this.direction = TextDirection.ltr,
    this.textScale = 1,
    this.targets = const RawTapTargets(),
    this.isDark = false,
    this.wider = 0,
  });

  final bool hasTheme;
  final TextDirection direction;
  final double textScale;
  final RawTapTargets targets;
  final bool isDark;
  final double wider;
}
