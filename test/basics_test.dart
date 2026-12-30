@TestOn('vm')
library;

import 'dart:ui' show CheckedState, Tristate;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart' show Ground;
import 'package:animated_styled_ui/src/tone_icon.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart'
    show debugRawKeySignsOverride, rawKeySignsFamily;

import 'support/app.dart';
import 'support/pixels.dart';

/// What all components have in common.
void main() {
  group('An icon', () {
    testWidgets('is there for each thing that it can stand for', (
      tester,
    ) async {
      tester.resize(const Size(40, 40));
      final seen = <String, RawGlyph>{};
      for (final role in RawGlyph.values) {
        expect(drawnGlyphs.has(role), isTrue, reason: '$role');
        await tester.pumpWidget(
          pictured(app(key: ValueKey(role), StyledGlyph(role, size: 24))),
        );
        final pixels = await picture(tester);
        final dark = [
          for (var i = 0; i < pixels.data.length; i += 4)
            if (pixels.data[i] < 128) i,
        ];
        expect(dark.length, inInclusiveRange(12, 300), reason: '$role');
        final twin = seen['$dark'];
        // These two do the same in different places.
        final areAlike =
            {role, twin}.containsAll([RawGlyph.expand, RawGlyph.dropdown]) ||
            {role, twin}.containsAll([RawGlyph.remove, RawGlyph.indeterminate]);
        expect(twin == null || areAlike, isTrue, reason: '$role and $twin');
        seen['$dark'] = role;
      }
    });

    testWidgets('has the size and the color of what is around it', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          StyledButton(
            onPressed: () {},
            style: const Style(textStyle: TextStyle(fontSize: 20)),
            icon: const StyledGlyph(RawGlyph.add),
            child: const Text('Add'),
          ),
        ),
      );
      expect(tester.getSize(find.byType(StyledGlyph)), const Size(26, 26));
      expect(
        IconTheme.of(tester.element(find.byType(StyledGlyph))).color,
        tester.textStyleOf('Add').color,
      );
    });

    testWidgets('can come from the theme', (tester) async {
      const search = IconData(0x2315), close = IconData(0x2715);
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            glyphs: RawGlyphs.icons({
              RawGlyph.search: search,
              RawGlyph.close: search,
            }),
          ),
          const StyledTheme(
            data: StyledThemeData(
              glyphs: RawGlyphs.icons({RawGlyph.close: close}),
            ),
            child: Row(
              children: [
                StyledGlyph(RawGlyph.search),
                StyledGlyph(RawGlyph.close),
                StyledGlyph(RawGlyph.menu),
              ],
            ),
          ),
        ),
      );
      expect(find.byIcon(search), findsOne);
      expect(find.byIcon(close), findsOne);
      expect(
        find.descendant(
          of: find.byType(StyledGlyph).last,
          matching: find.byType(CustomPaint),
        ),
        findsOne,
      );
    });

    testWidgets('that points somewhere is mirrored', (tester) async {
      tester.resize(const Size(40, 40));
      Future<List<int>> show(RawGlyph role, TextDirection direction) async {
        await tester.pumpWidget(
          pictured(app(direction: direction, StyledGlyph(role, size: 24))),
        );
        return (await picture(tester)).data;
      }

      const ltr = TextDirection.ltr, rtl = TextDirection.rtl;
      expect(await show(RawGlyph.back, ltr), await show(RawGlyph.forward, rtl));
      expect(
        await show(RawGlyph.back, ltr),
        isNot(await show(RawGlyph.back, rtl)),
      );
      expect(
        await show(RawGlyph.search, ltr),
        await show(RawGlyph.search, rtl),
      );
    });

    testWidgets('only says something if it is told to', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const Row(
            children: [
              StyledGlyph(RawGlyph.search),
              StyledGlyph(RawGlyph.error, semanticLabel: 'Wrong'),
            ],
          ),
        ),
      );
      expect(
        [
          for (final node in tester.semantics.simulatedAccessibilityTraversal())
            node.label,
        ],
        ['Wrong'],
      );
      semantics.dispose();
    });
  });

  group('The density', () {
    Widget page(RawDensity density) => app(
      key: ValueKey(density),
      theme: StyledThemeData(density: density),
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StyledButton(onPressed: () {}, child: const Text('Save')),
          const StyledDisclosure(title: 'More', child: Text('Nothing')),
        ],
      ),
    );

    testWidgets('makes everything smaller or larger', (tester) async {
      Size button() => tester.getSize(
        find.descendant(
          of: find.byType(StyledButton),
          matching: find.byType(Part),
        ),
      );
      double title() =>
          tester.lookIn(find.byType(StyledDisclosure), 1).minHeight!;
      await tester.pumpWidget(page(RawDensity.standard));
      final (usual, usualTitle) = (button(), title());
      expect(usual.height, 40);
      await tester.pumpWidget(page(RawDensity.compact));
      expect(button().width, lessThan(usual.width));
      expect(title(), lessThan(usualTitle));
      await tester.pumpWidget(
        page(const RawDensity(horizontal: 2, vertical: 2)),
      );
      expect(button().width, greaterThan(usual.width));
      expect(button().height, greaterThan(40));
    });

    testWidgets('leaves the title of a page above its content', (tester) async {
      for (final density in [
        RawDensity.standard,
        RawDensity.comfortable,
        RawDensity.compact,
      ]) {
        await tester.pumpWidget(
          StyledApp(
            key: ValueKey(density),
            theme: StyledThemeData(density: density),
            home: StyledScaffold(
              appBar: const StyledAppBar(title: 'Settings'),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: const [Text('Language')],
              ),
            ),
          ),
        );
        expect(tester.getTopLeft(find.text('Settings')).dx, 16);
        expect(tester.getTopLeft(find.text('Language')).dx, 16);
        expect(
          tester.getSize(find.byType(StyledAppBar)).height,
          56 + density.heightDelta,
        );
      }
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

    testWidgets('leaves enough space for a finger', (tester) async {
      await tester.pumpWidget(page(RawDensity.compact));
      expect(
        tester.getSize(find.byType(StyledButton)).height,
        greaterThanOrEqualTo(40),
      );
    }, variant: TargetPlatformVariant.mobile());
  });

  group('A tone', () {
    testWidgets('has an icon that can be seen on everything', (tester) async {
      for (final color in [paper, ink, yellow, blue, const Color(0xFF7C7C85)]) {
        for (final tone in StyledTone.values) {
          final icon = ToneIcon.of(tone);
          if (tone == StyledTone.neutral || tone == StyledTone.accent) {
            expect(icon, isNull);
            continue;
          }
          await tester.pumpWidget(
            app(
              Ground(
                color: color,
                texts: null,
                ink: null,
                child: DefaultTextStyle(
                  style: TextStyle(
                    color: BaseLook.isLight(color) ? ink : paper,
                  ),
                  child: icon!,
                ),
              ),
            ),
          );
          final glyph = tester.widget<StyledGlyph>(find.byType(StyledGlyph));
          expect(
            contrast(glyph.color!, color),
            greaterThanOrEqualTo(3),
            reason: '$tone on $color',
          );
        }
      }
    });

    testWidgets('has the color of the theme', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            infoColor: blue,
            successColor: green,
            errorColor: red,
          ),
          Row(
            children: [
              ToneIcon.of(StyledTone.info)!,
              ToneIcon.of(StyledTone.success)!,
              ToneIcon.of(StyledTone.error)!,
            ],
          ),
        ),
      );
      expect(
        tester
            .widgetList<StyledGlyph>(find.byType(StyledGlyph))
            .map((glyph) => glyph.color),
        [blue, green, red],
      );
    });
  });

  testWidgets('A component fits the box that it is in', (tester) async {
    // The page is light, and so are the texts in the box.
    for (final (color, text) in [(ink, paper), (yellow, ink)]) {
      await tester.pumpWidget(
        app(
          key: ValueKey(color),
          StyledDisclosure(
            title: 'More',
            initiallyExpanded: true,
            style: Style(color: color),
            child: StyledButton.secondary(
              onPressed: () {},
              child: const Text('Save'),
            ),
          ),
        ),
      );
      final button = tester.lookIn(find.byType(StyledButton));
      expect(tester.textStyleOf('More').color, text);
      expect(
        contrast(
          tester.textStyleOf('Save').color!,
          Color.alphaBlend(button.color!, color),
        ),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  group('StyledIconButton', () {
    testWidgets('says what it is, and shows it in a tooltip', (tester) async {
      final semantics = tester.ensureSemantics();
      var presses = 0;
      await tester.pumpWidget(
        app(
          StyledIconButton(
            onPressed: () => presses++,
            semanticLabel: 'Search',
            icon: const StyledGlyph(RawGlyph.search),
          ),
        ),
      );
      expect(
        tester.heard('Search'),
        // On an iPhone and in a browser, a tooltip would say it again.
        isSemantics(isButton: true, hasTapAction: true, tooltip: ''),
      );
      await tester.tap(find.byType(StyledIconButton));
      expect(presses, 1);
      await tester.hover(find.byType(StyledIconButton));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('Search'), findsOne);
      semantics.dispose();
    });

    testWidgets('needs no tooltip', (tester) async {
      await tester.pumpWidget(
        app(
          StyledIconButton(
            onPressed: () {},
            showTooltip: false,
            semanticLabel: 'Search',
            icon: const StyledGlyph(RawGlyph.search),
          ),
        ),
      );
      await tester.hover(find.byType(StyledIconButton));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('Search'), findsNothing);
    });

    testWidgets('can stay on', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final isOn in [false, true]) {
        await tester.pumpWidget(
          app(
            StyledIconButton(
              onPressed: () {},
              selected: isOn,
              semanticLabel: 'Favorite',
              style: const Style(selected: Style(color: yellow)),
              icon: const StyledGlyph(RawGlyph.check),
            ),
          ),
        );
        expect(
          tester.heard('Favorite'),
          isSemantics(hasSelectedState: true, isSelected: isOn),
        );
        final color = tester.lookIn(find.byType(StyledIconButton)).color;
        expect(color, isOn ? yellow : isNot(yellow));
      }
      semantics.dispose();
    });

    testWidgets('without anything to do is disabled', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const StyledIconButton(
            onPressed: null,
            semanticLabel: 'Search',
            icon: StyledGlyph(RawGlyph.search),
          ),
        ),
      );
      expect(
        tester.heard('Search'),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      expect(tester.lookIn(find.byType(StyledIconButton)).opacity, 0.4);
      semantics.dispose();
    });
  });

  testWidgets('A floating button is round and lies above the page', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        StyledButton.floating(
          onPressed: () {},
          semanticLabel: 'New message',
          icon: const StyledGlyph(RawGlyph.add),
        ),
      ),
    );
    final look = tester.lookIn(find.byType(StyledButton));
    expect(look.shadows, isNotEmpty);
    expect(tester.getSize(find.byType(StyledButton)), const Size(56, 56));
    expect(tester.heard('New message'), isSemantics(isButton: true));
    semantics.dispose();
  });

  group('StyledKbd', () {
    testWidgets(
      'has the names of the device',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          app(
            const StyledKbd.shortcut(
              SingleActivator(LogicalKeyboardKey.keyS, meta: true, shift: true),
            ),
          ),
        );
        final isMac = defaultTargetPlatform == TargetPlatform.macOS;
        expect(find.text(isMac ? '⌘' : 'Shift'), findsOne);
        expect(find.text('S'), findsOne);
        // A screen reader says all of it at once.
        final node = tester.semantics.simulatedAccessibilityTraversal().single;
        expect(node.label, contains('Shift'));
        expect(node.label, endsWith('S'));
        semantics.dispose();
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }),
    );

    for (final (name, key) in [
      ('', const StyledKbd('⌘')),
      (' and so do the texts of a page', const StyledScaffold(body: Text('⌘'))),
    ]) {
      testWidgets('has a font for its sign in a browser$name', (tester) async {
        debugRawKeySignsOverride = true;
        addTearDown(() => debugRawKeySignsOverride = null);
        await tester.pumpWidget(
          WidgetsApp(
            color: const Color(0xFF000000),
            // The app isn't a [StyledApp], and has fonts of its own.
            builder: (context, _) => DefaultTextStyle(
              style: const TextStyle(
                fontFamily: 'Mine',
                fontFamilyFallback: ['Other'],
              ),
              child: Center(child: key),
            ),
          ),
        );
        final style = tester.textStyleOf('⌘');
        expect(style.fontFamily, 'Mine');
        expect(style.fontFamilyFallback, ['Other', rawKeySignsFamily]);
      });
    }

    testWidgets('has a key that is never narrower than high', (tester) async {
      await tester.pumpWidget(app(const StyledKbd('.')));
      expect(tester.getSize(find.byType(StyledKbd)).width, 22);
    });
  });

  group('StyledToggleGroup', () {
    Widget group({
      Set<int> values = const {1},
      bool multiple = true,
      bool isEnabled = true,
      Axis direction = Axis.horizontal,
    }) => app(
      Keeper(
        values,
        builder: (value, onChanged) => StyledToggleGroup(
          options: const {1: Text('Bold'), 2: Text('Italic'), 3: Text('Big')},
          values: value,
          onChanged: isEnabled ? onChanged : null,
          multiple: multiple,
          isOptionEnabled: (option) => option != 3,
          direction: direction,
          semanticLabel: 'Text',
        ),
      ),
    );

    testWidgets('can have any number of toggles on', (tester) async {
      await tester.pumpWidget(group());
      await tester.tap(find.text('Italic'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<int>>(), {1, 2});
      await tester.tap(find.text('Bold'));
      await tester.pump();
      await tester.tap(find.text('Italic'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<int>>(), <int>{});
      await tester.tap(find.text('Big'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<int>>(), <int>{});
    });

    testWidgets('can have one toggle on, or none', (tester) async {
      await tester.pumpWidget(group(multiple: false));
      await tester.tap(find.text('Italic'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<int>>(), {2});
      await tester.tap(find.text('Italic'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<int>>(), <int>{});
    });

    testWidgets('goes on in the next line if there is no space', (
      tester,
    ) async {
      Widget inBox(double width) => app(
        SizedBox(
          width: width,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: StyledToggleGroup(
              options: const {
                1: Text('Bold'),
                2: Text('Italic'),
                3: Text('Big'),
              },
              values: const {1},
              onChanged: (_) {},
            ),
          ),
        ),
      );
      final toggles = find.byType(StyledToggleGroup<int>);
      Offset placeOf(String name) => tester.getTopLeft(find.text(name));
      await tester.pumpWidget(inBox(400));
      final line = tester.getSize(toggles);
      expect(placeOf('Big').dy, placeOf('Bold').dy);

      await tester.pumpWidget(inBox(line.width - 10));
      final way = [placeOf('Big')];
      final heights = [tester.getSize(toggles).height];
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        way.add(placeOf('Big'));
        heights.add(tester.getSize(toggles).height);
      }
      expect(way.last.dx, placeOf('Bold').dx);
      expect(heights.last, line.height * 2 + 4);
      final all = (way.last - way.first).distance;
      expect(all, greaterThan(40));
      for (var i = 1; i < way.length; i++) {
        expect((way[i] - way[i - 1]).distance, lessThan(all * 0.3));
        expect((heights[i] - heights[i - 1]).abs(), lessThan(16));
      }
      // Each of them has its own place for a finger.
      final [bold, italic, big] = [
        for (final name in ['Bold', 'Italic', 'Big'])
          tester.getRect(
            find
                .ancestor(
                  of: find.text(name),
                  matching: find.byType(StyledContainer),
                )
                .first,
          ),
      ];
      expect(bold.overlaps(italic) || bold.overlaps(big), isFalse);
    });

    testWidgets('has all toggles in the middle of a column', (tester) async {
      for (final width in [null, 400.0]) {
        await tester.pumpWidget(
          app(
            SizedBox(
              width: width,
              child: StyledToggleGroup(
                direction: Axis.vertical,
                options: const {1: Text('A'), 2: Text('A longer one')},
                values: const {1},
                onChanged: (_) {},
              ),
            ),
          ),
        );
        final group = tester.getRect(find.byType(StyledToggleGroup<int>));
        if (width != null) expect(group.width, width);
        for (final name in ['A', 'A longer one']) {
          final middle = tester.getCenter(find.text(name)).dx;
          expect(middle, moreOrLessEquals(group.center.dx), reason: name);
        }
      }
    });

    testWidgets('is one stop of the tab key', (tester) async {
      await tester.pumpWidget(group());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(tester.kept<Set<int>>(), {1, 2});
    });

    testWidgets('says what is on', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(group());
      expect(
        tester.heard('Bold'),
        isSemantics(isEnabled: true, hasEnabledState: true),
      );
      SemanticsData data(String label) =>
          tester.heard(label).getSemanticsData();
      bool isOn(String label) =>
          data(label).flagsCollection.isSelected == Tristate.isTrue ||
          data(label).flagsCollection.isToggled == Tristate.isTrue ||
          data(label).flagsCollection.isChecked == CheckedState.isTrue;
      expect(isOn('Bold'), isTrue);
      expect(isOn('Italic'), isFalse);
      expect(
        tester.heard('Big'),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      semantics.dispose();
    });

    testWidgets('can be a column, or disabled', (tester) async {
      await tester.pumpWidget(group(direction: Axis.vertical));
      expect(
        tester.getCenter(find.text('Italic')).dy,
        greaterThan(tester.getCenter(find.text('Bold')).dy + 39),
      );
      await tester.pumpWidget(group(isEnabled: false));
      await tester.tap(find.text('Italic'));
      await tester.pumpAndSettle();
      expect(tester.kept<Set<int>>(), {1});
    });
  });

  group('A menu', () {
    testWidgets('has icons and shortcuts beside its texts', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          StyledMenuButton.icon(
            semanticLabel: 'More',
            items: [
              StyledMenuItem(
                label: 'Save',
                onPressed: () {},
                icon: const StyledGlyph(RawGlyph.check),
                shortcut: const SingleActivator(
                  LogicalKeyboardKey.keyS,
                  control: true,
                ),
              ),
            ],
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(StyledMenuButton),
          matching: find.byType(StyledGlyph),
        ),
        findsOne,
      );
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      final icon = tester.getCenter(find.byType(StyledGlyph).last).dx;
      expect(icon, lessThan(tester.getRect(find.text('Save')).left));
      expect(find.textContaining('Ctrl'), findsOne);
      expect(
        tester.heard(RegExp('^Save')).getSemanticsData().label,
        contains('Ctrl'),
      );
      semantics.dispose();
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('can have something of its own before a shortcut', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          StyledMenuButton(
            items: [
              StyledMenuItem(
                label: 'Unread',
                onPressed: () {},
                trailing: const Text('12'),
                shortcut: const SingleActivator(LogicalKeyboardKey.f8),
              ),
            ],
            child: const Text('Show'),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      final texts = [
        for (final text in ['Unread', '12', 'F8'])
          tester.getRect(find.text(text)),
      ];
      expect(texts[0].right, lessThan(texts[1].left));
      expect(texts[1].right, lessThan(texts[2].left));
      for (final text in texts) {
        expect(
          text.center.dy,
          moreOrLessEquals(texts[0].center.dy, epsilon: 1),
        );
      }
    });

    testWidgets('can have any button', (tester) async {
      await tester.pumpWidget(
        app(
          Row(
            children: [
              StyledMenuButton.custom(
                items: [StyledMenuItem(label: 'Rename', onPressed: () {})],
                buttonBuilder: (context, toggle, isOpen) => GestureDetector(
                  onTap: toggle,
                  child: Text(isOpen ? 'Close' : 'Open'),
                ),
              ),
              StyledPopover.custom(
                builder: (context, close) => const Text('Inside'),
                buttonBuilder: (context, toggle, isOpen) =>
                    GestureDetector(onTap: toggle, child: const Text('Info')),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsOne);
      expect(find.text('Close'), findsOne);
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOne);
      await tester.tap(find.text('Info'));
      await tester.pumpAndSettle();
      expect(find.text('Inside'), findsOne);
    });
  });
}
