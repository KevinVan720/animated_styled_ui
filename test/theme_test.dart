import 'dart:convert';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/pixels.dart';

final _dots = RawGlyphs.text(const {RawGlyph.more: '...'});

void main() {
  test('A theme can be saved and loaded', () {
    // Each style is different, so none can take the place of another one.
    final names = [...kinds.keys, ...parts.keys];
    final json = {
      'accentColor': '#1d4ed8',
      'onAccentColor': '#facc15',
      'surfaceColor': '#ffffff',
      'errorColor': '#b91c1c',
      'cornerRadius': 12.0,
      for (final (index, name) in names.indexed)
        name: {'minHeight': index + 1.0},
    };
    final theme = StyledThemeData.fromJson(json);
    expect(theme.accentColor, blue);
    expect(theme.onAccentColor, yellow);
    expect(theme.surfaceColor, paper);
    expect(theme.errorColor, red);
    expect(theme.cornerRadius, 12);
    // Every field is one of the properties that you see in the inspector.
    final fields = {
      for (final node in theme.toDiagnosticsNode().getProperties())
        node.name!: (node as DiagnosticsProperty).value,
    };
    for (final (index, name) in names.indexed) {
      expect((fields[name] as Style?)?.minHeight, index + 1, reason: name);
    }
    final saved = theme.toJson();
    expect(saved.keys.toSet(), json.keys.toSet());
    expect(StyledThemeData.fromJson(saved), theme);
    expect(StyledThemeData.fromJson(saved).hashCode, theme.hashCode);
  });

  group('What a theme has for a whole app', () {
    const theme = StyledThemeData(
      pageColor: ink,
      infoColor: blue,
      successColor: green,
      warningColor: yellow,
      chartColors: [blue, red],
      textStyle: TextStyle(fontSize: 15, color: paper),
      density: RawDensity(horizontal: -2, vertical: 1),
      popupsMorph: true,
    );

    test('can be saved and loaded', () {
      final saved = jsonDecode(jsonEncode(theme.toJson()));
      final loaded = StyledThemeData.fromJson(saved as Map<String, dynamic>);
      expect(loaded, theme);
      expect(loaded.hashCode, theme.hashCode);
      expect(loaded.density, const RawDensity(horizontal: -2, vertical: 1));
      expect(loaded.popupsMorph, isTrue);
      expect(loaded.chartColors, [blue, red]);
    });

    test('can lie on top of another theme', () {
      expect(const StyledThemeData().merge(theme), theme);
      expect(theme.merge(const StyledThemeData()), theme);
      final both = theme.merge(
        const StyledThemeData(
          pageColor: paper,
          chartColors: [green],
          textStyle: TextStyle(fontSize: 18),
          density: RawDensity.compact,
          popupsMorph: false,
        ),
      );
      expect(both.pageColor, paper);
      expect(both.infoColor, blue);
      expect(both.chartColors, [green]);
      expect(both.textStyle, const TextStyle(fontSize: 18, color: paper));
      expect(both.density, RawDensity.compact);
      expect(both.popupsMorph, isFalse);
    });

    test('makes it another theme', () {
      for (final other in [
        const StyledThemeData(pageColor: paper),
        const StyledThemeData(infoColor: red),
        const StyledThemeData(successColor: red),
        const StyledThemeData(warningColor: red),
        const StyledThemeData(chartColors: [red]),
        const StyledThemeData(textStyle: TextStyle(fontSize: 20)),
        const StyledThemeData(density: RawDensity.comfortable),
        const StyledThemeData(popupsMorph: false),
        StyledThemeData(glyphs: _dots),
      ]) {
        expect(theme.merge(other), isNot(theme));
        expect(theme.merge(other), theme.merge(other));
      }
    });
  });

  test('Every style in a theme belongs to a component', skip: isOnlyOne, () {
    final fields = {
      for (final node
          in const StyledThemeData().toDiagnosticsNode().getProperties())
        node.name!,
    };
    expect(fields, containsAll(parts.keys));
    expect(fields.difference(parts.keys.toSet()), {
      'accentColor',
      'onAccentColor',
      'pageColor',
      'surfaceColor',
      'infoColor',
      'successColor',
      'warningColor',
      'errorColor',
      'chartColors',
      'cornerRadius',
      'textStyle',
      'density',
      'popupsMorph',
      'glyphs',
      'motion',
      ...kinds.keys,
    });
  });

  test('A theme also saves its motion', () {
    for (final motion in [
      StyleMotion.none,
      const StyleMotion.spring(bounce: 0.3),
      const StyleMotion.curve(Duration(milliseconds: 100), Curves.easeIn),
    ]) {
      final theme = StyledThemeData(motion: motion);
      expect(StyledThemeData.fromJson(theme.toJson()), theme);
    }
  });

  test('A theme ignores what it does not understand', () {
    expect(StyledThemeData.fromJson(const {}), const StyledThemeData());
    expect(
      StyledThemeData.fromJson(const {
        'accentColor': 5,
        'cornerRadius': -3,
        'button': 'no style',
        'anything': 3,
      }),
      const StyledThemeData(),
    );
  });

  testWidgets('A theme can have corners that are as round as possible', (
    tester,
  ) async {
    const theme = StyledThemeData(cornerRadius: double.infinity);
    final saved = jsonDecode(jsonEncode(theme.toJson()));
    expect(StyledThemeData.fromJson(saved as Map<String, dynamic>), theme);

    tester.resize(const Size(200, 100));
    Future<Pixels> show(StyledThemeData theme) async {
      await tester.pumpWidget(
        pictured(
          app(
            theme: theme,
            StyledButton(onPressed: () {}, child: const Text('Save')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return picture(tester);
    }

    final round = await show(theme);
    final stadium = await show(
      const StyledThemeData(button: Style(shape: StadiumBorder())),
    );
    expect(round.data, stadium.data);
    expect(round.data, isNot((await show(const StyledThemeData())).data));
  });

  test('Two themes are the same if everything is the same', () {
    const theme = StyledThemeData(button: Style(color: blue));
    expect(
      theme,
      StyledThemeData(button: Style(color: Color(blue.toARGB32()))),
    );
    expect(theme, isNot(const StyledThemeData(button: Style(color: red))));
    expect(theme, isNot(const StyledThemeData(toggle: Style(color: blue))));
    expect(theme, isNot(const StyledThemeData()));
  });

  testWidgets('Any widget can read the theme', (tester) async {
    late StyledThemeData theme;
    final reader = Builder(
      builder: (context) {
        theme = StyledTheme.of(context);
        return const SizedBox();
      },
    );
    // Without one, there are still the colors of the components.
    await tester.pumpWidget(app(reader));
    expect(theme.accentColor, ink);
    expect(theme.onAccentColor, paper);
    expect(theme.surfaceColor, paper);
    expect(theme.errorColor, isNotNull);
    expect(theme.cornerRadius, 8);
    expect(theme.motion, isNotNull);
    expect(theme.button, isNull);

    // The closer one is on top of the other one.
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          accentColor: blue,
          errorColor: red,
          button: Style(color: yellow, minHeight: 50),
          slider: Style(height: 9),
        ),
        StyledTheme(
          data: const StyledThemeData(
            accentColor: green,
            cornerRadius: 3,
            button: Style(minHeight: 60),
            dialog: Style(opacity: 0.9),
          ),
          child: reader,
        ),
      ),
    );
    expect(theme.accentColor, green);
    expect(theme.errorColor, red);
    expect(theme.cornerRadius, 3);
    expect(theme.button, const Style(color: yellow, minHeight: 60));
    expect(theme.slider, const Style(height: 9));
    expect(theme.dialog, const Style(opacity: 0.9));
  });

  final boxes = {
    for (final MapEntry(key: name, value: part) in parts.entries)
      if (part.isBox) name: part,
  };

  for (final MapEntry(key: name, value: part) in boxes.entries) {
    testWidgets('The ${part.component} uses the style "$name"', (tester) async {
      // One of them is enough. A line has no overlay, for example.
      const marker = Style(overlayColor: Color(0xFF123456), opacity: 0.987);
      await showComponent(
        tester,
        part.component,
        (page) => app(theme: themeOf({name: marker}), page),
      );
      final looks = [
        for (final box in tester.widgetList<StyledContainer>(
          find.byType(StyledContainer),
        ))
          box.style,
      ];
      final marked = looks.where(
        (look) =>
            look.overlayColor == marker.overlayColor ||
            look.opacity == marker.opacity,
      );
      expect(marked, isNotEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  }

  group('A style for a whole kind', () {
    // Each kind has another opacity, so that it can be told apart.
    double opacityOf(String kind) =>
        0.9 + kinds.keys.toList().indexOf(kind) / 50;
    for (final MapEntry(key: name, value: part) in boxes.entries) {
      final kind = {
        for (final MapEntry(key: kind, value: names) in kinds.entries)
          if (names.contains(name)) kind,
      }.singleOrNull;
      testWidgets('is ${kind ?? 'nothing'} for "$name"', (tester) async {
        const marker = Style(overlayColor: Color(0xFF123456));
        await showComponent(
          tester,
          part.component,
          (page) => app(
            theme: themeOf({
              for (final kind in kinds.keys)
                kind: Style(
                  opacity: opacityOf(kind),
                  overlayColor: const Color(0xFF654321),
                ),
              name: marker,
            }),
            page,
          ),
        );
        final opacities = {
          for (final box in tester.widgetList<StyledContainer>(
            find.byType(StyledContainer),
          ))
            // The style of the part itself is on top.
            if (box.style.overlayColor == marker.overlayColor)
              box.style.opacity,
        };
        if (kind != null) {
          expect(opacities, {opacityOf(kind)});
        } else {
          expect(
            opacities.intersection({...kinds.keys.map(opacityOf)}),
            isEmpty,
          );
        }
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      });
    }
  });

  // The docs of StyledThemeData name these sizes.
  group('Without a theme, the size is right for the', () {
    for (final MapEntry(key: name, value: part) in parts.entries) {
      final size = part.usual;
      if (size == null) continue;
      testWidgets(name, (tester) async {
        await showComponent(tester, part.component, (page) => app(page));
        final looks = [
          for (final widget in tester.allWidgets)
            ?switch (widget) {
              Part(:final look) ||
              Place(:final look) ||
              Surface(:final look) => look,
              StyledContainer(:final style) => style,
              _ => null,
            },
        ];
        expect(looks, contains(predicate((Style it) => it.merge(size) == it)));
        await tester.pump(const Duration(seconds: 5));
      });
    }

    testWidgets('menuItem on a computer', (tester) async {
      await showComponent(tester, 'menu', (page) => app(page));
      final item = find.ancestor(
        of: find.text('Rename'),
        matching: find.byWidgetPredicate(
          (widget) => widget is Part && widget.look.minHeight != null,
        ),
      );
      expect(tester.getSize(item.first).height, 36);
    }, variant: TargetPlatformVariant.desktop());

    testWidgets('margin of a dialog', (tester) async {
      tester.resize(const Size(300, 600));
      await showComponent(tester, 'dialog', (page) => app(page));
      expect(tester.getRect(find.byType(Surface)).left, 24);
    });

    testWidgets('segmentedButton', (tester) async {
      await tester.pumpWidget(app(componentNamed('segmented button')));
      final box = tester.getRect(find.byType(StyledSegmentedButton<String>));
      final segment = find.ancestor(
        of: find.text('Day'),
        matching: find.byWidgetPredicate(
          (widget) => widget is Part && widget.look.minHeight != null,
        ),
      );
      expect(
        tester.getRect(segment.first).topLeft,
        box.topLeft + const Offset(3, 3),
      );
      expect(tester.getRect(segment.first).bottom, box.bottom - 3);
    });
  });

  group('The layers', () {
    Style look(WidgetTester tester) => tester.lookIn(find.byType(StyledButton));

    Widget nested({Style? outer, Style? inner, Style? own}) => app(
      theme: StyledThemeData(button: outer),
      StyledTheme(
        data: StyledThemeData(button: inner),
        child: StyledButton(
          onPressed: () {},
          style: own,
          child: const Text('Save'),
        ),
      ),
    );

    testWidgets('go on top of each other', (tester) async {
      await tester.pumpWidget(
        nested(
          outer: const Style(color: blue, minHeight: 50, opacity: 0.9),
          inner: const Style(color: green, minHeight: 60),
          own: const Style(color: red),
        ),
      );
      expect(look(tester).color, red);
      expect(look(tester).minHeight, 60);
      expect(look(tester).opacity, 0.9);
      // And something of the built-in look is left.
      expect(look(tester).padding, isNotNull);
    });

    testWidgets('can start afresh', (tester) async {
      Widget button({required bool inherit}) => app(
        theme: const StyledThemeData(
          button: Style(color: blue, minHeight: 50),
          cornerRadius: 0,
        ),
        StyledTheme(
          data: const StyledThemeData(button: Style(opacity: 0.9)),
          inherit: inherit,
          child: StyledButton(onPressed: () {}, child: const Text('Save')),
        ),
      );
      await tester.pumpWidget(button(inherit: true));
      expect(look(tester).color, blue);
      expect(look(tester).opacity, 0.9);
      await tester.pumpWidget(button(inherit: false));
      await tester.pumpAndSettle();
      expect(look(tester).opacity, 0.9);
      final fresh = look(tester);
      // The same as without any other theme.
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(button: Style(opacity: 0.9)),
          StyledButton(onPressed: () {}, child: const Text('Save')),
        ),
      );
      await tester.pumpAndSettle();
      expect(fresh.color, look(tester).color);
      expect(fresh.minHeight, look(tester).minHeight);
      expect(fresh.shape, look(tester).shape);
    });

    testWidgets('win with a color, also while something is hovered', (
      tester,
    ) async {
      await tester.pumpWidget(
        nested(
          outer: const Style(
            color: blue,
            hovered: Style(color: yellow, minHeight: 70),
          ),
          own: const Style(color: red),
        ),
      );
      await tester.hover(find.byType(StyledButton));
      expect(look(tester).color, red);
      expect(look(tester).minHeight, 70);
    });

    testWidgets('mix styles for the same state', (tester) async {
      await tester.pumpWidget(
        nested(
          outer: const Style(hovered: Style(color: yellow, minHeight: 70)),
          inner: const Style(hovered: Style(minHeight: 80)),
          own: const Style(hovered: Style(opacity: 0.8)),
        ),
      );
      await tester.hover(find.byType(StyledButton));
      expect(look(tester).color, yellow);
      expect(look(tester).minHeight, 80);
      expect(look(tester).opacity, 0.8);
    });

    testWidgets('change smoothly along with the theme', (tester) async {
      Widget themed(StyledThemeData theme) => app(
        theme: theme,
        StyledButton(onPressed: () {}, child: const Text('Save')),
      );
      await tester.pumpWidget(themed(const StyledThemeData(cornerRadius: 0)));
      await tester.pumpWidget(themed(const StyledThemeData(cornerRadius: 30)));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(
        look(tester).shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      );
    });

    testWidgets('are in time while the texts around still change', (
      tester,
    ) async {
      Widget build(double size) => app(
        theme: StyledThemeData(
          button: Style(minHeight: 3 * size),
          motion: const StyleMotion.curve(Duration(milliseconds: 400)),
        ),
        AnimatedDefaultTextStyle(
          duration: const Duration(seconds: 2),
          style: TextStyle(color: ink, fontSize: size),
          child: StyledButton(onPressed: () {}, child: const Text('Save')),
        ),
      );
      await tester.pumpWidget(build(20));
      await tester.pumpWidget(build(40));
      for (int i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(tester.hasRunningAnimations, isTrue);
      expect(tester.getSize(find.byType(StyledButton)).height, 120);
    });
  });

  group('A page', () {
    for (final isDark in [false, true]) {
      testWidgets('that is ${isDark ? 'dark' : 'light'} is enough for a look', (
        tester,
      ) async {
        await tester.pumpWidget(
          app(
            isDark: isDark,
            StyledButton(onPressed: () {}, child: const Text('Save')),
          ),
        );
        final fill = tester.lookIn(find.byType(StyledButton)).color!;
        expect(fill.computeLuminance() > 0.5, isDark);
        expect(
          contrast(fill, tester.textStyleOf('Save').color!),
          greaterThan(7),
        );
      });
    }

    group('that gets dark', () {
      Widget page(Color color, Color texts, Widget child) => StyledApp(
        theme: StyledThemeData(
          pageColor: color,
          textStyle: TextStyle(color: texts),
        ),
        home: Center(child: child),
      );
      final button = StyledButton(onPressed: () {}, child: const Text('Save'));
      Color fill(WidgetTester tester) =>
          tester.lookIn(find.byType(StyledButton)).color!;

      testWidgets('says so at once, also in a table', (tester) async {
        for (final child in [
          button,
          // Its cells have a text style of their own.
          StyledTable(
            columns: const [StyledTableColumn(label: 'Name')],
            rows: [
              [button],
            ],
          ),
        ]) {
          await tester.pumpWidget(page(paper, ink, child));
          await tester.pumpAndSettle();
          expect(fill(tester), ink);
          await tester.pumpWidget(page(ink, paper, child));
          expect(fill(tester), paper);
          await tester.pumpAndSettle();
        }
      });

      testWidgets('says so only once, also in a box', (tester) async {
        var builds = 0;
        late StyledThemeData theme;
        final reader = Builder(
          builder: (context) {
            builds++;
            theme = StyledTheme.of(context);
            return const SizedBox();
          },
        );
        for (final child in [
          reader,
          StyledCard(child: reader),
          StyledContainer(
            style: const Style(textStyle: TextStyle(fontSize: 20)),
            child: reader,
          ),
        ]) {
          builds = 0;
          await tester.pumpWidget(page(paper, ink, child));
          await tester.pumpAndSettle();
          expect(builds, 1);
          await tester.pumpWidget(page(ink, paper, child));
          // The texts are still on their way to this.
          expect(theme.textStyle!.color, paper);
          await tester.pumpAndSettle();
          expect(builds, 2);
        }
      });

      testWidgets('changes nothing in a box with other texts', (tester) async {
        final child = ColoredBox(
          color: paper,
          child: DefaultTextStyle(
            style: const TextStyle(color: ink),
            child: button,
          ),
        );
        await tester.pumpWidget(page(yellow, ink, child));
        await tester.pumpAndSettle();
        expect(fill(tester), ink);
        await tester.pumpWidget(page(ink, paper, child));
        for (var i = 0; i < 30; i++) {
          expect(fill(tester), ink);
          await tester.pump(const Duration(milliseconds: 16));
        }
      });

      testWidgets('takes along what is in front of it', (tester) async {
        final child = Builder(
          builder: (context) => StyledButton(
            onPressed: () => showStyledDialog<void>(
              context: context,
              builder: (context) => const SizedBox.square(dimension: 100),
            ),
            child: const Text('Open'),
          ),
        );
        await tester.pumpWidget(page(paper, ink, child));
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        Color? box() => tester.lookIn(find.byType(Surface)).color;
        expect(box(), paper);
        await tester.pumpWidget(page(ink, paper, child));
        await tester.pump();
        expect(box(), BaseLook.darkSurface);
      });
    });

    testWidgets('can have any accent color', (tester) async {
      for (final accent in [blue, green, red, yellow, paper, ink]) {
        for (final isDark in [false, true]) {
          await tester.pumpWidget(
            app(
              key: ValueKey((accent, isDark)),
              isDark: isDark,
              theme: StyledThemeData(accentColor: accent),
              StyledButton(onPressed: () {}, child: const Text('Save')),
            ),
          );
          final color = tester.lookIn(find.byType(StyledButton)).color!;
          // On a white page, nobody would see a white button.
          final isHidden = accent == (isDark ? ink : paper);
          expect(color, isHidden ? isNot(accent) : accent);
          expect(contrast(color, isDark ? ink : paper), greaterThan(1.5));
          expect(
            contrast(color, tester.textStyleOf('Save').color!),
            greaterThanOrEqualTo(4.5),
            reason: '$accent',
          );
        }
      }
    });
  });

  group('Somebody who wants less motion', () {
    testWidgets('gets none', (tester) async {
      final button = StyledButton(onPressed: () {}, child: const Text('Save'));
      await tester.pumpWidget(app(button, disableAnimations: true));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.lookIn(find.byType(StyledButton)).outline, isNotNull);
    });

    testWidgets('sees no thumb that gets wider', (tester) async {
      for (final isOff in [false, true]) {
        await tester.pumpWidget(
          app(
            key: ValueKey(isOff),
            disableAnimations: isOff,
            StyledSwitch(value: false, onChanged: (_) {}),
          ),
        );
        double width() => tester
            .getSize(
              find.byWidgetPredicate(
                (it) => it is Part && it.look.height == 20,
              ),
            )
            .width;
        expect(width(), 20);
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(StyledSwitch)),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 200));
        expect(width(), isOff ? 20 : 25);
        await finger.up();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('sees no part that slides', (tester) async {
      Future<void> change(Widget Function({required bool isOn}) part) async {
        await tester.pumpWidget(
          app(disableAnimations: true, part(isOn: false)),
        );
        await tester.pumpWidget(app(disableAnimations: true, part(isOn: true)));
        final type = part(isOn: true).runtimeType;
        List<Rect> places() => [
          for (final box in tester.renderObjectList<RenderBox>(
            find.descendant(
              of: find.byType(type),
              matching: find.byType(StyledContainer),
            ),
          ))
            box.localToGlobal(Offset.zero) & box.size,
        ];
        final atOnce = places();
        await tester.pump(const Duration(milliseconds: 60));
        expect(places(), atOnce, reason: '$type');
        await tester.pumpAndSettle();
        expect(places(), atOnce, reason: '$type');
      }

      await change(
        ({required isOn}) => StyledSwitch(value: isOn, onChanged: (_) {}),
      );
      await change(
        ({required isOn}) =>
            StyledSlider(value: isOn ? 0.8 : 0.2, onChanged: (_) {}),
      );
      await change(
        ({required isOn}) => StyledProgressBar(value: isOn ? 1 : 0.1),
      );
      await change(
        ({required isOn}) => StyledSegmentedButton<int>(
          options: const {0: Text('One'), 1: Text('Two')},
          value: isOn ? 1 : 0,
          onChanged: (_) {},
        ),
      );
      await change(
        ({required isOn}) => StyledTabBar(
          tabs: const [
            StyledTab(label: 'One'),
            StyledTab(label: 'Two'),
          ],
          selectedIndex: isOn ? 1 : 0,
          onChanged: (_) {},
        ),
      );
    });

    testWidgets('can still open everything', (tester) async {
      await tester.pumpWidget(
        app(
          disableAnimations: true,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              componentNamed('menu button'),
              componentNamed('accordion'),
              Builder(
                builder: (context) => StyledButton(
                  onPressed: () => showStyledDialog<void>(
                    context: context,
                    builder: (context) => const Text('In front'),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Who made it?'));
      await tester.pumpAndSettle();
      expect(find.text('We did.').hitTestable(), findsOne);
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsNothing);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('In front').hitTestable(), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('In front'), findsNothing);
    });

    testWidgets('and the theme can turn it off, too', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(motion: StyleMotion.none),
          Keeper(
            false,
            builder: (value, onChanged) =>
                StyledSwitch(value: value, onChanged: onChanged),
          ),
        ),
      );
      await tester.tap(find.byType(StyledSwitch));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
