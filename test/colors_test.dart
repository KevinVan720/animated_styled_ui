import 'dart:ui' show ColorSpace;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/groups/fields.dart';

const _middleGray = Color(0xFF7C7C85), _strongBlue = Color(0xFF3B82F6);
const _navy = Color(0xFF0B1030), _lilac = Color(0xFFC4B5FD);

/// Boxes of all kinds, on which a text has to be readable.
const _fills = <String, Style>{
  'white': Style(color: paper),
  'black': Style(color: Color(0xFF000000)),
  'yellow': Style(color: yellow),
  'navy': Style(color: _navy),
  'gray': Style(color: _middleGray),
  'strong blue': Style(color: _strongBlue),
  'lilac': Style(color: _lilac),
  'translucent': Style(color: Color(0x33FACC15)),
  'transparent': Style(color: Color(0x00FACC15)),
  'dark gradient': Style(
    gradient: LinearGradient(colors: [_navy, Color(0xFF7C3AED)]),
  ),
  'light gradient': Style(gradient: LinearGradient(colors: [yellow, paper])),
};

/// The colors behind the texts in a box with this [look] on a page.
List<Color> _behind(Style look, Color page) => [
  for (final color in look.gradient?.colors ?? [look.color!])
    Color.alphaBlend(color, page),
];

void main() {
  // One color for a box is enough: everything on it is still easy to see.
  for (final MapEntry(key: name, value: part) in parts.entries) {
    for (final MapEntry(key: component, value: texts) in {
      part.component: part.texts,
      ...part.textsIn,
    }.entries) {
      if (texts.isEmpty) continue;
      testWidgets('The texts of a $component fit any $name', (tester) async {
        for (final MapEntry(key: fill, value: style) in _fills.entries) {
          for (final isDark in [false, true]) {
            await tester.pumpWidget(const SizedBox());
            await showComponent(
              tester,
              component,
              (page) =>
                  app(isDark: isDark, theme: themeOf({name: style}), page),
            );
            final page = isDark ? const Color(0xFF121214) : paper;
            for (final text in texts) {
              final color = switch (find.text(text).evaluate().first.widget) {
                EditableText(:final style) => style.color!,
                _ => tester.textStyleOf(text).color!,
              };
              for (final behind in _behind(style, page)) {
                expect(
                  isReadable(Color.alphaBlend(color, behind), behind),
                  isTrue,
                  reason:
                      '"$text" is hard to read on $fill, on a '
                      '${isDark ? 'dark' : 'light'} page',
                );
              }
            }
            await tester.pump(const Duration(seconds: 5));
          }
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  // Flutter can't mix a color of a larger color space with others.
  const vivid = Color.from(
    alpha: 1,
    red: 0.1,
    green: 0.5,
    blue: 0.9,
    colorSpace: ColorSpace.displayP3,
  );
  for (final name in [...components.keys, ...inFront.keys]) {
    testWidgets('Colors of Display P3 are possible in: $name', (tester) async {
      const style = Style(color: vivid);
      for (final isDark in [false, true]) {
        await tester.pumpWidget(const SizedBox());
        await showComponent(
          tester,
          name,
          (page) => app(
            isDark: isDark,
            theme: StyledThemeData(
              accentColor: vivid,
              chartColors: const [vivid],
              textStyle: TextStyle(color: vivid.withValues(alpha: 0.9)),
              button: style,
              fields: isDark ? style : null,
              boxes: isDark ? style : null,
              popups: isDark ? style : null,
              surfaceColor: isDark ? null : vivid,
            ),
            page,
          ),
        );
        await tester.pump(const Duration(seconds: 5));
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('A check mark, a dot and a thumb fit any box', (tester) async {
    for (final MapEntry(key: fill, value: style) in _fills.entries) {
      for (final isDark in [false, true]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            isDark: isDark,
            theme: StyledThemeData(
              checkbox: Style(selected: style),
              radio: Style(selected: style),
              switchTrack: style,
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                fields.onPage['checkbox']!(),
                fields.onPage['radios']!(),
                fields.onPage['switch without a label']!(),
              ],
            ),
          ),
        );
        final page = isDark ? const Color(0xFF121214) : paper;
        for (final (type, box, mark) in [
          (StyledCheckbox, 0, 1),
          (StyledRadio<int>, 0, 1),
          (StyledSwitch, 0, 1),
        ]) {
          final looks = tester.looksIn(find.byType(type).first);
          for (final behind in _behind(looks[box], page)) {
            expect(
              contrast(looks[mark].color!, behind),
              greaterThanOrEqualTo(3),
              reason: 'the mark of a $type on $fill',
            );
          }
        }
      }
    }
  });
}
