import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  group('StyledCheckbox', () {
    testWidgets('is marked and cleared by a tap on it or on its label', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Keeper<bool?>(
            false,
            builder: (value, onChanged) => StyledCheckbox(
              value: value,
              onChanged: onChanged,
              label: const Text('News'),
            ),
          ),
        ),
      );
      final box = find.byType(StyledCheckbox);
      expect(
        tester.heard('News'),
        isSemantics(
          label: 'News',
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.text('News'));
      await tester.pumpAndSettle();
      expect(tester.kept<bool?>(), isTrue);
      expect(tester.lookIn(box).color, ink);
      expect(tester.lookIn(box, 1).scale, 1);
      expect(
        tester.heard('News'),
        isSemantics(hasCheckedState: true, isChecked: true),
      );
      await tester.tapAt(tester.getRect(box).centerLeft + const Offset(12, 0));
      await tester.pumpAndSettle();
      expect(tester.kept<bool?>(), isFalse);
      expect(tester.lookIn(box, 1).scale, 0);

      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(box).outline?.color, ink);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(tester.kept<bool?>(), isTrue);
      semantics.dispose();
    });

    testWidgets('can also be in between', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Keeper<bool?>(
            null,
            builder: (value, onChanged) => StyledCheckbox(
              value: value,
              onChanged: onChanged,
              semanticLabel: 'All',
            ),
          ),
        ),
      );
      expect(
        tester.heard('All'),
        isSemantics(hasCheckedState: true, isCheckStateMixed: true),
      );
      expect(tester.lookIn(find.byType(StyledCheckbox)).color, ink);
      await tester.tap(find.byType(StyledCheckbox));
      await tester.pumpAndSettle();
      expect(tester.kept<bool?>(), isTrue);
      semantics.dispose();
    });

    testWidgets('is red if something is wrong', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(errorColor: red),
          StyledCheckbox(value: false, isError: true, onChanged: (_) {}),
        ),
      );
      final box = find.byType(StyledCheckbox);
      expect(tester.lookIn(box).side?.color, red);

      // Also if it has a border of its own.
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(errorColor: red),
          StyledCheckbox(
            value: false,
            isError: true,
            onChanged: (_) {},
            style: const Style(side: BorderSide(color: blue, width: 4)),
          ),
        ),
      );
      expect(tester.lookIn(box).side, const BorderSide(color: red, width: 4));

      // But not if it says how an error looks.
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(errorColor: red),
          StyledCheckbox(
            value: false,
            isError: true,
            onChanged: (_) {},
            style: const Style(
              side: BorderSide(color: blue, width: 4),
              error: Style(side: BorderSide(color: yellow)),
            ),
          ),
        ),
      );
      expect(tester.lookIn(box).side?.color, yellow);
    });

    testWidgets('can be small and still be easy to hit', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper<bool?>(
            false,
            builder: (value, onChanged) =>
                StyledCheckbox(value: value, onChanged: onChanged),
          ),
        ),
      );
      final box = tester.getRect(find.byType(StyledCheckbox));
      expect(box.size, const Size(40, 40));
      await tester.tapAt(box.topLeft + const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(tester.kept<bool?>(), isTrue);
    });

    testWidgets('is disabled without a callback', (tester) async {
      await tester.pumpWidget(
        app(
          const StyledCheckbox(
            value: true,
            onChanged: null,
            label: Text('News'),
          ),
        ),
      );
      final looks = tester.looksIn(find.byType(StyledCheckbox));
      // The box and the label, but not the mark in the box once more.
      expect(looks.where((look) => look.opacity == 0.4), hasLength(2));
    });
  });

  group('StyledRadioGroup.custom', () {
    Widget sizes({String? first = 's', ValueChanged<String>? onChanged}) => app(
      Keeper<String?>(
        first,
        builder: (value, set) => StyledRadioGroup<String>.custom(
          value: value,
          onChanged: (value) {
            set(value);
            onChanged?.call(value);
          },
          semanticLabel: 'Size',
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StyledRadio(value: 's', label: Text('Small')),
              StyledRadio(value: 'm', label: Text('Medium'), enabled: false),
              StyledRadio(value: 'l', label: Text('Large')),
            ],
          ),
        ),
      ),
    );

    testWidgets('has one chosen value', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(sizes());
      await tester.tap(find.text('Large'));
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 'l');
      expect(
        tester.heard('Large'),
        isSemantics(isInMutuallyExclusiveGroup: true, isChecked: true),
      );
      expect(
        tester.heard('Small'),
        isSemantics(isInMutuallyExclusiveGroup: true, isChecked: false),
      );
      await tester.tap(find.text('Medium'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 'l');
      semantics.dispose();
    });

    testWidgets('can have other names for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          StyledRadioGroup<String>.custom(
            value: 's',
            onChanged: (_) {},
            semanticLabel: 'Size',
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledRadio(
                  value: 's',
                  label: Text('S'),
                  semanticLabel: 'Small',
                ),
                StyledRadio(value: 'l', semanticLabel: 'Large'),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.heard('Small'),
        isSemantics(label: 'Small', isChecked: true),
      );
      expect(tester.heard('Large'), isSemantics(isChecked: false));
      expect(find.semantics.byLabel(RegExp(r'^S$|S\n')), findsNothing);
      semantics.dispose();
    });

    testWidgets('has to be around its radios', (tester) async {
      await tester.pumpWidget(app(const StyledRadio(value: 's')));
      expect(
        (tester.takeException() as AssertionError).message,
        'A StyledRadio<String> has to be in a StyledRadioGroup<String>.',
      );
    });

    testWidgets('has radios that can get a FocusNode later', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      for (final focusNode in [null, node, null]) {
        await tester.pumpWidget(
          app(
            StyledRadioGroup<String>.custom(
              value: 's',
              onChanged: (_) {},
              child: StyledRadio(value: 's', focusNode: focusNode),
            ),
          ),
        );
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(node.hasFocus, focusNode == node);
        final look = tester.lookIn(find.byType(StyledRadio<String>));
        expect(look.outline, isNotNull);
      }
    });

    testWidgets('answers to a tap on the circle, and beside it', (
      tester,
    ) async {
      await tester.pumpWidget(sizes());
      Rect radio(int index) =>
          tester.getRect(find.byType(StyledRadio<String>).at(index));
      await tester.tapAt(radio(2).centerLeft + const Offset(10, 0));
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 'l');
      await tester.tapAt(radio(0).topLeft + const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 's');
    });

    testWidgets('is one stop for the keyboard, and the arrows choose', (
      tester,
    ) async {
      await tester.pumpWidget(sizes());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(tester.kept<String?>(), 'l');
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(tester.kept<String?>(), 's');
    });

    testWidgets('answers to a finger at once', (tester) async {
      await tester.pumpWidget(sizes());
      final radio = find.byType(StyledRadio<String>).first;
      expect(tester.lookIn(radio).overlayColor, isNull);
      final finger = await tester.startGesture(tester.getCenter(radio));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.lookIn(radio).overlayColor, isNotNull);
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.lookIn(radio).overlayColor, isNull);
    });

    testWidgets('can start without a choice', (tester) async {
      await tester.pumpWidget(sizes(first: null));
      final dots = [
        for (var i = 0; i < 3; i++)
          tester.lookIn(find.byType(StyledRadio<String>).at(i), 1).scale,
      ];
      expect(dots, [0, 0, 0]);
      await tester.tap(find.text('Small'));
      await tester.pumpAndSettle();
      expect(tester.kept<String?>(), 's');
    });
  });

  group('StyledSwitch', () {
    Widget wifi({TextDirection direction = TextDirection.ltr}) => app(
      direction: direction,
      Keeper(
        false,
        builder: (value, onChanged) => StyledSwitch(
          value: value,
          onChanged: onChanged,
          semanticLabel: 'WiFi',
        ),
      ),
    );

    testWidgets('goes on and off by a tap and by the keyboard', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(wifi());
      final control = find.byType(StyledSwitch);
      final off = tester.getCenter(find.byType(StyledSwitch));
      await tester.tapAt(off);
      await tester.pumpAndSettle();
      expect(tester.kept<bool>(), isTrue);
      expect(tester.lookIn(control).color, ink);
      expect(
        tester.heard('WiFi'),
        isSemantics(hasToggledState: true, isToggled: true, hasTapAction: true),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(tester.kept<bool>(), isFalse);
      semantics.dispose();
    });

    for (final direction in TextDirection.values) {
      testWidgets('can be pulled, ${direction.name}', (tester) async {
        await tester.pumpWidget(wifi(direction: direction));
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        final center = tester.getCenter(find.byType(StyledSwitch));
        // Slowly, and not far enough.
        var finger = await tester.startGesture(center);
        await finger.moveBy(Offset(20 * sign, 0));
        await finger.moveBy(Offset(4 * sign, 0));
        await tester.pump(const Duration(seconds: 1));
        await finger.up();
        await tester.pumpAndSettle();
        expect(tester.kept<bool>(), isFalse);
        // Far enough.
        finger = await tester.startGesture(center);
        await finger.moveBy(Offset(20 * sign, 0));
        await finger.moveBy(Offset(30 * sign, 0));
        await tester.pump(const Duration(seconds: 1));
        await finger.up();
        await tester.pumpAndSettle();
        expect(tester.kept<bool>(), isTrue);
        // A short swipe back.
        await tester.fling(
          find.byType(StyledSwitch),
          Offset(-30 * sign, 0),
          1000,
        );
        await tester.pumpAndSettle();
        expect(tester.kept<bool>(), isFalse);
      });
    }

    for (final direction in TextDirection.values) {
      testWidgets('keeps its thumb under a finger, ${direction.name}', (
        tester,
      ) async {
        await tester.pumpWidget(wifi(direction: direction));
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        final center = tester.getCenter(find.byType(StyledSwitch));
        double thumb() =>
            tester.getCenter(find.byType(StyledContainer).last).dx;
        Future<void> pullALittle(double way) async {
          final rest = thumb();
          final finger = await tester.startGesture(center);
          // It only starts to move when it is clear that this isn't a tap.
          await finger.moveBy(Offset(20 * way.sign, 0));
          await tester.pumpAndSettle();
          final start = thumb();
          await finger.moveBy(Offset(way, 0));
          await tester.pumpAndSettle();
          expect(thumb(), closeTo(start + way, 0.1));
          // This isn't far enough.
          await tester.pump(const Duration(seconds: 1));
          await finger.up();
          await tester.pumpAndSettle();
          expect(thumb(), closeTo(rest, 0.1));
        }

        final off = thumb();
        await pullALittle(5 * sign);
        await tester.tapAt(center);
        await tester.pumpAndSettle();
        expect((thumb() - off) * sign, greaterThan(15));
        await pullALittle(-5 * sign);
      });
    }

    testWidgets('has a thumb like the page, with any color of the texts', (
      tester,
    ) async {
      for (final (isDark, text) in const [
        (false, Color(0xFF000000)),
        (false, Color(0xFF2B2B2B)),
        (false, Color(0xFF374151)),
        (false, Color(0xFF49454F)),
        (false, Color(0xB3000000)),
        (true, Color(0xFFFFFFFF)),
        (true, Color(0xFFD1D5DB)),
        (true, Color(0xFFB0B0B8)),
      ]) {
        await tester.pumpWidget(
          app(
            isDark: isDark,
            DefaultTextStyle(
              style: TextStyle(color: text),
              child: StyledSwitch(value: false, onChanged: (_) {}),
            ),
          ),
        );
        final behind = isDark ? const Color(0xFF1B1B1F) : paper;
        final [track, thumb, ...] = tester.looksIn(find.byType(StyledSwitch));
        expect(thumb.color, behind, reason: '$text');
        final groove = Color.alphaBlend(track.color!, behind);
        expect(contrast(groove, behind), greaterThanOrEqualTo(3));
      }
    });

    testWidgets('has its label at the start, and is at the end', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: StyledSwitch(
              value: true,
              onChanged: (_) {},
              label: const Text('WiFi'),
            ),
          ),
        ),
      );
      final row = tester.getRect(find.byType(StyledSwitch));
      expect(row.width, 300);
      expect(tester.getRect(find.text('WiFi')).left, row.left);
    });

    testWidgets('keeps its thumb in the track, with any margin', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          app(
            key: ValueKey(direction),
            direction: direction,
            StyledSwitch(
              value: true,
              onChanged: (_) {},
              semanticLabel: 'WiFi',
              style: const Style(
                width: 60,
                height: 30,
                margin: EdgeInsets.fromLTRB(40, 5, 10, 25),
                padding: EdgeInsetsDirectional.fromSTEB(2, 4, 6, 8),
                selected: Style(color: green),
              ),
              thumbStyle: const Style(width: 18, height: 18, color: red),
            ),
          ),
        );
        Rect rect(Color color) => tester.getRect(
          find.byWidgetPredicate(
            (widget) =>
                widget is StyledContainer && widget.style.color == color,
          ),
        );
        final track = rect(green), thumb = rect(red);
        expect(track.size, const Size(60, 30));
        expect(thumb.size, const Size(18, 18));
        expect(
          direction == TextDirection.ltr
              ? track.right - thumb.right
              : thumb.left - track.left,
          6,
        );
        expect(thumb.top - track.top, 4);
      }
    });

    testWidgets('can cut its thumb off at the edge of the track', (
      tester,
    ) async {
      Future<Color> corner(Clip clipBehavior) async {
        await tester.pumpWidget(
          filmed(
            app(
              key: ValueKey(clipBehavior),
              StyledSwitch(
                value: false,
                onChanged: (_) {},
                semanticLabel: 'WiFi',
                style: Style(
                  width: 60,
                  height: 30,
                  padding: EdgeInsets.zero,
                  clipBehavior: clipBehavior,
                ),
                thumbStyle: const Style(
                  width: 30,
                  height: 30,
                  shape: RoundedRectangleBorder(),
                  color: red,
                ),
              ),
            ),
          ),
        );
        final box = tester.getRect(find.byType(StyledSwitch));
        final track = Rect.fromCenter(
          center: box.center,
          width: 60,
          height: 30,
        );
        expect(await colorAt(tester, track.centerLeft + _inside), red);
        return colorAt(tester, track.topLeft + _inside);
      }

      expect(await corner(Clip.none), red);
      expect(await corner(Clip.antiAlias), paper);
    });

    testWidgets('can have a thumb that is larger than the track', (
      tester,
    ) async {
      await tester.pumpWidget(
        filmed(
          app(
            StyledSwitch(
              value: false,
              onChanged: (_) {},
              semanticLabel: 'WiFi',
              style: const Style(
                height: 14,
                width: 40,
                side: BorderSide(color: ink, width: 2),
              ),
              thumbStyle: const Style(width: 24, height: 24, color: red),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(StyledSwitch));
      final track = Rect.fromCenter(center: box.center, width: 40, height: 14);
      final thumb = track.centerLeft + const Offset(3 + 12, 0);
      expect(await colorAt(tester, thumb + const Offset(0, 10)), red);
      expect(await colorAt(tester, thumb + const Offset(0, 6)), red);
      expect(
        await colorAt(tester, track.bottomCenter + const Offset(9, -1)),
        ink,
      );
    });

    testWidgets('has room for a label in a row, too', (tester) async {
      await tester.pumpWidget(
        app(
          Row(
            children: [
              StyledSwitch(
                value: true,
                onChanged: (_) {},
                label: const Text('WiFi'),
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(StyledSwitch)).width, lessThan(200));
    });
  });
}

/// A pixel that is surely in a box, from one of its corners.
const _inside = Offset(1, 1);
