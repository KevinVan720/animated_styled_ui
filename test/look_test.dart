import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

const _lightGray = Color(0xFFE4E4E7), _middleGray = Color(0xFF7C7C85);
const _navy = Color(0xFF0B1030), _lilac = Color(0xFFC4B5FD);

/// The colors of an error without any theme.
const _darkRed = Color(0xFFDC2626), _lightRed = Color(0xFFF87171);

void main() {
  group('One color is enough', () {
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
              componentNamed('button'),
              componentNamed('checkbox'),
              componentNamed('switch without a label'),
            ],
          ),
        ),
      );
      expect(tester.textStyleOf('Save').color, yellow);
      expect(tester.lookIn(find.byType(StyledCheckbox), 1).color, yellow);
      expect(tester.lookIn(find.byType(StyledSwitch), 1).color, yellow);
    });
  });

  group('An accent color', () {
    // The usual blue of iOS, Tailwind and Material, and some others. On most of
    // them, black has a little more contrast.
    const strong = [
      Color(0xFF007AFF),
      Color(0xFF3B82F6),
      Color(0xFF2196F3),
      Color(0xFF6366F1),
      Color(0xFFEF4444),
      Color(0xFFD9480F),
    ];
    const light = [yellow, Color(0xFF22C55E), Color(0xFFF59E0B)];

    Widget controls() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StyledButton(onPressed: () {}, child: const Text('Save')),
        StyledButton.plain(onPressed: () {}, child: const Text('Skip')),
        StyledCheckbox(value: true, onChanged: (_) {}),
        RadioGroup<int>(
          groupValue: 1,
          onChanged: (_) {},
          child: const StyledRadio(value: 1),
        ),
        StyledSwitch(value: true, onChanged: (_) {}),
      ],
    );

    /// The colors of everything on the accent color.
    List<Color> onAccent(WidgetTester tester) => [
      tester.textStyleOf('Save').color!,
      for (final type in [StyledCheckbox, StyledRadio<int>, StyledSwitch])
        tester.lookIn(find.byType(type), 1).color!,
    ];

    Future<void> show(
      WidgetTester tester,
      StyledThemeData theme, {
      bool isDark = false,
    }) => tester.pumpWidget(
      app(key: UniqueKey(), isDark: isDark, theme: theme, controls()),
    );

    testWidgets('has white texts and marks if it is strong', (tester) async {
      for (final isDark in [false, true]) {
        for (final color in strong) {
          await show(
            tester,
            StyledThemeData(accentColor: color),
            isDark: isDark,
          );
          expect(onAccent(tester), everyElement(paper), reason: '$color');
        }
        for (final color in light) {
          await show(
            tester,
            StyledThemeData(accentColor: color),
            isDark: isDark,
          );
          for (final mark in onAccent(tester)) {
            expect(contrast(mark, color), greaterThan(7), reason: '$color');
          }
        }
      }
    });

    testWidgets('has whatever is easier to see for somebody who needs that', (
      tester,
    ) async {
      tester.wantContrast();
      for (final color in [...strong, ...light]) {
        await show(tester, StyledThemeData(accentColor: color));
        for (final mark in onAccent(tester)) {
          expect(contrast(mark, color), greaterThan(4.5), reason: '$color');
        }
      }
    });

    testWidgets('keeps its hue in texts, and gets darker or lighter there', (
      tester,
    ) async {
      double hueOf(Color color) => HSLColor.fromColor(color).hue;
      double between(Color a, Color b) {
        final way = (hueOf(a) - hueOf(b)).abs();
        return way > 180 ? 360 - way : way;
      }

      for (final isDark in [false, true]) {
        final page = isDark ? const Color(0xFF121214) : paper;
        for (final color in [...strong, if (isDark) ...light]) {
          await show(
            tester,
            StyledThemeData(accentColor: color),
            isDark: isDark,
          );
          final shown = tester.textStyleOf('Skip').color!;
          final reason = '$color, dark: $isDark';
          expect(contrast(shown, page), greaterThan(4.5), reason: reason);
          expect(between(shown, color), lessThan(9), reason: reason);
          expect(
            HSVColor.fromColor(shown).saturation,
            greaterThan(0.25),
            reason: reason,
          );
        }
      }
      // This would be brown.
      await show(tester, const StyledThemeData(accentColor: yellow));
      expect(tester.textStyleOf('Skip').color, ink);
    });

    testWidgets('can have a color for the texts on it', (tester) async {
      const orange = Color(0xFFF97316);
      const theme = StyledThemeData(accentColor: orange, onAccentColor: paper);
      await show(tester, theme);
      expect(onAccent(tester), everyElement(paper));
      // Without that one, they are dark.
      await show(tester, const StyledThemeData(accentColor: orange));
      expect(onAccent(tester), everyElement(isNot(paper)));

      // It doesn't belong to any other accent color.
      const inside = StyledThemeData(accentColor: yellow);
      await tester.pumpWidget(
        app(
          key: UniqueKey(),
          theme: theme,
          StyledTheme(data: inside, child: controls()),
        ),
      );
      expect(onAccent(tester), everyElement(isNot(paper)));
      await show(tester, theme.merge(inside));
      expect(onAccent(tester), everyElement(isNot(paper)));
      await show(tester, theme.merge(const StyledThemeData(cornerRadius: 3)));
      expect(onAccent(tester), everyElement(paper));
    });

    for (final name in components.keys) {
      testWidgets('has the same texts everywhere: $name', (tester) async {
        // Nobody would choose this one without being asked.
        const orange = Color(0xFFF97316), odd = Color(0xFF3F0D5C);
        await showComponent(
          tester,
          name,
          (page) => app(
            theme: const StyledThemeData(
              accentColor: orange,
              onAccentColor: odd,
            ),
            page,
          ),
        );
        for (final part in tester.widgetList<Part>(find.byType(Part))) {
          if (part.look.color != orange) continue;
          // Some hold the space for another text, and nobody sees them.
          final text = part.look.textStyle?.color;
          expect(text?.a == 0 ? null : text, anyOf(isNull, odd));
        }
        for (final text in find.byType(RichText).evaluate()) {
          final box = text.findAncestorWidgetOfExactType<Part>();
          if (box?.look.color != orange) continue;
          final color =
              (text.renderObject! as RenderParagraph).text.style!.color!;
          if (color.a > 0) expect(color, odd, reason: '${text.widget}');
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }
  });

  group('In a pale text', () {
    testWidgets('a control has the usual colors', (tester) async {
      for (final color in [null, const Color(0xFF6B7280)]) {
        for (final accent in [null, blue]) {
          await tester.pumpWidget(
            app(
              key: UniqueKey(),
              theme: StyledThemeData(
                accentColor: accent,
                listTileSubtitle: Style(textStyle: TextStyle(color: color)),
              ),
              StyledListTile(
                title: const Text('Volume'),
                subtitle: Column(
                  children: [
                    const Text('Of the music'),
                    StyledSlider(
                      value: 0.5,
                      onChanged: (_) {},
                      semanticLabel: 'Volume',
                    ),
                    StyledButton(onPressed: () {}, child: const Text('Mute')),
                  ],
                ),
              ),
            ),
          );
          expect(tester.textStyleOf('Of the music').color, isNot(ink));
          expect(
            tester.lookIn(find.byType(StyledSlider), 1).color,
            accent ?? ink,
          );
          expect(tester.lookIn(find.byType(StyledButton)).color, accent ?? ink);
        }
      }
    });

    testWidgets('of another hue, it has that color', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            listTileSubtitle: Style(textStyle: TextStyle(color: green)),
          ),
          StyledListTile(
            title: const Text('Volume'),
            subtitle: StyledButton(onPressed: () {}, child: const Text('Mute')),
          ),
        ),
      );
      expect(tester.lookIn(find.byType(StyledButton)).color, green);
    });

    testWidgets('a badge still knows whether the page is dark', (tester) async {
      for (final (page, text, shown) in const [
        (Color(0xFF0F172A), Color(0xFFE2E8F0), _lightRed),
        (Color(0xFF18181B), Color(0xFFD4D4D8), _lightRed),
        // This gray alone could be on both.
        (Color(0xFF18181B), Color(0xFFA1A1AA), _lightRed),
        (Color(0xFFF8FAFC), Color(0xFF334155), _darkRed),
        (Color(0xFFFFFFFF), Color(0xFF71717A), _darkRed),
      ]) {
        await tester.pumpWidget(
          StyledApp(
            key: UniqueKey(),
            theme: StyledThemeData(
              pageColor: page,
              textStyle: TextStyle(color: text),
            ),
            home: StyledScaffold(
              footer: StyledNavigationBar(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                destinations: const [
                  StyledDestination(
                    icon: StyledBadge(
                      count: 2,
                      child: SizedBox.square(dimension: 24),
                    ),
                    label: 'Home',
                  ),
                  StyledDestination(
                    icon: StyledBadge(
                      count: 3,
                      child: SizedBox.square(dimension: 24),
                    ),
                    label: 'More',
                  ),
                ],
              ),
              body: const SizedBox(),
            ),
          ),
        );
        for (final count in ['2', '3']) {
          final box = tester.widget<MovingBox>(
            find
                .ancestor(
                  of: find.text(count),
                  matching: find.byType(MovingBox),
                )
                .first,
          );
          expect(box.style.color, shown, reason: '$count on $page');
        }
      }
      await tester.pumpWidget(const SizedBox());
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

    testWidgets('the focus of a field, with any accent color', (tester) async {
      for (final isDark in [false, true]) {
        for (final accent in [blue, red, yellow, const Color(0xFFF97316)]) {
          await tester.pumpWidget(
            StyledApp(
              key: UniqueKey(),
              theme: StyledThemeData(accentColor: accent),
              brightness: isDark ? Brightness.dark : Brightness.light,
              home: const StyledTextField(autofocus: true),
            ),
          );
          await tester.pumpAndSettle();
          final field = find.byType(StyledTextField);
          final BorderSide(:color, :width) = tester
              .looksIn(field)
              .firstWhere((look) => look.side != null)
              .side!;
          final page = isDark ? const Color(0xFF121214) : paper;
          expect(width, 2);
          expect(contrast(color, page), greaterThanOrEqualTo(4.5));
        }
      }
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
      // Only the width shows the focus of one with the same color.
      expect(
        await focused(
          inTheme: const Style(side: BorderSide(color: blue)),
        ),
        const BorderSide(color: blue, width: 3),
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

    testWidgets('which card is chosen, with a thicker border', (tester) async {
      Future<BorderSide?> chosen({Style? inTheme, Style? own}) async {
        await tester.pumpWidget(
          app(
            theme: StyledThemeData(accentColor: blue, card: inTheme),
            StyledCard(
              selected: true,
              style: own,
              child: const Text('Every month'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return tester.lookIn(find.byType(StyledCard)).side;
      }

      // It can have the color that it has when it is chosen.
      const line = Style(side: BorderSide(color: blue, width: 3));
      const green1 = BorderSide(color: green);
      expect(await chosen(), const BorderSide(color: blue, width: 2));
      expect(
        await chosen(inTheme: const Style(side: BorderSide.none)),
        const BorderSide(color: blue, width: 2),
      );
      expect(
        await chosen(inTheme: line),
        const BorderSide(color: blue, width: 4),
      );
      expect(
        await chosen(
          inTheme: line,
          own: const Style(
            side: BorderSide(
              color: ink,
              width: 5,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
        ),
        const BorderSide(
          color: blue,
          width: 6,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      );
      // Whoever says what it looks like gets that.
      const greenChosen = Style(selected: Style(side: green1));
      expect(await chosen(inTheme: greenChosen), green1);
      expect(await chosen(inTheme: greenChosen, own: line), green1);
    });

    testWidgets('that something without a border is chosen', (tester) async {
      late Style look;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) {
              look = lookOf(
                context,
                base: BaseLook.of(context),
                // Such as a step: it gets a color once it is done.
                plain: const Style(
                  side: BorderSide(color: ink),
                  selected: Style(color: blue, side: BorderSide.none),
                ),
                part: (theme) => null,
                own: const Style(side: BorderSide(color: red, width: 3)),
                states: const {WidgetState.selected},
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(look.side, BorderSide.none);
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
      // Otherwise, it would look the same without the focus.
      expect(
        await focused(const Style(outline: ring)),
        ring.copyWith(width: 4),
      );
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
          componentNamed('menu button'),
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
              StyledMenuItem(label: 'Rename', onPressed: () {}),
              StyledMenuItem(
                label: 'Delete',
                onPressed: () {},
                isDestructiveAction: true,
              ),
              StyledMenuItem(
                label: 'Forget',
                onPressed: () {},
                isDestructiveAction: true,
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

  testWidgets('A toggle looks the same in a group', (tester) async {
    Future<(Style, Size)> chosen(Widget button) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            toggle: Style(
              shape: StadiumBorder(),
              selected: Style(color: green),
            ),
          ),
          button,
        ),
      );
      final box = find.byWidgetPredicate(
        (widget) => widget is StyledContainer && widget.style.color == green,
      );
      return (tester.widget<StyledContainer>(box).style, tester.getSize(box));
    }

    final alone = await chosen(
      const StyledToggle(
        selected: true,
        onChanged: _nothing,
        child: Text('Day'),
      ),
    );
    final inGroup = await chosen(
      const StyledToggleGroup(
        options: {'day': Text('Day'), 'week': Text('Week')},
        values: {'day'},
        onChanged: _nothing,
      ),
    );
    final (look, size) = alone;
    // A finger needs that, and there is no space around it that it could tap.
    expect(inGroup, (look.merge(const Style(minWidth: 40)), size));
  });
}

void _nothing(Object? value) {}
