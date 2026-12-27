import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  const frame = Duration(milliseconds: 16);
  const markColor = Color(0xFF112233);
  final ruler = find.byType(StyledRulerPicker);
  final mark = find.byWidgetPredicate(
    (widget) => widget is Part && widget.look.color == markColor,
  );

  /// A ruler from 30 to 150 kg, which has a line after every 10 pixels.
  Widget shown({
    double first = 70,
    double min = 30,
    double max = 150,
    double step = 1,
    int majorEvery = 10,
    TextDirection direction = TextDirection.ltr,
    ValueChanged<double>? onChangeStart,
    ValueChanged<double>? onChangeEnd,
    FocusNode? focusNode,
    bool autofocus = false,
    Style? style,
    Style? tickStyle,
    Style? labelStyle,
    double textScale = 1,
  }) => app(
    direction: direction,
    textScale: textScale,
    Keeper(
      first,
      builder: (value, onChanged) => SizedBox(
        width: 300,
        child: StyledRulerPicker(
          value: value,
          onChanged: onChanged,
          onChangeStart: onChangeStart,
          onChangeEnd: onChangeEnd,
          min: min,
          max: max,
          step: step,
          majorEvery: majorEvery,
          valueFormat: const RawChartValueFormat(suffix: ' kg'),
          semanticLabel: 'Weight',
          focusNode: focusNode,
          autofocus: autofocus,
          style: style,
          tickStyle: tickStyle,
          labelStyle: labelStyle,
          indicatorStyle: const Style(color: markColor),
        ),
      ),
    ),
  );

  /// How far this number is to the right of the mark.
  double wayTo(WidgetTester tester, String text) =>
      tester.getCenter(find.text(text)).dx - tester.getCenter(mark).dx;

  for (final direction in TextDirection.values) {
    group('In a page that goes ${direction.name},', () {
      final sign = direction == TextDirection.ltr ? 1 : -1;

      testWidgets('each number is at its line', (tester) async {
        await tester.pumpWidget(shown(first: 68, direction: direction));
        expect(tester.getSize(ruler).width, 300);
        expect(tester.getCenter(mark).dx, tester.getCenter(ruler).dx);
        expect(wayTo(tester, '60 kg'), -80 * sign);
        expect(wayTo(tester, '70 kg'), 20 * sign);
        expect(wayTo(tester, '80 kg'), 120 * sign);
      });

      testWidgets('the lines stay with a finger', (tester) async {
        await tester.pumpWidget(shown(direction: direction));
        final finger = await tester.startGesture(tester.getCenter(ruler));
        await finger.moveBy(Offset(-30.0 * sign, 0));
        await tester.pumpAndSettle();
        final start = wayTo(tester, '70 kg');
        for (var way = 0.0; way > -80; way -= 8) {
          expect(wayTo(tester, '70 kg') - start, closeTo(way * sign, 1e-6));
          final shown = 70 - wayTo(tester, '70 kg') * sign / 10;
          expect(tester.kept<double>(), closeTo(shown, 0.501));
          await finger.moveBy(Offset(-8.0 * sign, 0));
          await tester.pump(frame);
        }
        expect(tester.kept<double>(), greaterThan(76));
        await finger.up();
        await tester.pumpAndSettle();
      });

      testWidgets('a tap goes to that line', (tester) async {
        final log = <(String, double)>[];
        await tester.pumpWidget(
          shown(
            direction: direction,
            onChangeStart: (value) => log.add(('start', value)),
            onChangeEnd: (value) => log.add(('end', value)),
          ),
        );
        await tester.tapAt(tester.getCenter(ruler) + Offset(52.0 * sign, 5));
        await tester.pump();
        expect(tester.kept<double>(), 75);
        expect(log, [('start', 70), ('end', 75)]);
        await tester.pump(frame);
        await tester.pump(frame);
        expect(wayTo(tester, '70 kg').abs(), inExclusiveRange(1, 49));
        await tester.pumpAndSettle();
        expect(wayTo(tester, '70 kg'), closeTo(-50 * sign, 0.05));
      });

      testWidgets('keys move it', (tester) async {
        await tester.pumpWidget(shown(direction: direction));
        await tester.pressKey(LogicalKeyboardKey.tab);
        final (more, less) = direction == TextDirection.ltr
            ? (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft)
            : (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight);
        for (final (key, value) in [
          (more, 71.0),
          (more, 72.0),
          (less, 71.0),
          (LogicalKeyboardKey.arrowUp, 72.0),
          (LogicalKeyboardKey.arrowDown, 71.0),
          (LogicalKeyboardKey.pageUp, 81.0),
          (LogicalKeyboardKey.pageDown, 71.0),
          (LogicalKeyboardKey.end, 150.0),
          (more, 150.0),
          (LogicalKeyboardKey.home, 30.0),
          (less, 30.0),
        ]) {
          await tester.pressKey(key);
          expect(tester.kept<double>(), value, reason: key.keyLabel);
        }
        expect(wayTo(tester, '30 kg'), closeTo(0, 0.05));
      });
    });
  }

  group('After a fling,', () {
    testWidgets('it gets slower and stops at a line', (tester) async {
      final log = <(String, double)>[];
      await tester.pumpWidget(
        shown(
          max: 1000,
          onChangeStart: (value) => log.add(('start', value)),
          onChangeEnd: (value) => log.add(('end', value)),
        ),
      );
      await tester.flingFrom(
        tester.getCenter(ruler),
        const Offset(-60, 0),
        900,
      );
      await tester.pump();
      double shownNow() {
        // One of the numbers can always be seen.
        for (var number = 30; number < 1000; number += 10) {
          final text = find.text('$number kg');
          if (!tester.any(text)) continue;
          return number - wayTo(tester, '$number kg') / 10;
        }
        throw StateError('There are no numbers.');
      }

      var last = shownNow(), speed = double.infinity;
      var frames = 0;
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(frame);
        final now = shownNow();
        expect(now - last, inInclusiveRange(-0.02, speed + 0.02));
        expect(tester.kept<double>(), closeTo(now, 0.501));
        // The finger was at 14 pixels per frame.
        if (frames == 0) expect(now - last, closeTo(1.4, 0.2));
        speed = now - last;
        last = now;
        frames++;
      }
      expect(frames, greaterThan(60));
      expect(last, closeTo(tester.kept<double>(), 0.001));
      expect(last, greaterThan(100));
      expect(log, [('start', 70), ('end', tester.kept<double>())]);
    });

    testWidgets('it never goes beyond an end', (tester) async {
      await tester.pumpWidget(shown(first: 140));
      await tester.flingFrom(
        tester.getCenter(ruler),
        const Offset(-60, 0),
        3000,
      );
      var isThere = false;
      for (var i = 0; i < 200; i++) {
        await tester.pump(frame);
        expect(wayTo(tester, '150 kg'), greaterThan(-0.01));
        isThere |= wayTo(tester, '150 kg') < 0.5;
      }
      expect(isThere, isTrue);
      expect(tester.kept<double>(), 150);
    });

    testWidgets('a tap only stops it', (tester) async {
      final log = <(String, double)>[];
      await tester.pumpWidget(
        shown(max: 1000, onChangeEnd: (value) => log.add(('end', value))),
      );
      await tester.flingFrom(
        tester.getCenter(ruler),
        const Offset(-60, 0),
        2000,
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(frame);
      }
      final value = tester.kept<double>();
      final finger = await tester.startGesture(
        tester.getCenter(ruler) + const Offset(90, 0),
      );
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.kept<double>(), value);
      expect(log, isEmpty);
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), closeTo(value, 1));
      expect(log, [('end', tester.kept<double>())]);
    });

    testWidgets('a key stops it, and goes on from there', (tester) async {
      final log = <(String, double)>[];
      await tester.pumpWidget(
        shown(
          max: 1000,
          onChangeStart: (value) => log.add(('start', value)),
          onChangeEnd: (value) => log.add(('end', value)),
        ),
      );
      await tester.flingFrom(
        tester.getCenter(ruler),
        const Offset(-60, 0),
        1500,
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      final value = tester.kept<double>();
      expect(value, greaterThan(80));
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(tester.kept<double>(), value + 1);
      expect(log, [
        ('start', 70),
        ('end', value),
        ('start', value),
        ('end', value + 1),
      ]);
      final number = (value / 10).floor() * 10;
      expect(
        wayTo(tester, '$number kg'),
        closeTo((number - value - 1) * 10, 0.05),
      );
    });

    testWidgets('a finger can go on', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        shown(
          max: 1000,
          onChangeStart: (value) => log.add('start'),
          onChangeEnd: (value) => log.add('end'),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.flingFrom(
          tester.getCenter(ruler),
          const Offset(-60, 0),
          1500,
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(log, ['start']);
      await tester.pumpAndSettle();
      expect(log, ['start', 'end']);
    });
  });

  testWidgets('Without a fling, it goes to the closest line', (tester) async {
    await tester.pumpWidget(shown());
    final finger = await tester.startGesture(tester.getCenter(ruler));
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-16, 0));
    await tester.pump(const Duration(seconds: 1));
    final value = tester.kept<double>();
    expect(wayTo(tester, '70 kg') % 10, isNot(closeTo(0, 1)));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), value);
    expect(wayTo(tester, '70 kg'), closeTo((70 - value) * 10, 0.05));
  });

  testWidgets('It snaps to its steps, and its numbers are clean', (
    tester,
  ) async {
    final values = <double>[];
    await tester.pumpWidget(
      app(
        Keeper(
          0.0,
          builder: (value, onChanged) => StyledRulerPicker(
            value: value,
            onChanged: (value) {
              values.add(value);
              onChanged(value);
            },
            max: 1,
            step: 0.1,
            majorEvery: 5,
          ),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    for (var i = 0; i < 10; i++) {
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
    }
    await tester.tapAt(tester.getCenter(ruler) - const Offset(71, 0));
    await tester.pumpAndSettle();
    expect(values, [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1, 0.3]);
    expect(find.text('0.5'), findsOne);
  });

  testWidgets('It ends at its last whole step', (tester) async {
    await tester.pumpWidget(
      shown(first: 6, min: 0, max: 11, step: 3, majorEvery: 1),
    );
    expect(find.text('9 kg'), findsOne);
    expect(find.text('11 kg'), findsNothing);
    await tester.tapAt(tester.getCenter(ruler) + const Offset(90, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 9);
    await tester.pressKey(LogicalKeyboardKey.end);
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(tester.kept<double>(), 9);
    await tester.drag(ruler, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 9);
  });

  group('The app', () {
    testWidgets('can move it, but not away from a finger', (tester) async {
      await tester.pumpWidget(shown());
      final keeper = tester.state<KeeperState<double>>(
        find.byType(Keeper<double>),
      );
      keeper.set(80);
      await tester.pump();
      var last = 0.0, largest = 0.0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(frame);
        final way = wayTo(tester, '70 kg');
        largest = max(largest, (way - last).abs());
        last = way;
      }
      expect(last, closeTo(-100, 0.05));
      expect(largest, lessThan(30));

      final finger = await tester.startGesture(tester.getCenter(ruler));
      await finger.moveBy(const Offset(20, 0));
      await finger.moveBy(const Offset(20, 0));
      await tester.pump(frame);
      final way = wayTo(tester, '80 kg');
      keeper.set(120);
      await tester.pumpAndSettle();
      expect(wayTo(tester, '80 kg'), way);
      await finger.up();
      await tester.pumpAndSettle();
      // Nothing has come below the mark since then, so this is still 120.
      expect(tester.kept<double>(), 120);
      expect(wayTo(tester, '120 kg'), closeTo(0, 0.05));
    });

    testWidgets('can refuse a number', (tester) async {
      await tester.pumpWidget(
        app(
          StyledRulerPicker(
            value: 70,
            onChanged: (_) {},
            indicatorStyle: const Style(color: markColor),
          ),
        ),
      );
      await tester.drag(ruler, const Offset(-60, 0));
      await tester.pump(frame);
      expect(wayTo(tester, '70'), lessThan(-30));
      await tester.pumpAndSettle();
      expect(wayTo(tester, '70'), closeTo(0, 0.05));
    });

    testWidgets('can have a number between two lines, or outside of them', (
      tester,
    ) async {
      await tester.pumpWidget(shown(first: 38.5));
      final keeper = tester.state<KeeperState<double>>(
        find.byType(Keeper<double>),
      );
      expect(wayTo(tester, '30 kg'), closeTo(-85, 1e-6));
      for (final (value, number) in [(-5.0, '30 kg'), (900.0, '150 kg')]) {
        keeper.set(value);
        await tester.pumpAndSettle();
        expect(wayTo(tester, number), closeTo(0, 0.05));
      }
    });

    testWidgets('can change the scale, and the number stays', (tester) async {
      Widget at({required double min, double step = 1}) => app(
        SizedBox(
          width: 300,
          child: StyledRulerPicker(
            value: 60,
            onChanged: (_) {},
            min: min,
            step: step,
            max: 150,
            majorEvery: 5,
            indicatorStyle: const Style(color: markColor),
          ),
        ),
      );
      await tester.pumpWidget(at(min: 30));
      for (final (min, step) in [(0.0, 1.0), (40.0, 1.0), (0.0, 2.0)]) {
        await tester.pumpWidget(at(min: min, step: step));
        expect(wayTo(tester, '60'), closeTo(0, 1e-6));
        await tester.pump(frame);
        expect(wayTo(tester, '60'), closeTo(0, 1e-6));
      }
    });

    testWidgets('can change the scale below a finger', (tester) async {
      final log = <double>[];
      await tester.pumpWidget(
        app(
          Keeper(
            500.0,
            // This one never ends.
            builder: (value, onChanged) => StyledRulerPicker(
              value: value,
              min: (value / 10).floor() * 10 - 50,
              max: (value / 10).floor() * 10 + 50,
              onChanged: (value) {
                log.add(value);
                onChanged(value);
              },
            ),
          ),
        ),
      );
      await tester.flingFrom(
        tester.getCenter(ruler),
        const Offset(-60, 0),
        1500,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(log.length, greaterThan(20));
      expect(log.last, tester.kept<double>());
      expect(log, [...log]..sort());
      expect(tester.kept<double>(), greaterThan(550));
      final number = (tester.kept<double>() / 10).floor() * 10;
      expect(
        tester.getCenter(find.text('$number')).dx - tester.getCenter(ruler).dx,
        closeTo((number - tester.kept<double>()) * 10, 0.05),
      );
    });
  });

  group('A mouse wheel', () {
    Future<void> turn(WidgetTester tester, Offset way) async {
      final mouse = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(tester.getCenter(ruler));
      await tester.sendEventToBinding(mouse.scroll(way));
      await tester.pump();
    }

    testWidgets('moves it', (tester) async {
      final log = <(String, double)>[];
      await tester.pumpWidget(
        shown(
          onChangeStart: (value) => log.add(('start', value)),
          onChangeEnd: (value) => log.add(('end', value)),
        ),
      );
      await turn(tester, const Offset(0, 53));
      expect(wayTo(tester, '70 kg'), -53);
      expect(tester.kept<double>(), 75);
      await turn(tester, const Offset(0, 40));
      expect(wayTo(tester, '70 kg'), -93);
      expect(log, [('start', 70)]);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), 79);
      expect(wayTo(tester, '70 kg'), closeTo(-90, 0.05));
      expect(log, [('start', 70), ('end', 79)]);
      await turn(tester, const Offset(-30, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), 76);
    });

    testWidgets('moves it to larger numbers, also from right to left', (
      tester,
    ) async {
      await tester.pumpWidget(shown(direction: TextDirection.rtl));
      await turn(tester, const Offset(0, 40));
      expect(tester.kept<double>(), 74);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      // But here, the larger ones are at the left.
      await turn(tester, const Offset(-20, 0));
      expect(tester.kept<double>(), 76);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
    });

    testWidgets('scrolls a page instead, but not to the side', (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        app(
          isCentered: false,
          Keeper(
            50.0,
            builder: (value, onChanged) => ListView(
              controller: scroll,
              children: [
                StyledRulerPicker(value: value, onChanged: onChanged),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      await turn(tester, const Offset(0, 20));
      await tester.pumpAndSettle();
      expect(scroll.offset, 20);
      expect(tester.kept<double>(), 50);
      await turn(tester, const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(scroll.offset, 20);
      expect(tester.kept<double>(), 53);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await turn(tester, const Offset(0, 30));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(scroll.offset, 20);
      expect(tester.kept<double>(), 56);
    });
  });

  testWidgets('A list still scrolls below it', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      app(
        isCentered: false,
        Keeper(
          50.0,
          builder: (value, onChanged) => ListView(
            controller: scroll,
            children: [
              const SizedBox(height: 100),
              StyledRulerPicker(value: value, onChanged: onChanged),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    );
    await tester.drag(ruler, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(30));
    expect(tester.kept<double>(), 50);
    final offset = scroll.offset;
    await tester.drag(ruler, const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(scroll.offset, offset);
    expect(tester.kept<double>(), greaterThan(53));
  });

  testWidgets('A trackpad moves it to the side', (tester) async {
    await tester.pumpWidget(shown());
    final trackpad = await tester.createGesture(
      kind: PointerDeviceKind.trackpad,
    );
    final place = tester.getCenter(ruler);
    await trackpad.panZoomStart(place);
    for (var way = 0.0; way > -100; way -= 10) {
      await trackpad.panZoomUpdate(place, pan: Offset(way, 0));
      await tester.pump(frame);
    }
    await trackpad.panZoomEnd();
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), greaterThan(75));
  });

  testWidgets('A mouse can see that it can grab it', (tester) async {
    await tester.pumpWidget(shown());
    MouseCursor? cursor() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      pointer: 1,
    );
    await mouse.addPointer(location: tester.getCenter(ruler));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.grab);
    await mouse.down(tester.getCenter(ruler));
    await mouse.moveBy(const Offset(-10, 0));
    await tester.pump();
    await tester.pump();
    expect(cursor(), SystemMouseCursors.grabbing);
    await mouse.up();
    await tester.pumpAndSettle();
    expect(cursor(), SystemMouseCursors.grab);
    await tester.pumpWidget(
      app(const StyledRulerPicker(value: 3, onChanged: null)),
    );
    await tester.pump();
    expect(cursor(), SystemMouseCursors.basic);
  });

  testWidgets('A screen reader hears a slider, and nothing twice', (
    tester,
  ) async {
    await tester.pumpWidget(shown(first: 149));
    expect(
      tester.heard('Weight'),
      isSemantics(
        label: 'Weight',
        value: '149 kg',
        increasedValue: '150 kg',
        decreasedValue: '148 kg',
        isSlider: true,
        isFocusable: true,
        isEnabled: true,
        hasEnabledState: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    expect(find.semantics.byLabel('140 kg'), findsNothing);
    tester.semantics.increase(find.semantics.byLabel('Weight'));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 150);
    expect(
      tester.heard('Weight'),
      isSemantics(value: '150 kg', hasIncreaseAction: false),
    );
  });

  testWidgets('It is one stop for the keyboard, and shows it', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(shown(focusNode: focusNode, autofocus: true));
    await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(focusNode.hasFocus, isTrue);
    expect(tester.widget<Part>(mark).look.outline?.width, 2);
    focusNode.unfocus();
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(ruler));
    await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);
  });

  group('Without onChanged,', () {
    testWidgets('it is disabled', (tester) async {
      await tester.pumpWidget(
        app(
          const StyledRulerPicker(
            value: 70,
            onChanged: null,
            semanticLabel: 'Weight',
            indicatorStyle: Style(color: markColor),
          ),
        ),
      );
      await tester.drag(ruler, const Offset(-60, 0));
      await tester.tapAt(tester.getCenter(ruler) + const Offset(50, 0));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(wayTo(tester, '70'), 0);
      expect(tester.lookIn(ruler).opacity, 0.4);
      expect(
        tester.heard('Weight'),
        isSemantics(
          value: '70',
          isSlider: true,
          hasEnabledState: true,
          isEnabled: false,
          isFocusable: false,
          hasIncreaseAction: false,
        ),
      );
    });

    for (final isFlung in [false, true]) {
      testWidgets(
        'a ${isFlung ? 'fling' : 'drag'} ends, and it still works later',
        (tester) async {
          final log = <(String, double)>[];
          final isOn = ValueNotifier(true);
          addTearDown(isOn.dispose);
          await tester.pumpWidget(
            app(
              ValueListenableBuilder(
                valueListenable: isOn,
                builder: (context, isOn, _) => Keeper(
                  50.0,
                  builder: (value, onChanged) => StyledRulerPicker(
                    value: value,
                    onChanged: isOn ? onChanged : null,
                    onChangeStart: (value) => log.add(('start', value)),
                    onChangeEnd: (value) => log.add(('end', value)),
                    indicatorStyle: const Style(color: markColor),
                  ),
                ),
              ),
            ),
          );
          final finger = await tester.startGesture(tester.getCenter(ruler));
          for (var i = 0; i < 6; i++) {
            await finger.moveBy(
              const Offset(-10, 0),
              timeStamp: Duration(milliseconds: 10 * i),
            );
            await tester.pump(const Duration(milliseconds: 10));
          }
          if (isFlung) {
            await finger.up(timeStamp: const Duration(milliseconds: 60));
            await tester.pump(frame);
            await tester.pump(frame);
          }
          isOn.value = false;
          await tester.pump(frame);
          final value = tester.kept<double>();
          expect(value, greaterThan(52));
          await tester.pumpAndSettle();
          expect(tester.kept<double>(), value);
          expect(log, [('start', 50), ('end', value)]);
          expect(wayTo(tester, '50'), closeTo((50 - value) * 10, 0.05));
          if (!isFlung) {
            await finger.moveBy(const Offset(-50, 0));
            await finger.up();
            await tester.pumpAndSettle();
          }
          expect(tester.kept<double>(), value);
          isOn.value = true;
          await tester.pumpAndSettle();
          log.clear();
          await tester.tapAt(tester.getCenter(ruler) + const Offset(30, 0));
          await tester.pumpAndSettle();
          expect(log, [('start', value), ('end', value + 3)]);
        },
      );
    }
  });

  group('For somebody who wants less motion,', () {
    testWidgets('a new number is there at once', (tester) async {
      tester.wantLessMotion();
      await tester.pumpWidget(shown());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pump();
      expect(wayTo(tester, '80 kg'), 0);
    });

    testWidgets('a drag still works', (tester) async {
      tester.wantLessMotion();
      await tester.pumpWidget(shown());
      await tester.drag(ruler, const Offset(-76, 0));
      await tester.pumpAndSettle();
      final value = tester.kept<double>();
      expect(value, greaterThan(72));
      expect(wayTo(tester, '70 kg'), closeTo((70 - value) * 10, 0.01));
    });
  });

  group('A ruler with thousands of lines', () {
    testWidgets('only has a few boxes', (tester) async {
      await tester.pumpWidget(shown(first: 5000, min: 0, max: 100000));
      await tester.pump();
      expect(find.byType(StyledContainer).evaluate().length, lessThan(20));
      expect(find.text('4,990 kg'), findsOne);
      expect(find.text('5,000 kg'), findsOne);
      expect(find.text('5,010 kg'), findsOne);
      expect(find.text('5,100 kg'), findsNothing);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.end);
      expect(find.byType(StyledContainer).evaluate().length, lessThan(20));
      expect(wayTo(tester, '99,990 kg'), closeTo(-100, 0.05));
    });

    testWidgets('has all of its numbers from the start, on every page', (
      tester,
    ) async {
      tester.resize(const Size(400, 300));
      Widget wide(double width) => app(
        OverflowBox(
          maxWidth: 2000,
          child: SizedBox(
            width: width,
            child: StyledRulerPicker(value: 500, max: 1000, onChanged: (_) {}),
          ),
        ),
      );
      await tester.pumpWidget(wide(400));
      expect(find.text('480'), findsOne);
      expect(find.text('520'), findsOne);
      // This is much wider than the window, and nobody expects that.
      await tester.pumpWidget(wide(1600));
      await tester.pumpAndSettle();
      expect(find.text('430'), findsOne);
      expect(find.text('570'), findsOne);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  group('The lines', () {
    Widget colored(Color color, {double margin = 6, Style? more}) => filmed(
      shown(
        tickStyle: Style(
          color: color,
          width: 8,
          height: 12,
          margin: EdgeInsets.fromLTRB(margin, 10, margin, 4),
          shape: const RoundedRectangleBorder(),
          selected: Style(color: color, height: 12),
          motion: const StyleMotion.curve(
            Duration(milliseconds: 200),
            Curves.linear,
          ),
        ).merge(more),
      ),
    );

    /// The middle of a line that is this far to the right of the mark.
    Offset at(WidgetTester tester, double way) {
      final Offset(:dx, :dy) = tester.getCenter(mark);
      // The box of the mark is as high as the one of a line, and that is 3
      // pixels lower in it.
      return Offset(dx + way, dy + 3);
    }

    testWidgets('are as far apart as their margin says', (tester) async {
      await tester.pumpWidget(colored(red));
      for (final way in [20.0, 40.0, 60.0, -20.0, -100.0]) {
        expect(await colorAt(tester, at(tester, way)), red);
        expect(await colorAt(tester, at(tester, way + 3)), red);
        expect(await colorAt(tester, at(tester, way + 6)), paper);
        expect(await colorAt(tester, at(tester, way + 10)), paper);
      }
      expect(wayTo(tester, '80 kg'), closeTo(200, 1e-6));
    });

    testWidgets('look like all others on the way to another style', (
      tester,
    ) async {
      await tester.pumpWidget(colored(red));
      await tester.pumpWidget(colored(blue));
      await tester.pump(const Duration(milliseconds: 100));
      final now = await colorAt(tester, at(tester, 20));
      expect(now, isNot(anyOf(red, blue, paper)));
      // Now, other lines are there.
      final finger = await tester.startGesture(tester.getCenter(ruler));
      await finger.moveBy(const Offset(-20, 0));
      await finger.moveBy(const Offset(-20 * 30, 0));
      await tester.pump();
      expect(tester.kept<double>(), greaterThan(98));
      final start = wayTo(tester, '100 kg');
      for (final way in [-60.0, -40.0, 0.0, 20.0, 40.0, 60.0]) {
        expect(await colorAt(tester, at(tester, start + way + 2)), now);
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(await colorAt(tester, at(tester, 20)), blue);
    });

    testWidgets('and their numbers slide to another distance', (tester) async {
      await tester.pumpWidget(colored(red));
      await tester.pumpWidget(colored(red, margin: 1));
      var last = wayTo(tester, '80 kg');
      expect(last, 200);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        final now = wayTo(tester, '80 kg');
        expect(now, closeTo(last - 5, 0.1));
        // The lines go along with the numbers.
        expect(await colorAt(tester, at(tester, now / 10 * 3)), red);
        last = now;
      }
      expect(last, closeTo(100, 0.1));
      // There are more numbers now.
      await tester.pumpAndSettle();
      expect(find.text('60 kg'), findsOne);
      expect(find.text('90 kg'), findsOne);
    });

    testWidgets('can all be long', (tester) async {
      await tester.pumpWidget(
        shown(
          majorEvery: 1,
          tickStyle: const Style(
            selected: Style(margin: EdgeInsets.symmetric(horizontal: 29)),
          ),
        ),
      );
      expect(wayTo(tester, '69 kg'), -60);
      expect(wayTo(tester, '70 kg'), 0);
      expect(wayTo(tester, '71 kg'), 60);
    });
  });

  group('The numbers', () {
    List<String> painted(WidgetTester tester) => [
      for (final element in find.byType(RichText).evaluate())
        if (_isPainted(element))
          (element.widget as RichText).text.toPlainText(),
    ]..sort();

    testWidgets('are left out if there is not enough space', (tester) async {
      await tester.pumpWidget(shown());
      expect(painted(tester), ['60 kg', '70 kg', '80 kg']);
      await tester.pumpWidget(shown(majorEvery: 5));
      await tester.pumpAndSettle();
      // Each letter is 13 pixels wide, so they need 65 and more.
      expect(painted(tester), ['60 kg', '70 kg', '80 kg']);
      await tester.pumpWidget(
        shown(
          majorEvery: 5,
          labelStyle: const Style(textStyle: TextStyle(fontSize: 6)),
        ),
      );
      await tester.pumpAndSettle();
      expect(painted(tester), contains('75 kg'));
      await tester.pumpWidget(shown(textScale: 2));
      await tester.pumpAndSettle();
      expect(painted(tester), ['50 kg', '70 kg', '90 kg']);
      // The last one is behind the end, but its first letter isn't.
      await tester.pumpWidget(shown(majorEvery: 1));
      tester.state<KeeperState<double>>(find.byType(Keeper<double>)).set(77);
      await tester.pumpAndSettle();
      expect(painted(tester), ['62 kg', '78 kg', '94 kg']);
    });

    testWidgets('grow with the letters of the reader', (tester) async {
      await tester.pumpWidget(shown());
      final height = tester.getSize(ruler).height;
      await tester.pumpWidget(shown(textScale: 2));
      await tester.pumpAndSettle();
      expect(tester.getSize(ruler).height, height + 13);
    });
  });
}

/// Whether nothing around an element leaves it out.
bool _isPainted(Element element) {
  var child = element.renderObject!;
  for (var parent = child.parent; parent != null; parent = child.parent) {
    if (!parent.paintsChild(child)) return false;
    child = parent;
  }
  return true;
}
