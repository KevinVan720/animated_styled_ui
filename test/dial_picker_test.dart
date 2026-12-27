import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/dial_lines.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  const thumbColor = Color(0xFF112233);

  Widget dial({
    double first = 20,
    double min = 0,
    double max = 100,
    double step = 1,
    int majorEvery = 10,
    TextDirection direction = TextDirection.ltr,
    ValueChanged<double>? onChangeStart,
    ValueChanged<double>? onChangeEnd,
    FocusNode? focusNode,
    bool autofocus = false,
  }) => app(
    direction: direction,
    Keeper(
      first,
      builder: (value, onChanged) => StyledDialPicker(
        value: value,
        onChanged: onChanged,
        onChangeStart: onChangeStart,
        onChangeEnd: onChangeEnd,
        min: min,
        max: max,
        step: step,
        majorEvery: majorEvery,
        labelText: 'Warmth',
        valueFormat: const RawChartValueFormat(suffix: ' °C'),
        thumbStyle: const Style(color: thumbColor),
        focusNode: focusNode,
        autofocus: autofocus,
      ),
    ),
  );

  /// The middle of the ring's line, this [fraction] of the way from its start.
  Offset onRing(
    WidgetTester tester,
    double fraction, {
    TextDirection direction = TextDirection.ltr,
    double radius = 78,
  }) {
    final angle = (0.75 * fraction - 0.375) * 2 * pi;
    return tester.getCenter(find.byType(StyledDialPicker)) +
        Offset(
              direction == TextDirection.ltr ? sin(angle) : -sin(angle),
              -cos(angle),
            ) *
            radius;
  }

  final thumb = find.byWidgetPredicate(
    (widget) => widget is Part && widget.look.color == thumbColor,
  );

  for (final direction in TextDirection.values) {
    group('In a page that goes ${direction.name},', () {
      Offset at(WidgetTester tester, double fraction) =>
          onRing(tester, fraction, direction: direction);

      testWidgets('a press chooses the number at that place', (tester) async {
        await tester.pumpWidget(dial(direction: direction));
        expect(
          tester.getCenter(thumb),
          within(distance: 0.6, from: at(tester, 0.2)),
        );
        for (final fraction in [0.0, 0.33, 0.5, 0.9, 1.0]) {
          await tester.tapAt(at(tester, fraction));
          await tester.pumpAndSettle();
          expect(tester.kept<double>(), closeTo(fraction * 100, 0.51));
          expect(
            tester.getCenter(thumb),
            within(distance: 2.5, from: at(tester, fraction)),
          );
        }
      });

      testWidgets('the thumb stays with a finger', (tester) async {
        await tester.pumpWidget(dial(direction: direction));
        final finger = await tester.startGesture(at(tester, 0.2));
        for (final fraction in [0.22, 0.24]) {
          await finger.moveTo(at(tester, fraction));
          await tester.pumpAndSettle();
        }
        for (var fraction = 0.25; fraction < 0.9; fraction += 0.05) {
          await finger.moveTo(at(tester, fraction));
          await tester.pump(const Duration(milliseconds: 16));
          // Half of a step is less than two pixels.
          expect(
            tester.getCenter(thumb),
            within(distance: 2.5, from: at(tester, fraction)),
          );
        }
        await finger.up();
        await tester.pumpAndSettle();
      });

      testWidgets('keys move it along the ring', (tester) async {
        await tester.pumpWidget(dial(direction: direction));
        await tester.pressKey(LogicalKeyboardKey.tab);
        final (more, less) = direction == TextDirection.ltr
            ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
            : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
        for (final (key, value) in [
          (more, 21.0),
          (more, 22.0),
          (less, 21.0),
          (LogicalKeyboardKey.arrowUp, 22.0),
          (LogicalKeyboardKey.arrowDown, 21.0),
          (LogicalKeyboardKey.pageUp, 31.0),
          (LogicalKeyboardKey.pageDown, 21.0),
          (LogicalKeyboardKey.end, 100.0),
          (more, 100.0),
          (LogicalKeyboardKey.home, 0.0),
          (less, 0.0),
        ]) {
          await tester.pressKey(key);
          expect(tester.kept<double>(), value, reason: key.keyLabel);
        }
      });
    });
  }

  testWidgets('It snaps to its steps', (tester) async {
    await tester.pumpWidget(dial(first: 21, min: 10, max: 30, step: 0.5));
    await tester.tapAt(onRing(tester, 0.612));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 22);
    expect(find.text('22 °C'), findsOne);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(tester.kept<double>(), 22.5);
    expect(find.text('22.5 °C'), findsOne);
    expect(find.text('22 °C'), findsNothing);
  });

  testWidgets('Only whole steps can be chosen, also near the end', (
    tester,
  ) async {
    await tester.pumpWidget(dial(first: 6, max: 11, step: 3));
    await tester.tapAt(onRing(tester, 1));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 9);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(tester.kept<double>(), 9);
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.kept<double>(), 6);
    await tester.pressKey(LogicalKeyboardKey.end);
    expect(tester.kept<double>(), 9);
  });

  testWidgets('Its numbers are clean', (tester) async {
    await tester.pumpWidget(dial(first: 0, max: 1, step: 0.1));
    await tester.tapAt(onRing(tester, 0.3));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 0.3);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(tester.kept<double>(), 0.6);
  });

  testWidgets('It glides from step to step if there are only a few', (
    tester,
  ) async {
    await tester.pumpWidget(dial(first: 0, max: 4));
    final finger = await tester.startGesture(onRing(tester, 0));
    for (final fraction in [0.25, 0.5]) {
      await finger.moveTo(onRing(tester, fraction));
      await tester.pumpAndSettle();
    }
    await finger.moveTo(onRing(tester, 0.7));
    final start = tester.getCenter(thumb);
    await tester.pump();
    var last = start, largest = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = tester.getCenter(thumb);
      largest = max(largest, (now - last).distance);
      last = now;
    }
    expect(tester.kept<double>(), 3);
    expect(last, within(distance: 0.6, from: onRing(tester, 0.75)));
    expect(largest, lessThan((last - start).distance / 4));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('It moves evenly to where somebody has pressed', (tester) async {
    await tester.pumpWidget(dial(first: 0));
    final start = tester.getCenter(thumb);
    await tester.tapAt(onRing(tester, 1));
    await tester.pump();
    var last = start, length = 0.0, largest = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = tester.getCenter(thumb);
      // It goes along the ring, and not across it.
      expect(
        (now - tester.getCenter(find.byType(StyledDialPicker))).distance,
        closeTo(78, 0.6),
      );
      largest = max(largest, (now - last).distance);
      length += (now - last).distance;
      last = now;
    }
    expect(length, closeTo(0.75 * 2 * pi * 78, 10));
    expect(largest, lessThan(length / 4));
  });

  testWidgets('Nobody gets from one end to the other through the gap', (
    tester,
  ) async {
    await tester.pumpWidget(dial(first: 90));
    final finger = await tester.startGesture(onRing(tester, 0.9));
    // The gap is a third as long as the ring.
    for (var fraction = 0.95; fraction < 1.7; fraction += 0.05) {
      await finger.moveTo(onRing(tester, fraction));
      await tester.pump(const Duration(milliseconds: 16));
      if (fraction >= 1) expect(tester.kept<double>(), 100);
    }
    // On the way back, it only moves again when the finger is there.
    for (var fraction = 1.65; fraction > 0.5; fraction -= 0.05) {
      await finger.moveTo(onRing(tester, fraction));
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.kept<double>(),
        closeTo(min(fraction, 1) * 100, 0.6),
        reason: '$fraction',
      );
    }
    await finger.up();
    await tester.pumpAndSettle();
  });

  group('In a list,', () {
    Future<ScrollController> show(WidgetTester tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        app(
          isCentered: false,
          Keeper(
            0.0,
            builder: (value, onChanged) => ListView(
              controller: scroll,
              children: [
                const SizedBox(height: 100),
                StyledDialPicker(
                  value: value,
                  onChanged: onChanged,
                  semanticLabel: 'Volume',
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      return scroll;
    }

    testWidgets('a finger on the ring can go up without scrolling', (
      tester,
    ) async {
      final scroll = await show(tester);
      final finger = await tester.startGesture(onRing(tester, 0.1));
      for (var fraction = 0.11; fraction < 0.305; fraction += 0.01) {
        await finger.moveTo(onRing(tester, fraction));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.kept<double>(), 30);
      expect(scroll.offset, 0);
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a finger in the middle scrolls, and chooses nothing', (
      tester,
    ) async {
      final scroll = await show(tester);
      final center = tester.getCenter(find.byType(StyledDialPicker));
      await tester.dragFrom(center + const Offset(20, 0), const Offset(0, -90));
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(50));
      expect(tester.kept<double>(), 0);
      // It can still choose something with a tap.
      final top = tester.getCenter(find.byType(StyledDialPicker));
      await tester.tapAt(top + const Offset(0, -20));
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), 50);
    });

    testWidgets('a trackpad scrolls', (tester) async {
      final scroll = await show(tester);
      final trackpad = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      final place = onRing(tester, 0.2);
      await trackpad.panZoomStart(place);
      for (var way = 0.0; way > -100; way -= 20) {
        await trackpad.panZoomUpdate(place, pan: Offset(0, way));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await trackpad.panZoomEnd();
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(40));
      expect(tester.kept<double>(), 0);
    });
  });

  testWidgets('A finger in the middle can drag it on a page', (tester) async {
    await tester.pumpWidget(dial());
    final center = tester.getCenter(find.byType(StyledDialPicker));
    final finger = await tester.startGesture(center + const Offset(-30, 0));
    await finger.moveBy(const Offset(0, -40));
    await tester.pump(const Duration(milliseconds: 16));
    await finger.moveTo(center + const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 50);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('It says when somebody starts and ends', (tester) async {
    final log = <(String, double)>[];
    await tester.pumpWidget(
      dial(
        onChangeStart: (value) => log.add(('start', value)),
        onChangeEnd: (value) => log.add(('end', value)),
      ),
    );
    final finger = await tester.startGesture(onRing(tester, 0.3));
    await tester.pump();
    expect(log, [('start', 20)]);
    await finger.moveTo(onRing(tester, 0.4));
    await finger.moveTo(onRing(tester, 0.5));
    await tester.pump();
    expect(log, [('start', 20)]);
    await finger.up();
    await tester.pumpAndSettle();
    expect(log, [('start', 20), ('end', 50)]);
    log.clear();
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(log, [('start', 50), ('end', 51)]);
    log.clear();
    await tester.tapAt(tester.getCenter(find.text('51 °C')));
    await tester.pumpAndSettle();
    expect(log, hasLength(2));
  });

  testWidgets('A number turns into the next one, but not below a finger', (
    tester,
  ) async {
    await tester.pumpWidget(dial());
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('20 °C'), findsOne);
    expect(find.text('100 °C'), findsOne);
    await tester.pumpAndSettle();
    expect(find.text('20 °C'), findsNothing);
    final finger = await tester.startGesture(onRing(tester, 0.5));
    await tester.pumpAndSettle();
    await finger.moveTo(onRing(tester, 0.6));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('60 °C'), findsOne);
    expect(find.text('50 °C'), findsNothing);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('A screen reader hears a slider, and nothing twice', (
    tester,
  ) async {
    await tester.pumpWidget(dial(first: 99));
    final node = tester.heard('Warmth');
    expect(
      node,
      isSemantics(
        label: 'Warmth',
        value: '99 °C',
        increasedValue: '100 °C',
        decreasedValue: '98 °C',
        isSlider: true,
        isFocusable: true,
        isEnabled: true,
        hasEnabledState: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    expect(find.semantics.byLabel('99 °C'), findsNothing);
    tester.semantics.increase(find.semantics.byLabel('Warmth'));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 100);
    expect(
      tester.heard('Warmth'),
      isSemantics(value: '100 °C', hasIncreaseAction: false),
    );
  });

  testWidgets('It can have another name for a screen reader', (tester) async {
    await tester.pumpWidget(
      app(
        StyledDialPicker(
          value: 5,
          onChanged: (_) {},
          labelText: 'Bed',
          semanticLabel: 'Warmth of the bedroom',
        ),
      ),
    );
    expect(find.text('5'), findsOne);
    expect(tester.heard('Warmth of the bedroom'), isSemantics(value: '5'));
    expect(find.semantics.byLabel('Bed'), findsNothing);
  });

  testWidgets('It is one stop for the keyboard, and shows it', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(dial(focusNode: focusNode, autofocus: true));
    await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(focusNode.hasFocus, isTrue);
    expect(tester.widget<Part>(thumb).look.outline?.width, 2);
    // Somebody who presses it doesn't need that.
    await tester.tapAt(onRing(tester, 0.5));
    await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);
  });

  group('Without onChanged,', () {
    testWidgets('it is disabled', (tester) async {
      await tester.pumpWidget(
        app(
          const StyledDialPicker(
            value: 20,
            onChanged: null,
            labelText: 'Warmth',
            thumbStyle: Style(color: thumbColor),
          ),
        ),
      );
      await tester.tapAt(onRing(tester, 0.7));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(find.text('20'), findsOne);
      expect(tester.lookIn(find.byType(StyledDialPicker)).opacity, 0.4);
      expect(
        tester.heard('Warmth'),
        isSemantics(
          value: '20',
          isSlider: true,
          hasEnabledState: true,
          isEnabled: false,
          isFocusable: false,
          hasIncreaseAction: false,
        ),
      );
    });

    testWidgets('a drag ends, and it still works later', (tester) async {
      final log = <(String, double)>[];
      final isOn = ValueNotifier(true);
      addTearDown(isOn.dispose);
      await tester.pumpWidget(
        app(
          ValueListenableBuilder(
            valueListenable: isOn,
            builder: (context, isOn, _) => Keeper(
              20.0,
              builder: (value, onChanged) => StyledDialPicker(
                value: value,
                onChanged: isOn ? onChanged : null,
                onChangeStart: (value) => log.add(('start', value)),
                onChangeEnd: (value) => log.add(('end', value)),
                thumbStyle: const Style(color: thumbColor),
              ),
            ),
          ),
        ),
      );
      final finger = await tester.startGesture(onRing(tester, 0.3));
      await finger.moveTo(onRing(tester, 0.4));
      await tester.pump();
      expect(tester.widget<Part>(thumb).states, contains(WidgetState.pressed));
      isOn.value = false;
      await tester.pumpAndSettle();
      expect(log, [('start', 20), ('end', 40)]);
      await finger.moveTo(onRing(tester, 0.8));
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), 40);
      isOn.value = true;
      await tester.pumpAndSettle();
      expect(
        tester.widget<Part>(thumb).states,
        isNot(anyElement(anyOf(WidgetState.pressed, WidgetState.dragged))),
      );
      log.clear();
      await tester.tapAt(onRing(tester, 0.8));
      await tester.pumpAndSettle();
      expect(log, [('start', 40), ('end', 80)]);
    });
  });

  testWidgets('It only shows what the app says', (tester) async {
    await tester.pumpWidget(
      app(
        StyledDialPicker(
          value: 20,
          onChanged: (_) {},
          thumbStyle: const Style(color: thumbColor),
        ),
      ),
    );
    final before = tester.getCenter(thumb);
    await tester.tapAt(onRing(tester, 0.7));
    await tester.pumpAndSettle();
    expect(tester.getCenter(thumb), before);
    expect(find.text('20'), findsOne);
  });

  testWidgets('A number that does not fit is at the closest end', (
    tester,
  ) async {
    for (final (value, end) in [(-20.0, 0.0), (500.0, 1.0)]) {
      await tester.pumpWidget(
        app(
          StyledDialPicker(
            value: value,
            onChanged: (_) {},
            thumbStyle: const Style(color: thumbColor),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getCenter(thumb),
        within(distance: 0.6, from: onRing(tester, end)),
      );
    }
  });

  group('The lines', () {
    (List<double>, List<double>) lines(WidgetTester tester) =>
        switch ([...tester.widgetList<DialLines>(find.byType(DialLines))]) {
          [final short, final long] => (short.fractions, long.fractions),
          _ => throw StateError('There are two kinds of lines.'),
        };

    testWidgets('are at every step, and some are longer', (tester) async {
      await tester.pumpWidget(dial(max: 20, step: 0.5));
      final (short, long) = lines(tester);
      expect(long, [0, 0.25, 0.5, 0.75, 1]);
      expect(short, hasLength(36));
      await tester.pumpWidget(dial(max: 20, step: 0.5, majorEvery: 4));
      expect(lines(tester).$2, hasLength(11));
    });

    testWidgets('are never too close to each other', (tester) async {
      for (final (max, step) in [(100.0, 1.0), (1e3, 1.0), (1e6, 1.0)]) {
        await tester.pumpWidget(dial(first: 0, max: max, step: step));
        final (short, long) = lines(tester);
        expect(short.length + long.length, inInclusiveRange(15, 60));
      }
    });

    testWidgets('end with the last whole step', (tester) async {
      // A range that ends in the middle of a step.
      await tester.pumpWidget(dial(first: 0, max: 7.5, majorEvery: 5));
      final (short, long) = lines(tester);
      expect([...short, ...long]..sort(), [
        for (var i = 0; i <= 7; i++) closeTo(i / 7.5, 1e-9),
      ]);
    });

    Widget colored(Color color, {double max = 20, Style? more}) => app(
      StyledDialPicker(
        value: 0,
        max: max,
        onChanged: (_) {},
        tickStyle: Style(
          color: color,
          width: 8,
          height: 12,
          shape: const RoundedRectangleBorder(),
          selected: Style(color: color, height: 12),
          motion: const StyleMotion.curve(
            Duration(milliseconds: 200),
            Curves.linear,
          ),
        ).merge(more),
      ),
    );
    // The middle of a line at the top: 84 - 11 - 5 - 6.
    Offset line(WidgetTester tester, double fraction) =>
        onRing(tester, fraction, radius: 62);

    testWidgets('look like all others on the way to another style', (
      tester,
    ) async {
      await tester.pumpWidget(filmed(colored(red, max: 10)));
      expect(await colorAt(tester, line(tester, 0.5)), red);
      expect(await colorAt(tester, line(tester, 0.6)), red);
      expect(await colorAt(tester, line(tester, 0.55)), paper);
      await tester.pumpWidget(filmed(colored(blue, max: 10)));
      await tester.pump(const Duration(milliseconds: 100));
      final now = await colorAt(tester, line(tester, 0.6));
      expect(now, isNot(anyOf(red, blue, paper)));
      // Now, there are more of them.
      await tester.pumpWidget(filmed(colored(blue)));
      for (final fraction in [0.25, 0.5, 0.55, 0.6]) {
        expect(await colorAt(tester, line(tester, fraction)), now);
      }
      await tester.pumpAndSettle();
      expect(await colorAt(tester, line(tester, 0.55)), blue);
    });

    testWidgets('are moved, turned and scaled one by one', (tester) async {
      await tester.pumpWidget(
        filmed(colored(red, more: const Style(offset: Offset(0, 14)))),
      );
      for (final fraction in [0.05, 0.25, 0.5, 0.85]) {
        expect(await colorAt(tester, line(tester, fraction)), paper);
        expect(
          await colorAt(tester, onRing(tester, fraction, radius: 48)),
          red,
        );
      }
      await tester.pumpWidget(
        filmed(colored(red, more: const Style(turns: 0.25, scale: 1.5))),
      );
      await tester.pumpAndSettle();
      final center = tester.getCenter(find.byType(StyledDialPicker));
      for (final fraction in [0.05, 0.25, 0.5, 0.85]) {
        final middle = line(tester, fraction);
        final out = (middle - center) / 62;
        final along = Offset(-out.dy, out.dx);
        expect(await colorAt(tester, middle), red);
        expect(await colorAt(tester, middle + along * 7.5), red);
        expect(await colorAt(tester, middle + out * 7.5), paper);
      }
    });
  });

  // Both show their texts in the same way.
  for (final (name, width) in [('dial', 130.0), ('gauge', 100.0)]) {
    testWidgets('The texts in a $name get smaller before a word breaks', (
      tester,
    ) async {
      const style = Style(side: BorderSide(width: 16));
      for (final (label, scale, lines) in [
        ('Warm', 1.0, 1),
        ('Temperature', 1.0, 1),
        ('Warmth in here', 1.0, 3),
        ('A 4', 1.0, 1),
        // Larger letters don't need more lines.
        ('A 4', 2.0, 1),
        ('Warmth in here', 2.0, 3),
      ]) {
        await tester.pumpWidget(
          app(
            textScale: scale,
            name == 'dial'
                ? StyledDialPicker(
                    value: 40,
                    onChanged: (_) {},
                    labelText: label,
                    size: width,
                    style: style,
                  )
                : StyledGauge(
                    value: 0.4,
                    labelText: label,
                    size: width,
                    style: style,
                  ),
          ),
        );
        final text = find.descendant(
          of: find.text(label),
          matching: find.byType(RichText),
        );
        final paragraph = tester.renderObject<RenderParagraph>(text);
        final size = paragraph.size;
        expect(size.height, 13 * scale * lines, reason: '$label x$scale');
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        for (final word in RegExp(r'\w+').allMatches(label)) {
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          );
          expect(boxes, hasLength(1), reason: '${word[0]} of $label');
        }
        // While it takes the place of the last one, it already has its lines.
        for (var frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(paragraph.size, size);
        }
        await tester.pumpAndSettle();
        final box = tester.getRect(text);
        final center = tester.getCenter(
          find.byType(name == 'dial' ? StyledDialPicker : StyledGauge),
        );
        expect(box.center.dx, closeTo(center.dx, 0.01));
        expect(
          (box.bottomLeft - center).distance,
          lessThanOrEqualTo(width / 2 - 16),
        );
      }
    });
  }

  testWidgets('Its thumb can be larger than the ring is thick', (tester) async {
    Future<void> show(double thumb, double line) => tester.pumpWidget(
      app(
        StyledDialPicker(
          value: 50,
          onChanged: (_) {},
          style: Style(side: BorderSide(width: line)),
          thumbStyle: Style(width: thumb, height: thumb, color: thumbColor),
        ),
      ),
    );
    final dial = find.byType(StyledDialPicker);
    for (final (size, line) in [(40.0, 4.0), (10.0, 30.0)]) {
      await show(size, line);
      await tester.pumpAndSettle();
      expect(tester.getSize(dial), const Size(180, 180));
      expect(
        tester.getRect(thumb).center.dy,
        closeTo(tester.getRect(dial).top + max(size, line) / 2, 0.01),
      );
    }
  });
}
