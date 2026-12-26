import 'dart:convert';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/pixels.dart';

/// Every style that a theme has, and a component that uses it.
final _parts = <String, (Style? Function(StyledThemeData theme), String)>{
  'button': ((theme) => theme.button, 'button'),
  'secondaryButton': ((theme) => theme.secondaryButton, 'secondary button'),
  'plainButton': ((theme) => theme.plainButton, 'plain button'),
  'destructiveButton': (
    (theme) => theme.destructiveButton,
    'destructive button',
  ),
  'toggle': ((theme) => theme.toggle, 'toggle'),
  'checkbox': ((theme) => theme.checkbox, 'checkbox'),
  'checkboxMark': ((theme) => theme.checkboxMark, 'checkbox'),
  'checkboxLabel': ((theme) => theme.checkboxLabel, 'checkbox'),
  'radio': ((theme) => theme.radio, 'radios'),
  'radioMark': ((theme) => theme.radioMark, 'radios'),
  'radioLabel': ((theme) => theme.radioLabel, 'radios'),
  'switchTrack': ((theme) => theme.switchTrack, 'switch'),
  'switchThumb': ((theme) => theme.switchThumb, 'switch'),
  'switchLabel': ((theme) => theme.switchLabel, 'switch'),
  'slider': ((theme) => theme.slider, 'slider'),
  'sliderFill': ((theme) => theme.sliderFill, 'slider'),
  'sliderThumb': ((theme) => theme.sliderThumb, 'slider'),
  'segmentedButton': ((theme) => theme.segmentedButton, 'segmented button'),
  'segment': ((theme) => theme.segment, 'segmented button'),
  'segmentIndicator': ((theme) => theme.segmentIndicator, 'segmented button'),
  'tabBar': ((theme) => theme.tabBar, 'tabs'),
  'tab': ((theme) => theme.tab, 'tabs'),
  'tabIndicator': ((theme) => theme.tabIndicator, 'tabs'),
  'navigationBar': ((theme) => theme.navigationBar, 'navigation bar'),
  'navigationItem': ((theme) => theme.navigationItem, 'navigation bar'),
  'navigationIndicator': (
    (theme) => theme.navigationIndicator,
    'navigation bar',
  ),
  'textField': ((theme) => theme.textField, 'text field'),
  'select': ((theme) => theme.select, 'select'),
  'fieldLabel': ((theme) => theme.fieldLabel, 'text field'),
  'fieldHint': ((theme) => theme.fieldHint, 'text field'),
  'fieldHelper': ((theme) => theme.fieldHelper, 'text field'),
  'menu': ((theme) => theme.menu, 'menu button'),
  'menuItem': ((theme) => theme.menuItem, 'menu button'),
  'popover': ((theme) => theme.popover, 'popover'),
  'tooltip': ((theme) => theme.tooltip, 'tooltip'),
  'dialog': ((theme) => theme.dialog, 'alert'),
  'dialogTitle': ((theme) => theme.dialogTitle, 'alert'),
  'sheet': ((theme) => theme.sheet, 'sheet'),
  'sheetHandle': ((theme) => theme.sheetHandle, 'sheet'),
  'toast': ((theme) => theme.toast, 'toast'),
  'accordion': ((theme) => theme.accordion, 'accordion'),
  'accordionItem': ((theme) => theme.accordionItem, 'accordion'),
  'accordionTitle': ((theme) => theme.accordionTitle, 'accordion'),
  'accordionBody': ((theme) => theme.accordionBody, 'accordion'),
  'progressBar': ((theme) => theme.progressBar, 'progress bar'),
  'progressFill': ((theme) => theme.progressFill, 'progress bar'),
};

