import 'dart:ui' show ColorSpace;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/groups/fields.dart';
import 'support/pixels.dart';

const _middleGray = Color(0xFF7C7C85), _strongBlue = Color(0xFF3B82F6);
const _navy = Color(0xFF0B1030), _lilac = Color(0xFFC4B5FD);

/// An accent color. It is dark enough for a text on white.
const _blue = Color(0xFF1D4ED8);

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

/// A theme in which everything that is filled or marked has this [color]. If it
/// is white, the texts on it are blue.
StyledThemeData _allIn(Color color) => StyledThemeData(
  accentColor: color,
  onAccentColor: color == paper ? _blue : null,
  infoColor: color,
  successColor: color,
  warningColor: color,
  errorColor: color,
);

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

  // Nobody can see something blue on that blue. So it looks as if the accent
  // color were that of the texts.
  for (final MapEntry(key: name, value: build) in components.entries) {
    testWidgets('On the accent color, all of it can be seen: $name', (
      tester,
    ) async {
      // In a card, and on a page.
      for (final around in <Widget Function(Widget child)>[
        (child) => StyledCard(
          style: const Style(color: _blue),
          child: child,
        ),
        (child) => child,
      ]) {
        Future<Pixels> look(Color color) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            pictured(
              app(
                theme: _allIn(color).merge(
                  const StyledThemeData(pageColor: _blue, surfaceColor: _blue),
                ),
                DefaultTextStyle.merge(
                  style: const TextStyle(color: paper),
                  child: RestingTextStyle(
                    style: const TextStyle(color: paper),
                    child: around(build()),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 2));
          return exactPicture(tester);
        }

        expect((await look(_blue)).differencesTo(await look(paper)), 0);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }

  // The same is true if something has that color itself.
  for (final MapEntry(key: name, value: part) in parts.entries) {
    if (part.kind != PartKind.box) continue;
    // What shows which one is chosen isn't in it.
    if (const {'tab', 'navigationItem'}.contains(name)) continue;
    testWidgets('In a $name with the accent color, all of it can be seen', (
      tester,
    ) async {
      final box = find.byWidgetPredicate(
        (widget) => widget is StyledContainer && widget.style.color == _blue,
      );
      Rect? place;
      Future<Pixels> look(Color color) async {
        await tester.pumpWidget(const SizedBox());
        await showComponent(
          tester,
          part.component,
          (page) => pictured(
            app(
              theme: themeOf({name: const Style(color: _blue)})
                  .merge(_allIn(color)),
              page,
            ),
          ),
        );
        // The first time, nothing else has that color.
        place ??= tester.getRect(box.first);
        return (await exactPicture(tester)).cut(place!);
      }

      final right = await look(paper);
      expect((await look(_blue)).differencesTo(right), 0);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('The other colors of a theme can be seen on them, too', (
    tester,
  ) async {
    final colored = <(StyledTone, StyledThemeData Function(Color color))>[
      (StyledTone.info, (color) => StyledThemeData(infoColor: color)),
      (StyledTone.success, (color) => StyledThemeData(successColor: color)),
      (StyledTone.warning, (color) => StyledThemeData(warningColor: color)),
      (StyledTone.error, (color) => StyledThemeData(errorColor: color)),
    ];
    for (final (tone, theme) in colored) {
      for (final (component, build) in <(String, Widget Function())>[
        ('badge', () => StyledBadge(count: 1, tone: tone)),
        ('tag', () => StyledTag(label: 'A', tone: tone)),
        ('banner', () => StyledBanner(message: 'A', tone: tone)),
        if (tone == StyledTone.error)
          (
            'button',
            () => StyledButton.destructive(
              onPressed: () {},
              child: const Text('A'),
            ),
          ),
      ]) {
        Future<Pixels> look(Color color) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            pictured(
              app(
                theme: theme(color),
                StyledCard(
                  style: const Style(color: _blue),
                  child: build(),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 2));
          return exactPicture(tester);
        }

        final right = await look(paper), reason = '$component, ${tone.name}';
        expect((await look(_blue)).differencesTo(right), 0, reason: reason);
        final others = (await look(red)).differencesTo(right);
        expect(others, isPositive, reason: reason);
      }
    }
  });

  testWidgets('A mark with a color of its own can be seen there, too', (
    tester,
  ) async {
    void nothing([Object? _]) {}
    final marked = <String, (Widget, StyledThemeData)>{
      'checkbox': (
        StyledCheckbox(value: true, onChanged: nothing, semanticLabel: 'A'),
        const StyledThemeData(checkboxMark: Style(color: paper)),
      ),
      'radio button': (
        StyledRadioGroup.custom(
          value: 1,
          onChanged: nothing,
          semanticLabel: 'A',
          child: const StyledRadio(value: 1, semanticLabel: 'A'),
        ),
        const StyledThemeData(radioMark: Style(color: paper)),
      ),
      'switch': (
        StyledSwitch(value: true, onChanged: nothing, semanticLabel: 'A'),
        const StyledThemeData(switchThumb: Style(color: paper)),
      ),
    };
    for (final MapEntry(key: name, value: (widget, theme)) in marked.entries) {
      for (final color in [_blue, red]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            theme: theme.merge(const StyledThemeData(accentColor: _blue)),
            StyledCard(
              style: Style(color: color),
              child: widget,
            ),
          ),
        );
        final [_, box, mark, ...] = tester.looksIn(find.byType(StyledCard));
        expect(mark.color, paper, reason: name);
        // It is white, so the box around it can't be.
        expect(box.color, _blue, reason: '$name on $color');
      }
    }

    // This one can be seen on white.
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          accentColor: _blue,
          switchThumb: Style(color: red),
        ),
        StyledCard(
          style: const Style(color: _blue),
          child: StyledSwitch(
            value: true,
            onChanged: nothing,
            semanticLabel: 'A',
          ),
        ),
      ),
    );
    final [_, track, thumb, ...] = tester.looksIn(find.byType(StyledCard));
    expect((track.color, thumb.color), (paper, red));
  });

  testWidgets('So can a text with a color of its own', (tester) async {
    void nothing([Object? _]) {}
    const white = Style(textStyle: TextStyle(color: paper));
    final texts = <String, (Widget, StyledThemeData)>{
      'button': (
        StyledButton(onPressed: nothing, child: const Text('A')),
        const StyledThemeData(button: white),
      ),
      'chip': (
        StyledChip(label: 'A', selected: true, onSelected: nothing),
        const StyledThemeData(chip: Style(selected: white)),
      ),
      'page': (
        StyledPagination(page: 0, pageCount: 1, onPageChanged: nothing),
        const StyledThemeData(pageButton: Style(selected: white)),
      ),
    };
    for (final MapEntry(key: name, value: (widget, theme)) in texts.entries) {
      for (final (own, fill) in [(null, _blue), (yellow, yellow)]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            theme: theme.merge(
              StyledThemeData(
                accentColor: _blue,
                button: own == null ? null : Style(color: own),
                chip: own == null ? null : Style(selected: Style(color: own)),
                pageButton: own == null
                    ? null
                    : Style(selected: Style(color: own)),
              ),
            ),
            StyledCard(
              style: const Style(color: _blue),
              child: widget,
            ),
          ),
        );
        final colors = [
          for (final look in tester.looksIn(find.byType(StyledCard)).skip(1))
            if (look.color case final color? when color.a == 1) color,
        ];
        // What somebody has chosen is there, whatever that is.
        expect(colors, everyElement(fill), reason: name);
        expect(colors, isNotEmpty, reason: name);
      }
    }
  });

  testWidgets('What somebody has given a button stays', (tester) async {
    const own = Style(
      color: paper,
      textStyle: TextStyle(color: yellow),
    );
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(accentColor: _blue),
        StyledCard(
          style: const Style(color: _blue),
          child: StyledButton(
            onPressed: () {},
            style: own,
            child: const Text('A'),
          ),
        ),
      ),
    );
    expect(tester.lookIn(find.byType(StyledButton)).color, paper);
    expect(tester.textStyleOf('A').color, yellow);
  });

  testWidgets('In another box in there, a button has the accent color', (
    tester,
  ) async {
    final button = StyledButton(onPressed: () {}, child: const Text('A'));
    for (final box in [
      StyledCard(
        style: const Style(color: paper),
        child: button,
      ),
      // One that this package doesn't know, with texts that fit it.
      ColoredBox(
        color: paper,
        child: DefaultTextStyle(
          style: const TextStyle(color: ink),
          child: button,
        ),
      ),
    ]) {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(accentColor: _blue),
          StyledCard(
            style: const Style(color: _blue),
            child: box,
          ),
        ),
      );
      expect(tester.lookIn(find.byType(StyledButton)).color, _blue);
    }
  });

  testWidgets('It knows it if a box around it gets the accent color', (
    tester,
  ) async {
    // Nothing else changes for the button, because the box closest to it stays
    // the same.
    final box = StyledCard(
      style: const Style(color: Color(0xFF2F62E6)),
      child: StyledButton(onPressed: () {}, child: const Text('A')),
    );
    for (final (color, fill) in [(paper, _blue), (_blue, paper)]) {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(accentColor: _blue),
          StyledCard(
            style: Style(color: color),
            child: box,
          ),
        ),
      );
      expect(tester.lookIn(find.byType(StyledButton)).color, fill);
    }
  });

  testWidgets('Only the same color is hidden in a box', (tester) async {
    Future<Style> button(Color box, {Color accent = _blue}) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          theme: StyledThemeData(accentColor: accent),
          StyledCard(
            style: Style(color: box),
            child: StyledButton(onPressed: () {}, child: const Text('A')),
          ),
        ),
      );
      return tester.lookIn(find.byType(StyledButton));
    }

    // The colors of a screen have steps, and some differ only by one.
    expect((await button(const Color(0xFF1D4FD8))).color, paper);
    expect((await button(const Color(0xFF274FD8))).color, _blue);
    // A pale button on a white page is there on purpose.
    const pale = Color(0xFFEEF2FF);
    expect((await button(paper, accent: pale)).color, pale);
    // So is one without a color.
    const none = Color(0x00000000);
    for (final box in [paper, ink]) {
      expect((await button(box, accent: none)).color, none);
    }
  });

  testWidgets('A button on the accent color can be read', (tester) async {
    for (final color in [
      _blue,
      _strongBlue,
      _middleGray,
      yellow,
      _lilac,
      ink,
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          theme: StyledThemeData(accentColor: color, errorColor: color),
          StyledCard(
            style: Style(color: color),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledButton(onPressed: () {}, child: const Text('Add')),
                StyledButton.destructive(
                  onPressed: () {},
                  child: const Text('Delete'),
                ),
              ],
            ),
          ),
        ),
      );
      for (final text in ['Add', 'Delete']) {
        final button = find.ancestor(
          of: find.text(text),
          matching: find.byType(StyledButton),
        );
        final fill = tester.lookIn(button).color!;
        final letters = tester.textStyleOf(text).color!;
        expect(
          contrast(fill, color),
          greaterThanOrEqualTo(3),
          reason: '$color',
        );
        expect(isReadable(letters, fill), isTrue, reason: '$text on $color');
      }
    }
  });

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
