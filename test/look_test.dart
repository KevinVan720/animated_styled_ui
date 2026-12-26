import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

const _lightGray = Color(0xFFE4E4E7), _middleGray = Color(0xFF7C7C85);
const _navy = Color(0xFF0B1030), _lilac = Color(0xFFC4B5FD);

/// The colors of an error without any theme.
const _darkRed = Color(0xFFDC2626), _lightRed = Color(0xFFF87171);

/// Boxes of all kinds, on which a text has to be readable.
const _fills = <String, Style>{
  'white': Style(color: paper),
  'black': Style(color: Color(0xFF000000)),
  'yellow': Style(color: yellow),
  'navy': Style(color: _navy),
  'gray': Style(color: _middleGray),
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
  group('One color is enough', () {
    // Everything with a text, where the color of the box behind it is in the
    // theme, and the texts that are on it.
    final cases = <String, (StyledThemeData Function(Style), List<String>)>{
      'button': ((style) => StyledThemeData(button: style), ['Save']),
      'secondary button': (
        (style) => StyledThemeData(secondaryButton: style),
        ['Cancel'],
      ),
      'destructive button': (
        (style) => StyledThemeData(destructiveButton: style),
        ['Delete'],
      ),
      'toggle': ((style) => StyledThemeData(toggle: style), ['Bold']),
      'checkbox': ((style) => StyledThemeData(checkboxLabel: style), ['News']),
      'segmented button': (
        (style) => StyledThemeData(segmentedButton: style),
        ['Week'],
      ),
      'segmented button for several': (
        (style) => StyledThemeData(segmentIndicator: style),
        ['Day'],
      ),
      'tabs': ((style) => StyledThemeData(tabBar: style), ['Songs', 'Albums']),
      'navigation bar': (
        (style) => StyledThemeData(navigationBar: style),
        ['Search'],
      ),
      'navigation rail': (
        (style) => StyledThemeData(navigationIndicator: style),
        ['Home'],
      ),
      'text field with an error': (
        (style) => StyledThemeData(textField: style),
        ['ada'],
      ),
      'text field': (
        (style) => StyledThemeData(textField: style),
        ['you@example.com'],
      ),
      'select': ((style) => StyledThemeData(select: style), ['Small']),
      'empty select': (
        (style) => StyledThemeData(select: style),
        ['Choose one'],
      ),
      'menu button': (
        (style) => StyledThemeData(menu: style),
        ['Rename', 'Delete'],
      ),
      'secondary popover': (
        (style) => StyledThemeData(popover: style),
        ['It is on its way.'],
      ),
      'tooltip': (
        (style) => StyledThemeData(tooltip: style),
        ['Undo the last change'],
      ),
      'accordion': (
        (style) => StyledThemeData(accordionItem: style),
        ['What does it cost?', 'Nothing.'],
      ),
      'alert': ((style) => StyledThemeData(dialog: style), ['Sure?']),
      'sheet': ((style) => StyledThemeData(sheet: style), ['content']),
      'toast': ((style) => StyledThemeData(toast: style), ['Saved']),
    };
    final opened = <String, void Function(BuildContext context)>{
      'alert': (context) => showStyledAlert<void>(
        context: context,
        title: 'Sure?',
        actions: const [StyledAlertAction('Yes')],
      ).ignore(),
      'sheet': (context) => showStyledSheet<void>(
        context: context,
        builder: (context) => const Text('content'),
      ).ignore(),
      'toast': (context) =>
          showStyledToast(context: context, message: 'Saved', duration: null),
    };

    for (final MapEntry(key: name, value: (theme, texts)) in cases.entries) {
      testWidgets('for the texts of a $name', (tester) async {
        for (final MapEntry(key: fill, value: style) in _fills.entries) {
          for (final isDark in [false, true]) {
            await tester.pumpWidget(const SizedBox());
            final open = opened[name];
            await tester.pumpWidget(
              app(
                isDark: isDark,
                theme: theme(style),
                open == null
                    ? components[name]!()
                    : Builder(
                        builder: (context) => StyledButton(
                          onPressed: () => open(context),
                          child: const Text('More'),
                        ),
                      ),
              ),
            );
            if (open != null || name == 'menu button') {
              await tester.tap(find.text('More'));
            } else if (name == 'secondary popover') {
              await tester.tap(find.text('Where is it?'));
            } else if (name == 'tooltip') {
              await tester.longPress(find.byType(StyledButton));
            }
            await tester.pumpAndSettle();
            final page = isDark ? const Color(0xFF121214) : paper;
            for (final text in texts) {
              final color = switch (find.text(text).evaluate().first.widget) {
                EditableText(:final style) => style.color!,
                _ => tester.textStyleOf(text).color!,
              };
              for (final behind in _behind(style, page)) {
                expect(
                  contrast(Color.alphaBlend(color, behind), behind),
                  greaterThanOrEqualTo(4.5),
                  reason:
                      '"$text" is hard to read on $fill, on a '
                      '${isDark ? 'dark' : 'light'} page',
                );
              }
            }
            if (name == 'tooltip') await tester.pump(const Duration(days: 1));
          }
        }
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('for a check mark, a dot and a thumb', (tester) async {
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
                  components['checkbox']!(),
                  components['radios']!(),
                  components['switch without a label']!(),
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

    testWidgets('and a color for the texts is never changed', (tester) async {
      const theme = StyledThemeData(
        button: Style(
          color: paper,
          textStyle: TextStyle(color: yellow),
        ),
        checkboxMark: Style(color: yellow),
        checkbox: Style(selected: Style(color: paper)),
        switchTrack: Style(color: paper),
        switchThumb: Style(color: yellow),
      );
      await tester.pumpWidget(
        app(
          theme: theme,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              components['button']!(),
              components['checkbox']!(),
              components['switch without a label']!(),
            ],
          ),
        ),
      );
      expect(tester.textStyleOf('Save').color, yellow);
      expect(tester.lookIn(find.byType(StyledCheckbox), 1).color, yellow);
      expect(tester.lookIn(find.byType(StyledSwitch), 1).color, yellow);
    });
  });

  group('With another color, you still see', () {
    const accent = StyledThemeData(accentColor: blue);

    testWidgets('what is chosen', (tester) async {
      await tester.pumpWidget(
        app(
          theme: accent,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final isOn in [false, true]) ...[
                StyledToggle(
                  selected: isOn,
                  onChanged: _nothing,
                  style: const Style(color: _lightGray),
                  child: const Text('Bold'),
                ),
                StyledCheckbox(
                  value: isOn,
                  onChanged: _nothing,
                  semanticLabel: 'News',
                  style: const Style(color: _lightGray),
                ),
                StyledSwitch(
                  value: isOn,
                  onChanged: _nothing,
                  semanticLabel: 'WiFi',
                  style: const Style(color: _lightGray),
                ),
              ],
            ],
          ),
        ),
      );
      for (final type in [StyledToggle, StyledCheckbox, StyledSwitch]) {
        final (off, on) = (find.byType(type).first, find.byType(type).last);
        expect(tester.lookIn(off).color, _lightGray, reason: '$type');
        expect(tester.lookIn(on).color, blue, reason: '$type');
      }
    });

    testWidgets('what is chosen, unless you say how it looks', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            accentColor: blue,
            checkbox: Style(selected: Style(color: green)),
          ),
          const StyledCheckbox(
            value: true,
            onChanged: _nothing,
            semanticLabel: 'News',
            style: Style(color: _lightGray),
          ),
        ),
      );
      expect(tester.lookIn(find.byType(StyledCheckbox)).color, green);
    });

    testWidgets('what can not be used', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            button: Style(disabled: Style(color: _lightGray)),
          ),
          const StyledButton(
            onPressed: null,
            style: Style(color: red, opacity: 0.9),
            child: Text('Save'),
          ),
        ),
      );
      final look = tester.lookIn(find.byType(StyledButton));
      expect(look.color, _lightGray);
      expect(look.opacity, 0.4);
    });

    testWidgets('what is wrong, with a border like yours', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            errorColor: red,
            fieldHelper: Style(textStyle: TextStyle(color: _middleGray)),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, style) in const [
                null,
                Style(side: BorderSide(color: ink, width: 3)),
                Style(
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: ink, width: 4),
                  ),
                ),
                Style(side: BorderSide.none),
                Style(
                  side: BorderSide(width: 3),
                  error: Style(side: BorderSide(color: yellow)),
                ),
              ].indexed)
                StyledTextField(
                  key: ValueKey(index),
                  errorText: 'Error $index',
                  style: style,
                ),
            ],
          ),
        ),
      );
      BorderSide? line(int index) => tester
          .looksIn(find.byKey(ValueKey(index)))
          .firstWhere((look) => look.side != null)
          .side;
      expect(line(0), const BorderSide(color: red, width: 1.5));
      expect(line(1), const BorderSide(color: red, width: 3));
      expect(line(2), const BorderSide(color: red, width: 4));
      expect(line(3), const BorderSide(color: red, width: 1.5));
      expect(line(4), const BorderSide(color: yellow));
      expect(tester.textStyleOf('Error 0').color, red);
    });

    testWidgets('the focus of a field, with a thicker border', (tester) async {
      Future<BorderSide?> focused({
        Style? inTheme,
        Style? own,
        String? error,
      }) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            theme: StyledThemeData(
              accentColor: blue,
              errorColor: red,
              textField: inTheme,
            ),
            StyledTextField(autofocus: true, style: own, errorText: error),
          ),
        );
        await tester.pump();
        return tester
            .looksIn(find.byType(StyledTextField))
            .firstWhere((look) => look.side != null)
            .side;
      }

      const line = Style(side: BorderSide(color: ink, width: 3));
      const green3 = BorderSide(color: green, width: 3);
      const greenFocus = Style(focused: Style(side: green3));
      expect(await focused(), const BorderSide(color: blue, width: 2));
      expect(
        await focused(inTheme: line),
        const BorderSide(color: blue, width: 4),
      );
      expect(await focused(inTheme: greenFocus), green3);
      expect(await focused(inTheme: line.merge(greenFocus)), green3);
      // This border is for a green one. The own one is something else.
      expect(
        await focused(inTheme: greenFocus, own: line),
        const BorderSide(color: blue, width: 4),
      );
      expect(
        // The focus is a ring around it then.
        await focused(own: line, error: 'No.'),
        const BorderSide(color: red, width: 3),
      );
    });

    testWidgets('the focus of a button, with any outline', (tester) async {
      Future<BorderSide?> focused(Style? style) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            StyledButton(
              onPressed: () {},
              style: style,
              child: const Text('Save'),
            ),
          ),
        );
        await tester.pressKey(LogicalKeyboardKey.tab);
        return tester.lookIn(find.byType(StyledButton)).outline;
      }

      const ring = BorderSide(color: ink, width: 2);
      const other = BorderSide(color: green, width: 4);
      expect(await focused(null), ring);
      expect(await focused(const Style(outline: other)), ring);
      expect(await focused(const Style(focused: Style(outline: other))), other);
    });
  });

  group('A mouse', () {
    Color? shade(WidgetTester tester, Type type) =>
        tester.lookIn(find.byType(type)).overlayColor;

    testWidgets('changes everything that has no style for that', (
      tester,
    ) async {
      for (final color in [paper, ink, yellow, blue]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            StyledButton(
              onPressed: () {},
              style: Style(color: color),
              child: const Text('Save'),
            ),
          ),
        );
        expect(shade(tester, StyledButton), isNull);
        final mouse = await tester.hover(find.byType(StyledButton));
        expect(shade(tester, StyledButton), isNotNull);
        await mouse.down(tester.getCenter(find.byType(StyledButton)));
        await tester.pump();
        expect(shade(tester, StyledButton)!.a, closeTo(0.16, 0.01));
        await mouse.up();
        await mouse.removePointer();
      }
    });

    testWidgets('only does what the style for it says', (tester) async {
      await tester.pumpWidget(
        app(
          StyledButton(
            onPressed: () {},
            style: const Style(
              color: blue,
              hovered: Style(color: green),
              pressed: Style(color: red),
            ),
            child: const Text('Save'),
          ),
        ),
      );
      final mouse = await tester.hover(find.byType(StyledButton));
      expect(tester.lookIn(find.byType(StyledButton)).color, green);
      expect(shade(tester, StyledButton), isNull);
      await mouse.down(tester.getCenter(find.byType(StyledButton)));
      await tester.pump();
      expect(tester.lookIn(find.byType(StyledButton)).color, red);
      expect(shade(tester, StyledButton), isNull);
      await mouse.up();
    });

    testWidgets('does something else if the color is another one', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            button: Style(
              color: blue,
              hovered: Style(color: _navy),
            ),
          ),
          StyledButton(
            onPressed: () {},
            style: const Style(color: red),
            child: const Text('Save'),
          ),
        ),
      );
      await tester.hover(find.byType(StyledButton));
      expect(tester.lookIn(find.byType(StyledButton)).color, red);
      expect(shade(tester, StyledButton), isNotNull);
    });

    testWidgets('also changes what is chosen', (tester) async {
      Future<void> pump(Style selected) => tester.pumpWidget(
        app(
          StyledToggle(
            selected: true,
            onChanged: _nothing,
            style: Style(
              hovered: const Style(color: _lightGray),
              selected: selected,
            ),
            child: const Text('Bold'),
          ),
        ),
      );
      await pump(const Style(color: green));
      await tester.hover(find.byType(StyledToggle));
      expect(tester.lookIn(find.byType(StyledToggle)).color, green);
      expect(shade(tester, StyledToggle), isNotNull);
      await pump(
        const Style(
          color: green,
          hovered: Style(color: blue),
        ),
      );
      expect(tester.lookIn(find.byType(StyledToggle)).color, blue);
      expect(shade(tester, StyledToggle), isNull);
    });

    testWidgets('and the focus can look the same in a menu', (tester) async {
      const look = Style(color: yellow);
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            menuItem: Style(
              hovered: look,
              focused: look,
              pressed: Style(color: green),
            ),
          ),
          components['menu button']!(),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      final item = find.text('Delete');
      Style shown() => tester
          .widgetList<StyledContainer>(
            find.ancestor(of: item, matching: find.byType(StyledContainer)),
          )
          .firstWhere((box) => box.style.color != null)
          .style;
      final mouse = await tester.hover(item);
      expect(shown().color, yellow);
      expect(shown().overlayColor, isNull);
      await mouse.down(tester.getCenter(item));
      await tester.pump();
      expect(shown().color, green);
      expect(shown().overlayColor, isNull);
      await mouse.cancel();
    });
  });

  testWidgets('A secondary button has the form of a button', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          button: Style(
            color: blue,
            minHeight: 60,
            shape: StadiumBorder(),
            textStyle: TextStyle(color: yellow, fontSize: 20),
            hovered: Style(color: green, shape: BeveledRectangleBorder()),
          ),
          secondaryButton: Style(color: _lightGray),
        ),
        StyledButton.secondary(onPressed: () {}, child: const Text('Cancel')),
      ),
    );
    Style look() => tester.lookIn(find.byType(StyledButton));
    expect(look().color, _lightGray);
    expect(look().minHeight, 60);
    expect(look().shape, const StadiumBorder());
    expect(tester.textStyleOf('Cancel').fontSize, 20);
    expect(tester.textStyleOf('Cancel').color, ink);
    await tester.hover(find.byType(StyledButton));
    expect(look().color, _lightGray);
    expect(look().shape, const BeveledRectangleBorder());
  });

  testWidgets('A destructive button has the form of a button', (tester) async {
    Future<void> delete({required bool isDark}) => tester.pumpWidget(
      app(
        key: ValueKey(isDark),
        isDark: isDark,
        theme: const StyledThemeData(
          button: Style(
            color: blue,
            shape: StadiumBorder(),
            shadows: [BoxShadow(color: blue, blurRadius: 9)],
            textStyle: TextStyle(color: yellow, fontSize: 20),
          ),
        ),
        StyledButton.destructive(onPressed: () {}, child: const Text('Delete')),
      ),
    );
    for (final isDark in [false, true]) {
      await delete(isDark: isDark);
      final Style(:color, :shape, :shadows) = tester.lookIn(
        find.byType(StyledButton),
      );
      expect(color, isDark ? _lightRed : _darkRed);
      expect(shape, const StadiumBorder());
      expect(shadows, isNull);
      final text = tester.textStyleOf('Delete');
      expect(text.fontSize, 20);
      expect(contrast(text.color!, color!), greaterThan(4.5));
    }
  });

  group('An error', () {
    for (final (page, surface, color) in [
      ('a white page', paper, null),
      ('a dark page', const Color(0xFF121214), null),
      // Neither of the usual colors is easy to read on these.
      ('a gray page', const Color(0xFFB8B8C0), null),
      ('a green board', const Color(0xFF2B3A34), null),
      ('a white page, in yellow', paper, yellow),
    ]) {
      testWidgets('can be read on $page, and stays colorful', (tester) async {
        final isDark = surface.computeLuminance() < 0.2;
        await tester.pumpWidget(
          app(
            isDark: isDark,
            theme: StyledThemeData(surfaceColor: surface, errorColor: color),
            const StyledTextField(labelText: 'Name', errorText: 'Too short'),
          ),
        );
        final shown = tester.textStyleOf('Too short').color!;
        expect(contrast(shown, surface), greaterThan(4.5));
        expect(shown.r - shown.b, greaterThan(0.2));
      });
    }

    testWidgets('has its color in a menu, too', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            errorColor: red,
            menuItem: Style(textStyle: TextStyle(color: blue)),
          ),
          StyledMenuButton(
            items: [
              StyledMenuItem('Rename', onPressed: () {}),
              StyledMenuItem('Delete', onPressed: () {}, isDestructive: true),
              StyledMenuItem(
                'Forget',
                onPressed: () {},
                isDestructive: true,
                style: const Style(textStyle: TextStyle(color: green)),
              ),
            ],
            child: const Text('More'),
          ),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(tester.textStyleOf('Rename').color, blue);
      expect(tester.textStyleOf('Delete').color, red);
      expect(tester.textStyleOf('Forget').color, green);
    });
  });

  testWidgets('A hint is paler than a text, but can be read', (tester) async {
    for (final fill in [paper, _lightGray, yellow, _navy, _lilac]) {
      await tester.pumpWidget(
        app(
          key: ValueKey(fill),
          StyledTextField(
            hintText: 'you@example.com',
            style: Style(color: fill),
          ),
        ),
      );
      final hint = Color.alphaBlend(
        tester.textStyleOf('you@example.com').color!,
        fill,
      );
      final text = tester
          .widget<EditableText>(find.byType(EditableText))
          .style
          .color!;
      expect(contrast(hint, fill), greaterThan(4.5), reason: '$fill');
      expect(
        contrast(hint, fill),
        lessThan(contrast(text, fill) * 0.8),
        reason: '$fill',
      );
    }
  });

  testWidgets('Several chosen segments look like one', (tester) async {
    const indicator = Style(
      color: green,
      side: BorderSide(color: ink, width: 2),
      shape: StadiumBorder(),
    );
    Future<(Style, Rect)> chosen(Widget button) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(theme: const StyledThemeData(segmentIndicator: indicator), button),
      );
      final box = find.byWidgetPredicate(
        (widget) =>
            widget is StyledContainer &&
            !widget.hidden &&
            widget.style.color == green,
      );
      return (tester.widget<StyledContainer>(box).style, tester.getRect(box));
    }

    const options = {'day': Text('Day'), 'week': Text('Week')};
    for (final own in [null, const Style(side: BorderSide(width: 3))]) {
      final (one, place) = await chosen(
        StyledSegmentedButton(
          options: options,
          value: 'day',
          onChanged: _nothing,
          indicatorStyle: own,
        ),
      );
      final (several, places) = await chosen(
        StyledSegmentedButton.multiple(
          options: options,
          values: const {'day'},
          onChanged: _nothing,
          indicatorStyle: own,
        ),
      );
      expect(several, one);
      expect(places, place);
      expect(one.side, (own ?? indicator).side);
    }
  });
}

void _nothing(Object? value) {}