/// Things that are only there after a tap.
final Map<String, void Function(BuildContext context)> _opened = {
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

void main() {
  test('A theme can be saved and loaded', () {
    // Each style is different, so none can take the place of another one.
    final json = {
      'accentColor': '#1d4ed8',
      'surfaceColor': '#ffffff',
      'errorColor': '#b91c1c',
      'cornerRadius': 12.0,
      for (final (index, name) in _parts.keys.indexed)
        name: {'minHeight': index + 1.0},
    };
    final theme = StyledThemeData.fromJson(json);
    expect(theme.accentColor, blue);
    expect(theme.surfaceColor, paper);
    expect(theme.errorColor, red);
    expect(theme.cornerRadius, 12);
    for (final (index, MapEntry(key: name, value: (style, _)))
        in _parts.entries.indexed) {
      expect(style(theme)?.minHeight, index + 1, reason: name);
    }
    final saved = theme.toJson();
    expect(saved.keys.toSet(), json.keys.toSet());
    expect(StyledThemeData.fromJson(saved), theme);
    expect(StyledThemeData.fromJson(saved).hashCode, theme.hashCode);
    // The names in the test are all that there are.
    expect(
      theme.toDiagnosticsNode().getProperties().map((node) => node.name),
      containsAll(_parts.keys),
    );
    expect(
      theme.toDiagnosticsNode().getProperties(),
      hasLength(_parts.length + 5),
    );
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

  for (final MapEntry(key: name, value: (_, component)) in _parts.entries) {
    testWidgets('The $component uses the style "$name"', (tester) async {
      const marker = Color(0xFF123456);
      final theme = StyledThemeData.fromJson({
        name: {'overlayColor': '#123456'},
      });
      final open = _opened[component];
      await tester.pumpWidget(
        app(
          theme: theme,
          open == null
              ? components[component]!()
              : Builder(
                  builder: (context) => StyledButton(
                    onPressed: () => open(context),
                    child: const Text('More'),
                  ),
                ),
        ),
      );
      if (open != null || component == 'menu button') {
        await tester.tap(find.text('More'));
      } else if (component == 'popover') {
        await tester.tap(find.text('Filter'));
      } else if (component == 'tooltip') {
        await tester.longPress(find.byType(StyledButton));
      }
      await tester.pumpAndSettle();
      final looks = [
        for (final box in tester.widgetList<StyledContainer>(
          find.byType(StyledContainer),
        ))
          box.style,
      ];
      expect(looks.where((look) => look.overlayColor == marker), isNotEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  }

  // The docs of StyledThemeData name these sizes.
  group('Without a theme, the size is right for the', () {
    EdgeInsets beside(double sides, double ends) =>
        EdgeInsets.symmetric(horizontal: sides, vertical: ends);
    TextStyle font(double size) => TextStyle(fontSize: size);
    for (final (name, component, size) in [
      ('button', 'button', Style(minHeight: 40, padding: beside(16, 8))),
      ('toggle', 'toggle', Style(minHeight: 40, padding: beside(16, 8))),
      ('checkbox', 'checkbox', const Style(width: 20, height: 20)),
      ('checkboxMark', 'checkbox', const Style(width: 12, height: 12)),
      ('radio', 'radios', const Style(width: 20, height: 20)),
      ('radioMark', 'radios', const Style(width: 8, height: 8)),
      (
        'switchTrack',
        'switch',
        const Style(width: 44, height: 26, padding: EdgeInsets.all(3)),
      ),
      ('switchThumb', 'switch', const Style(width: 20, height: 20)),
      ('slider', 'slider', const Style(height: 4)),
      ('sliderThumb', 'slider', const Style(width: 20, height: 20)),
      (
        'segment',
        'segmented button',
        Style(minHeight: 34, padding: beside(14, 6)),
      ),
      ('tab', 'tabs', Style(minHeight: 44, padding: beside(14, 8))),
      ('tabIndicator', 'tabs', const Style(height: 2.5)),
      (
        'navigationBar',
        'navigation bar',
        const Style(padding: EdgeInsets.all(6)),
      ),
      (
        'navigationItem',
        'navigation bar',
        Style(minHeight: 52, padding: beside(2, 5)),
      ),
      // The 8 above and below the text scroll with it.
      ('textField', 'text field', Style(minHeight: 40, padding: beside(12, 0))),
      ('select', 'select', Style(minHeight: 40, padding: beside(12, 8))),
      (
        'fieldLabel',
        'text field',
        Style(textStyle: font(13), padding: const EdgeInsets.only(bottom: 6)),
      ),
      ('fieldHelper', 'text field', Style(textStyle: font(12.5))),
      ('menu', 'menu', const Style(padding: EdgeInsets.all(4))),
      ('menuItem', 'menu', Style(minHeight: 40, padding: beside(8, 6))),
      ('popover', 'popover', const Style(padding: EdgeInsets.all(16))),
      (
        'tooltip',
        'tooltip',
        Style(maxWidth: 260, padding: beside(10, 6), textStyle: font(13)),
      ),
      (
        'dialog',
        'dialog',
        const Style(minWidth: 280, maxWidth: 440, padding: EdgeInsets.all(24)),
      ),
      ('dialogTitle', 'alert', Style(textStyle: font(18))),
      (
        'sheet',
        'sheet',
        const Style(maxWidth: 640, padding: EdgeInsets.fromLTRB(24, 8, 24, 24)),
      ),
      ('sheetHandle', 'sheet', const Style(width: 36, height: 4)),
      ('toast', 'toast', const Style(minHeight: 48, maxWidth: 480)),
      (
        'accordionTitle',
        'accordion',
        Style(minHeight: 48, padding: beside(12, 8)),
      ),
      (
        'accordionBody',
        'accordion',
        const Style(padding: EdgeInsets.fromLTRB(12, 4, 12, 16)),
      ),
      ('progressBar', 'progress bar', const Style(height: 6)),
    ]) {
      testWidgets(name, (tester) async {
        final onPage =
            components[component == 'menu' ? 'menu button' : component];
        await tester.pumpWidget(
          app(onPage == null ? const SizedBox(key: behind) : onPage()),
        );
        await inFront[component]?.call(tester);
        await tester.pumpAndSettle();
        final looks = [
          for (final widget in tester.allWidgets)
            ?switch (widget) {
              Part(:final look) || Surface(:final look) => look,
              StyledContainer(:final style) => style,
              _ => null,
            },
        ];
        expect(looks, contains(predicate((Style it) => it.merge(size) == it)));
      });
    }

    testWidgets('menuItem on a computer', (tester) async {
      await tester.pumpWidget(app(components['menu button']!()));
      await inFront['menu']!(tester);
      await tester.pumpAndSettle();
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
      await tester.pumpWidget(app(const SizedBox(key: behind)));
      await inFront['dialog']!(tester);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(Surface)).left, 24);
    });

    testWidgets('segmentedButton', (tester) async {
      await tester.pumpWidget(app(components['segmented button']!()));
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
          expect(tester.lookIn(find.byType(StyledButton)).color, accent);
          expect(
            contrast(accent, tester.textStyleOf('Save').color!),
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
          tabs: const [StyledTab('One'), StyledTab('Two')],
          index: isOn ? 1 : 0,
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
              components['menu button']!(),
              components['accordion']!(),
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
