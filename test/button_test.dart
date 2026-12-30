import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

void main() {
  group('StyledButton', () {
    testWidgets('does something for a tap and for the keyboard', (
      tester,
    ) async {
      var count = 0;
      await tester.pumpWidget(
        app(StyledButton(onPressed: () => count++, child: const Text('Save'))),
      );
      await tester.tap(find.text('Save'));
      expect(count, 1);

      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(count, 3);
    });

    testWidgets('does something else if it is held', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        app(
          StyledButton(
            onPressed: () => log.add('press'),
            onLongPress: () => log.add('hold'),
            child: const Text('Save'),
          ),
        ),
      );
      await tester.longPress(find.text('Save'));
      expect(log, ['hold']);
    });

    testWidgets('is disabled without a callback', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(const StyledButton(onPressed: null, child: Text('Save'))),
      );
      expect(tester.lookIn(find.byType(StyledButton)).opacity, 0.4);
      expect(
        tester.heard('Save'),
        isSemantics(label: 'Save', isButton: true, hasEnabledState: true),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(find.byType(StyledButton)).outline, isNull);
      semantics.dispose();
    });

    testWidgets('has the name that a screen reader needs', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          StyledButton(
            onPressed: () {},
            semanticLabel: 'Delete',
            child: const Text('X'),
          ),
        ),
      );
      expect(
        tester.heard('Delete'),
        isSemantics(
          label: 'Delete',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('is as large as its content, or as large as it has to be', (
      tester,
    ) async {
      const box = SizedBox(width: 50, height: 10);
      await tester.pumpWidget(app(StyledButton(onPressed: () {}, child: box)));
      expect(tester.getSize(find.byType(StyledButton)), const Size(82, 40));

      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            height: 60,
            child: StyledButton(onPressed: () {}, child: box),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(StyledButton)), const Size(300, 60));
      expect(tester.getCenter(find.byWidget(box)), const Offset(400, 300));
    });

    testWidgets('can be missed by a tap on its margin', (tester) async {
      var count = 0;
      await tester.pumpWidget(
        app(
          StyledButton(
            onPressed: () => count++,
            style: const Style(margin: EdgeInsets.all(50)),
            child: const Text('Save'),
          ),
        ),
      );
      final box = tester.getRect(find.byType(StyledButton));
      await tester.tapAt(box.topLeft + const Offset(10, 10));
      expect(count, 0);
      await tester.tapAt(box.center);
      expect(count, 1);
    });

    testWidgets('gets a darker or lighter shade for a mouse and a finger', (
      tester,
    ) async {
      final button = find.byType(StyledButton);
      for (final (color, shade) in [
        (const Color(0xFF111827), paper),
        (const Color(0xFFFEF9C3), const Color(0xFF000000)),
      ]) {
        await tester.pumpWidget(
          app(
            StyledButton(
              key: ValueKey(color),
              onPressed: () {},
              style: Style(color: color),
              child: const Text('Save'),
            ),
          ),
        );
        expect(tester.lookIn(button).overlayColor, isNull);
        final mouse = await tester.hover(button);
        expect(tester.lookIn(button).color, color);
        expect(
          tester.lookIn(button).overlayColor,
          shade.withValues(alpha: 0.08),
        );
        await mouse.down(tester.getCenter(button));
        await tester.pumpAndSettle();
        expect(
          tester.lookIn(button).overlayColor,
          shade.withValues(alpha: 0.16),
        );
        expect(tester.lookIn(button).scale, 0.97);
        await mouse.up();
        await mouse.removePointer();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('does not add a shade to a look that has its own', (
      tester,
    ) async {
      final button = find.byType(StyledButton);
      await tester.pumpWidget(
        app(
          StyledButton(
            onPressed: () {},
            style: const Style(
              color: blue,
              hovered: Style(color: green),
            ),
            child: const Text('Save'),
          ),
        ),
      );
      final mouse = await tester.hover(button);
      expect(tester.lookIn(button).color, green);
      expect(tester.lookIn(button).overlayColor, isNull);
      // For a finger, nothing else is given, so it still gets one.
      await mouse.down(tester.getCenter(button));
      await tester.pumpAndSettle();
      expect(tester.lookIn(button).overlayColor, isNotNull);
      await mouse.up();
      await tester.pumpAndSettle();
    });

    testWidgets('has a ring for the keyboard, but not for a finger', (
      tester,
    ) async {
      final button = find.byType(StyledButton);
      await tester.pumpWidget(
        app(StyledButton(onPressed: () {}, child: const Text('Save'))),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.lookIn(button).outline, isNull);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(button).outline?.color, ink);
    });

    testWidgets('gets the focus from outside', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        app(
          Column(
            children: [
              StyledButton(
                onPressed: () {},
                autofocus: true,
                child: const Text('One'),
              ),
              StyledButton(
                onPressed: () {},
                focusNode: node,
                child: const Text('Two'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(node.hasFocus, isFalse);
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(node.hasFocus, isTrue);
    });
  });

  group('A secondary button', () {
    testWidgets('has the form of the others, but not their colors', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            button: Style(
              color: blue,
              shape: StadiumBorder(side: BorderSide(color: red)),
              minHeight: 50,
              textStyle: TextStyle(color: yellow, fontSize: 20),
              shadows: [BoxShadow(blurRadius: 4)],
              pressed: Style(color: red, scale: 0.8),
            ),
          ),
          StyledButton.secondary(onPressed: () {}, child: const Text('Cancel')),
        ),
      );
      final look = tester.lookIn(find.byType(StyledButton));
      expect(look.shape, const StadiumBorder());
      expect(look.minHeight, 50);
      expect(look.shadows, isNull);
      expect(look.color, ink.withValues(alpha: 0.09));
      expect(tester.textStyleOf('Cancel').color, ink);
      expect(tester.textStyleOf('Cancel').fontSize, 20);

      final finger = await tester.startGesture(
        tester.getCenter(find.text('Cancel')),
      );
      await tester.pumpAndSettle();
      final pressed = tester.lookIn(find.byType(StyledButton));
      expect(pressed.scale, 0.8);
      expect(pressed.color, look.color);
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('has its own style in a theme', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            button: Style(color: blue, minHeight: 50),
            secondaryButton: Style(color: green),
          ),
          StyledButton.secondary(
            onPressed: () {},
            style: const Style(minHeight: 60),
            child: const Text('Cancel'),
          ),
        ),
      );
      final look = tester.lookIn(find.byType(StyledButton));
      expect(look.color, green);
      expect(look.minHeight, 60);
    });
  });

  group('StyledToggle', () {
    testWidgets('goes on and off', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Keeper(
            false,
            builder: (value, onChanged) => StyledToggle(
              selected: value,
              onChanged: onChanged,
              style: const Style(selected: Style(color: green)),
              child: const Text('Bold'),
            ),
          ),
        ),
      );
      final toggle = find.byType(StyledToggle);
      expect(tester.lookIn(toggle).color?.a, 0);
      await tester.tap(find.text('Bold'));
      await tester.pumpAndSettle();
      expect(tester.kept<bool>(), isTrue);
      expect(tester.lookIn(toggle).color, green);
      expect(
        tester.heard('Bold'),
        isSemantics(
          label: 'Bold',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(tester.kept<bool>(), isFalse);
      semantics.dispose();
    });

    testWidgets('has an outline if it is on, on any page', (tester) async {
      for (final isDark in [false, true]) {
        final page = isDark ? const Color(0xFF121214) : paper;
        for (final accent in [null, blue, green, red, yellow, page]) {
          await tester.pumpWidget(
            app(
              isDark: isDark,
              theme: StyledThemeData(accentColor: accent),
              StyledToggle(
                selected: true,
                onChanged: (_) {},
                child: const Text('Bold'),
              ),
            ),
          );
          final line = tester.lookIn(find.byType(StyledToggle)).side!.color;
          expect(
            contrast(Color.alphaBlend(line, page), page),
            greaterThan(2.9),
            reason: '$accent, dark: $isDark',
          );
        }
      }
    });

    testWidgets('is disabled without a callback', (tester) async {
      await tester.pumpWidget(
        app(
          const StyledToggle(
            selected: true,
            onChanged: null,
            child: Text('Bold'),
          ),
        ),
      );
      expect(tester.lookIn(find.byType(StyledToggle)).opacity, 0.4);
    });
  });

  for (final accent in [null, blue]) {
    testWidgets('A mark in a filled button can be seen, '
        '${accent == null ? 'black' : 'blue'}', (tester) async {
      for (final mark in [
        const StyledProgressRing(value: 0.6, semanticLabel: 'Progress'),
        const StyledProgressBar(value: 0.6, semanticLabel: 'Progress'),
        const StyledWorkMark(state: RawWorkState.done),
        const StyledSparkline(values: [3, 1, 2], semanticLabel: 'Visitors'),
      ]) {
        await tester.pumpWidget(
          pictured(
            app(
              theme: StyledThemeData(accentColor: accent),
              StyledButton(
                onPressed: () {},
                child: SizedBox.square(dimension: 24, child: mark),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final place = tester.getRect(find.byWidget(mark));
        final pixels = await exactPicture(tester);
        final button = pixels.at(place.topLeft);
        var most = 1.0;
        for (var y = place.top; y < place.bottom; y++) {
          for (var x = place.left; x < place.right; x++) {
            final found = contrast(pixels.at(Offset(x, y)), button);
            if (found > most) most = found;
          }
        }
        expect(most, greaterThan(3), reason: '$mark');
      }
    });
  }

  testWidgets('Icons beside a text grow with the letters', (tester) async {
    const icon = Icon(IconData(0x2b));
    void nothing() {}
    // An icon alone, or one in a box that doesn't grow, stays as large as it is.
    const alone = {'icon button', 'timeline', 'avatar'};
    final all = {
      'button': StyledButton(
        onPressed: nothing,
        icon: icon,
        child: const Text('Add'),
      ),
      'icon button': StyledIconButton(
        onPressed: nothing,
        icon: icon,
        semanticLabel: 'Add',
      ),
      'tag': const StyledTag(icon: icon, label: 'New'),
      'chip': const StyledChip(icon: icon, label: 'New'),
      'link': StyledLink(
        onPressed: nothing,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text('More'), icon],
        ),
      ),
      'row': const StyledListTile(leading: icon, title: Text('Mail')),
      'field': const StyledTextField(leading: icon),
      'banner': const StyledBanner(icon: icon, message: 'Offline'),
      'timeline': const StyledTimeline(
        entries: [StyledTimelineEntry(icon: icon, title: Text('Sent'))],
      ),
      'avatar': const StyledAvatar(name: 'Ada', child: icon),
    };
    for (final MapEntry(key: name, value: component) in all.entries) {
      final sizes = <double>[];
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app(textScale: scale, component));
        await tester.pumpAndSettle();
        sizes.add(tester.getSize(find.byType(Icon)).width);
      }
      expect(
        sizes.last,
        sizes.first * (alone.contains(name) ? 1 : 2),
        reason: name,
      );
    }
  });

  group('What is in a button', () {
    /// How wide the button is in each frame, until everything is still. Nothing
    /// may jump on the way.
    Future<List<double>> widths(
      WidgetTester tester, {
      void Function()? inEachFrame,
    }) async {
      double width() => tester.getSize(find.byType(StyledButton)).width;
      final all = [width()];
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((width() - all.last).abs(), lessThan(30));
        all.add(width());
        inEachFrame?.call();
      }
      return all;
    }

    Widget button(String text, {Widget? icon}) =>
        app(StyledButton(onPressed: () {}, icon: icon, child: Text(text)));

    testWidgets('can turn into another text', (tester) async {
      await tester.pumpWidget(button('Save'));
      final before = tester.getSize(find.byType(StyledButton)).width;
      await tester.pumpWidget(button('Saving everything'));
      final all = await widths(tester);
      expect(all.first, moreOrLessEquals(before, epsilon: 1));
      expect(all.last, greaterThan(before + 100));
      expect(find.text('Save'), findsNothing);
    });

    testWidgets('can have a number that just goes on', (tester) async {
      await tester.pumpWidget(button('4 left'));
      await tester.pumpWidget(button('3 left'));
      expect(find.text('4 left'), findsNothing);
      expect(find.text('3 left'), findsOne);
    });

    testWidgets('makes space for an icon', (tester) async {
      const icon = SizedBox.square(key: Key('icon'), dimension: 18);
      await tester.pumpWidget(button('Save'));
      double left() =>
          tester.getTopLeft(find.text('Save')).dx -
          tester.getTopLeft(find.byType(StyledButton)).dx;
      var before = left();
      final start = before;
      await tester.pumpWidget(button('Save', icon: icon));
      await widths(
        tester,
        inEachFrame: () {
          // It is always the same text, which only glides.
          expect(find.text('Save'), findsOne);
          expect(left() - before, inInclusiveRange(-0.5, 8));
          before = left();
        },
      );
      expect(before, start + 18 + 8);

      await tester.pumpWidget(button('Save'));
      await widths(tester);
      expect(left(), start);
      expect(find.byKey(const Key('icon')), findsNothing);
    });

    testWidgets('can unroll beside the icon of a floating one', (tester) async {
      const icon = SizedBox.square(key: Key('icon'), dimension: 24);
      Widget floating({required bool isWide}) => app(
        StyledButton.floating(
          onPressed: () {},
          icon: icon,
          semanticLabel: 'Write',
          child: isWide ? const Text('Write') : null,
        ),
      );
      double left() =>
          tester.getTopLeft(find.byKey(const Key('icon'))).dx -
          tester.getTopLeft(find.byType(StyledButton)).dx;
      await tester.pumpWidget(floating(isWide: false));
      expect(tester.getSize(find.byType(StyledButton)), const Size(56, 56));
      for (final isWide in [true, false]) {
        await tester.pumpWidget(floating(isWide: isWide));
        final all = await widths(
          tester,
          // The icon stays where it is.
          inEachFrame: () => expect(left(), moreOrLessEquals(16, epsilon: 0.5)),
        );
        expect(all.length, greaterThan(5));
        expect(all.last, isWide ? greaterThan(100) : 56);
      }
    });
  });
}
