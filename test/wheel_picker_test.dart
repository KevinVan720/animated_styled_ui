import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/wheels.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawPickerColumn;

import 'support/app.dart';
import 'support/film.dart';

void main() {
  const frame = Duration(milliseconds: 16);
  const markColor = Color(0xFF112233);
  const days = {
    1: 'Mon',
    2: 'Tue',
    3: 'Wed',
    4: 'Thu',
    5: 'Fri',
    6: 'Sat',
    7: 'Sun',
  };
  final wheel = find.byType(StyledWheelPicker<int>);
  final mark = find.byWidgetPredicate(
    (widget) => widget is Part && widget.look.color == markColor,
  );

  double heightOfRow(WidgetTester tester) => tester.getSize(mark).height;

  /// Everything that the app was told.
  final told = <int>[];
  setUp(told.clear);

  /// A wheel whose rows are 36 pixels high.
  Widget shown({
    int first = 4,
    Map<int, String> options = days,
    bool Function(int option)? isOptionEnabled,
    bool isLooping = false,
    int visibleCount = 5,
    bool isEnabled = true,
    bool Function(int value)? accepts,
    FocusNode? focusNode,
    bool autofocus = false,
    Style? style,
    Style? itemStyle,
    Style indicatorStyle = const Style(color: markColor),
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
  }) => app(
    textScale: textScale,
    direction: direction,
    Keeper(
      first,
      builder: (value, onChanged) => SizedBox(
        width: 300,
        child: StyledWheelPicker<int>(
          options: options,
          value: value,
          onChanged: !isEnabled
              ? null
              : (value) {
                  told.add(value);
                  if (accepts?.call(value) ?? true) onChanged(value);
                },
          isOptionEnabled: isOptionEnabled,
          isLooping: isLooping,
          visibleCount: visibleCount,
          semanticLabel: 'Day',
          focusNode: focusNode,
          autofocus: autofocus,
          style: style,
          itemStyle: itemStyle,
          indicatorStyle: indicatorStyle,
        ),
      ),
    ),
  );

  /// How far this option is below the middle.
  double placeOf(WidgetTester tester, String text) =>
      tester.getCenter(find.text(text)).dy - tester.getCenter(wheel).dy;

  Matcher isInTheMiddle() => closeTo(0, 0.1);

  Future<void> turnMouseWheel(WidgetTester tester, double by) async {
    final mouse = TestPointer(9, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(tester.getCenter(wheel)));
    await tester.sendEventToBinding(mouse.scroll(Offset(0, by)));
  }

  testWidgets('It shows the options around the chosen one', (tester) async {
    await tester.pumpWidget(shown());
    expect(tester.getSize(wheel), const Size(300, 5 * 36 + 8));
    expect(placeOf(tester, 'Thu'), isInTheMiddle());
    expect(placeOf(tester, 'Wed'), closeTo(-36, 1));
    expect(placeOf(tester, 'Fri'), closeTo(36, 1));
    expect(placeOf(tester, 'Tue'), closeTo(-72, 3));
    expect(placeOf(tester, 'Sat'), closeTo(72, 3));
    expect(tester.getCenter(mark), tester.getCenter(wheel));
    expect(tester.getSize(mark), const Size(292, 36));
  });

  group('A finger', () {
    testWidgets('turns it, and the app knows what is in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(shown());
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -20));
      await tester.pumpAndSettle();
      final start = placeOf(tester, 'Thu');
      for (var way = 0.0; way > -100; way -= 5) {
        final row = 4 + ((-start - way) / 36).round();
        expect(placeOf(tester, days[row]!).abs(), lessThan(19));
        expect(tester.kept<int>(), row);
        if (way > -60) {
          expect(placeOf(tester, 'Thu') - start, closeTo(way, 1.5));
        }
        await finger.moveBy(const Offset(0, -5));
        await tester.pump(frame);
      }
      final last = tester.kept<int>();
      expect(last, greaterThan(6));
      expect(told, [for (var day = 5; day <= last; day++) day]);
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), last);
      expect(placeOf(tester, days[last]!), isInTheMiddle());
      expect(told, [for (var day = 5; day <= last; day++) day]);
    });

    testWidgets('can go back to where it was', (tester) async {
      await tester.pumpWidget(shown());
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(frame);
      await finger.moveBy(const Offset(0, -30));
      await tester.pump(frame);
      expect(tester.kept<int>(), 5);
      await finger.moveBy(const Offset(0, 30));
      await tester.pump(frame);
      expect(tester.kept<int>(), 4);
      expect(told, [5, 4]);
      await finger.up();
      await tester.pumpAndSettle();
      expect(told, [5, 4]);
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
    });

    testWidgets('can throw it, and it stops at an option', (tester) async {
      await tester.pumpWidget(
        shown(
          first: 10,
          options: {
            for (var number = 0; number < 200; number++) number: '$number',
          },
        ),
      );
      await tester.flingFrom(
        tester.getCenter(wheel),
        const Offset(0, -60),
        900,
      );
      await tester.pumpAndSettle(frame);
      final last = tester.kept<int>();
      expect(last, greaterThan(15));
      expect(placeOf(tester, '$last'), isInTheMiddle());
      expect(told, [for (var number = 11; number <= last; number++) number]);
    });

    testWidgets('can turn it the shorter way beyond the last option', (
      tester,
    ) async {
      await tester.pumpWidget(shown(first: 7, isLooping: true));
      expect(placeOf(tester, 'Mon'), closeTo(36, 1));
      await tester.tap(find.text('Mon'));
      await tester.pump();
      expect(tester.kept<int>(), 1);
      for (var i = 0; i < 6; i++) {
        await tester.pump(frame);
        expect(placeOf(tester, 'Mon'), inInclusiveRange(-0.1, 36));
      }
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Mon'), isInTheMiddle());
      expect(placeOf(tester, 'Sun'), closeTo(-36, 1));
      expect(told, [1]);
    });

    testWidgets('can tap on an option, also beside its text', (tester) async {
      await tester.pumpWidget(shown());
      await tester.tap(find.text('Fri'));
      await tester.pump();
      expect(tester.kept<int>(), 5);
      await tester.pump(frame);
      await tester.pump(frame);
      expect(placeOf(tester, 'Fri'), inExclusiveRange(1, 35));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
      final middle = tester.getCenter(wheel);
      await tester.tapAt(middle + const Offset(130, 36));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 6);
      await tester.tapAt(middle + const Offset(-130, -72));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 4);
      expect(told, [5, 6, 4]);
    });

    testWidgets('in a list turns it, and the list stays', (tester) async {
      await tester.pumpWidget(
        app(
          ListView(
            children: [
              const SizedBox(height: 200),
              Keeper(
                4,
                builder: (value, onChanged) => StyledWheelPicker(
                  options: days,
                  value: value,
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(height: 900),
            ],
          ),
        ),
      );
      final place = tester.getCenter(wheel);
      await tester.drag(wheel, const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), isNot(4));
      expect(tester.getCenter(wheel), place);
    });
  });

  group('A mouse', () {
    testWidgets('turns it with its wheel', (tester) async {
      await tester.pumpWidget(shown());
      await turnMouseWheel(tester, 40);
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 5);
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
      expect(told, [5]);
    });

    testWidgets('never leaves it between two options', (tester) async {
      await tester.pumpWidget(shown());
      await turnMouseWheel(tester, 12);
      await tester.pump();
      expect(placeOf(tester, 'Thu'), lessThan(-5));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
      expect(told, isEmpty);
    });

    testWidgets('sees that it can grab it', (tester) async {
      await tester.pumpWidget(shown());
      final mouse = await tester.hover(wheel);
      MouseCursor? cursor() =>
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
      expect(cursor(), SystemMouseCursors.grab);
      await mouse.down(tester.getCenter(wheel));
      await mouse.moveBy(const Offset(0, -30));
      await tester.pump();
      expect(cursor(), SystemMouseCursors.grabbing);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(cursor(), SystemMouseCursors.grab);
    });
  });

  group('A key', () {
    testWidgets('turns it', (tester) async {
      await tester.pumpWidget(shown());
      await tester.pressKey(LogicalKeyboardKey.tab);
      for (final (key, value) in [
        (LogicalKeyboardKey.arrowDown, 5),
        (LogicalKeyboardKey.arrowDown, 6),
        (LogicalKeyboardKey.arrowUp, 5),
        (LogicalKeyboardKey.home, 1),
        (LogicalKeyboardKey.arrowUp, 1),
        (LogicalKeyboardKey.end, 7),
        (LogicalKeyboardKey.arrowDown, 7),
      ]) {
        await tester.pressKey(key);
        expect(tester.kept<int>(), value, reason: key.keyLabel);
        expect(placeOf(tester, days[value]!), isInTheMiddle());
      }
    });

    testWidgets('finds an option by its letters', (tester) async {
      await tester.pumpWidget(shown(first: 1, autofocus: true));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT, character: 't');
      await tester.pump();
      expect(tester.kept<int>(), 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH, character: 'h');
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 4);
      // Then somebody can start with another word.
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('shows where the focus is', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(shown(focusNode: node));
      BorderSide? ring() => tester.widget<Part>(mark).look.outline;
      expect(ring(), null);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(node.hasFocus, true);
      expect(ring()?.color, ink);
      node.unfocus();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(node.hasFocus, false);
      expect(ring(), null);
    });
  });

  testWidgets('An app can give it the focus', (tester) async {
    final nodes = [FocusNode(), FocusNode()];
    for (final node in nodes) {
      addTearDown(node.dispose);
    }
    await tester.pumpWidget(shown(focusNode: nodes[0]));
    nodes[0].requestFocus();
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.kept<int>(), 5);
    nodes[0].unfocus();
    await tester.pumpAndSettle();
    await tester.pumpWidget(shown(focusNode: nodes[1]));
    nodes[0].requestFocus();
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.kept<int>(), 5);
    nodes[1].requestFocus();
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.kept<int>(), 6);
  });

  group('An option that nobody can choose', () {
    testWidgets('is left out by a finger', (tester) async {
      await tester.pumpWidget(shown(isOptionEnabled: (day) => day != 5));
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(frame);
      await finger.moveBy(const Offset(0, -30));
      await tester.pump(frame);
      expect(placeOf(tester, 'Fri').abs(), lessThan(18));
      expect(tester.kept<int>(), 4);
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 6);
      expect(placeOf(tester, 'Sat'), isInTheMiddle());
      expect(told, [6]);
    });

    testWidgets('is left out by a tap and by a key', (tester) async {
      await tester.pumpWidget(shown(isOptionEnabled: (day) => day != 5));
      await tester.tap(find.text('Fri'));
      await tester.pumpAndSettle();
      expect(told, isEmpty);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(told, [6]);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(told, [6, 4]);
    });

    testWidgets('looks like that', (tester) async {
      await tester.pumpWidget(shown(isOptionEnabled: (day) => day != 5));
      double? opacityOf(String text) => tester
          .widget<Part>(
            find
                .ancestor(of: find.text(text), matching: find.byType(Part))
                .first,
          )
          .look
          .opacity;
      expect(opacityOf('Fri'), 0.4);
      expect(opacityOf('Wed'), null);
    });
  });

  group('An app', () {
    testWidgets('can turn it to another option', (tester) async {
      await tester.pumpWidget(shown());
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(6);
      await tester.pump();
      var last = placeOf(tester, 'Sat');
      expect(last, closeTo(72, 3));
      for (var i = 0; i < 8; i++) {
        await tester.pump(frame);
        final now = placeOf(tester, 'Sat');
        expect(last - now, inInclusiveRange(0, 20));
        last = now;
      }
      expect(last, lessThan(40));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Sat'), isInTheMiddle());
      expect(told, isEmpty);
    });

    testWidgets('can refuse an option', (tester) async {
      await tester.pumpWidget(shown(accepts: (day) => day < 5));
      for (var times = 1; times <= 2; times++) {
        await tester.tap(find.text('Fri'));
        await tester.pumpAndSettle();
        expect(placeOf(tester, 'Thu'), isInTheMiddle());
        expect(told, List.filled(times, 5));
      }
      await tester.drag(wheel, const Offset(0, -56));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 4);
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
      expect(told, [5, 5, 5]);
    });

    testWidgets('is only told once about each option', (tester) async {
      await tester.pumpWidget(shown(accepts: (day) => false));
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(frame);
      for (var i = 0; i < 15; i++) {
        await finger.moveBy(const Offset(0, -3));
        await tester.pump(frame);
      }
      expect(told, [5]);
      await finger.up();
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
    });

    testWidgets('can disable it, also below a finger', (tester) async {
      await tester.pumpWidget(shown());
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(frame);
      await finger.moveBy(const Offset(0, -26));
      await tester.pump(frame);
      expect(told, [5]);
      await tester.pumpWidget(shown(isEnabled: false));
      await finger.moveBy(const Offset(0, -40));
      await tester.pumpAndSettle();
      await finger.up();
      await tester.pumpAndSettle();
      expect(told, [5]);
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
      expect(tester.lookIn(wheel).opacity, 0.4);
      await tester.drag(wheel, const Offset(0, -60));
      await turnMouseWheel(tester, 40);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sat'));
      await tester.pumpAndSettle();
      expect(told, [5]);
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
    });

    testWidgets('can take it away while a finger turns it', (tester) async {
      await tester.pumpWidget(shown());
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -60));
      await tester.pump(frame);
      await tester.pumpWidget(app(const SizedBox()));
      await finger.moveBy(const Offset(0, -60));
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('can have other options, and the chosen one stays', (
      tester,
    ) async {
      await tester.pumpWidget(shown());
      for (final options in [
        {for (final day in days.keys) day: 'Day $day'},
        {4: 'Thu', 5: 'Fri'},
        {0: 'Nothing', ...days},
        {1: 'Mon', 4: 'Thu'},
      ]) {
        await tester.pumpWidget(shown(options: options));
        await tester.pumpAndSettle();
        expect(placeOf(tester, options[4]!), isInTheMiddle());
        expect(
          tester.textStyleOf(options[4]!).fontWeight,
          FontWeight.w600,
          reason: '$options',
        );
      }
      expect(told, isEmpty);
    });

    testWidgets('can add options in front of the chosen one', (tester) async {
      await tester.pumpWidget(shown());
      for (final options in [
        {-1: 'Last year', 0: 'Last week', ...days},
        {3: 'Wed', 4: 'Thu', 5: 'Fri'},
      ]) {
        await tester.pumpWidget(shown(options: options));
        for (var i = 0; i < 20; i++) {
          // It doesn't turn, because the same option is in the middle.
          expect(placeOf(tester, 'Thu'), isInTheMiddle());
          expect(placeOf(tester, 'Wed'), closeTo(-36, 1));
          expect(tester.textStyleOf('Wed').fontWeight, null);
          await tester.pump(frame);
        }
        expect(tester.textStyleOf('Thu').fontWeight, FontWeight.w600);
      }
      expect(told, isEmpty);
      await tester.tap(find.text('Fri'));
      await tester.pumpAndSettle();
      expect(told, [5]);
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
    });

    testWidgets('can add options while a finger turns it', (tester) async {
      await tester.pumpWidget(shown());
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(frame);
      await finger.moveBy(const Offset(0, -10));
      await tester.pump(frame);
      final place = placeOf(tester, 'Thu');
      expect(place, lessThan(-5));
      await tester.pumpWidget(shown(options: {0: 'Nothing', ...days}));
      expect(placeOf(tester, 'Thu'), closeTo(place, 0.1));
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(frame);
      expect(placeOf(tester, 'Thu'), closeTo(place - 20, 1));
      expect(told, [5]);
      await finger.up();
      await tester.pumpAndSettle();
      expect(told, [5]);
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
    });

    for (final isThrown in [false, true]) {
      testWidgets('can leave only one option while it turns, '
          '${isThrown ? 'after' : 'below'} a finger', (tester) async {
        await tester.pumpWidget(shown());
        final finger = await tester.startGesture(tester.getCenter(wheel));
        for (final by in [-20.0, -4.0, -4.0, -4.0]) {
          await finger.moveBy(Offset(0, by));
          await tester.pump(frame);
        }
        if (isThrown) await finger.up();
        var last = placeOf(tester, 'Thu');
        expect(last, lessThan(-5));
        await tester.pumpWidget(shown(options: {4: 'Thu'}));
        expect(placeOf(tester, 'Thu'), closeTo(last, 0.1));
        if (!isThrown) {
          await finger.moveBy(const Offset(0, -10));
          await tester.pump(frame);
          expect(placeOf(tester, 'Thu'), closeTo(last - 10, 1));
          await finger.up();
          last = placeOf(tester, 'Thu');
        }
        for (var i = 0; i < 90; i++) {
          await tester.pump(frame);
          final now = placeOf(tester, 'Thu');
          expect(now, closeTo(last, 6));
          last = now;
        }
        expect(last, isInTheMiddle());
        expect(told, isEmpty);
        expect(tester.binding.hasScheduledFrame, isFalse);
        // And then it is a wheel with one row, which nobody can turn.
        final rows = tester.widget<ListWheelScrollView>(
          find.byType(ListWheelScrollView),
        );
        expect(rows.childDelegate.estimatedChildCount, 1);
      });
    }
  });

  group('Its rows', () {
    testWidgets('grow with the letters of the reader', (tester) async {
      await tester.pumpWidget(shown());
      expect(heightOfRow(tester), 36);
      await tester.pumpWidget(shown(textScale: 2));
      var last = 36.0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(frame);
        final now = heightOfRow(tester);
        expect(now - last, inInclusiveRange(-1e-6, 5));
        // The wheel never loses its place.
        expect(placeOf(tester, 'Thu'), isInTheMiddle());
        expect(placeOf(tester, 'Fri'), closeTo(now, now / 20));
        last = now;
      }
      expect(last, closeTo(51.2, 0.01));
      expect(tester.getSize(wheel).height, closeTo(5 * 51.2 + 8, 0.1));
      expect(told, isEmpty);
      // The letters really are twice as large.
      final text = tester.getRect(find.text('Thu'));
      expect(text.height, closeTo(32, 1));
    });

    testWidgets('are as high as their style says', (tester) async {
      await tester.pumpWidget(shown(itemStyle: const Style(height: 50)));
      expect(heightOfRow(tester), 50);
      await tester.pumpWidget(shown(itemStyle: const Style(minHeight: 44)));
      await tester.pumpAndSettle();
      expect(heightOfRow(tester), 44);
      await tester.pumpWidget(
        shown(
          itemStyle: const Style(
            padding: EdgeInsets.symmetric(vertical: 8),
            textStyle: TextStyle(fontSize: 20),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(heightOfRow(tester), 48);
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
    });

    testWidgets('stay with a finger if they are higher', (tester) async {
      await tester.pumpWidget(shown(itemStyle: const Style(height: 80)));
      final finger = await tester.startGesture(tester.getCenter(wheel));
      await finger.moveBy(const Offset(0, -20));
      await tester.pumpAndSettle();
      final start = placeOf(tester, 'Thu');
      await finger.moveBy(const Offset(0, -50));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Thu') - start, closeTo(-50, 2));
      expect(tester.kept<int>(), 5);
      await finger.up();
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
    });

    testWidgets('have smaller letters if a text is too long', (tester) async {
      const text = 'A day that has a name with many, many letters';
      await tester.pumpWidget(shown(options: {...days, 4: text}));
      final place = tester.getRect(find.text(text));
      expect(place.width, closeTo(292 - 24, 1));
      expect(place.height, lessThan(10));
    });

    testWidgets('can be more or fewer', (tester) async {
      await tester.pumpWidget(shown());
      await tester.pumpWidget(shown(visibleCount: 3));
      var last = 188.0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(frame);
        final now = tester.getSize(wheel).height;
        expect(last - now, inInclusiveRange(-1e-6, 16));
        expect(placeOf(tester, 'Thu'), isInTheMiddle());
        last = now;
      }
      expect(last, closeTo(3 * 36 + 8, 0.1));
      await tester.pumpWidget(shown(visibleCount: 1));
      await tester.pumpAndSettle();
      expect(tester.getSize(wheel).height, closeTo(36 + 8, 0.1));
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
    });
  });

  group('With less motion', () {
    testWidgets('it is at another option at once', (tester) async {
      tester.wantLessMotion();
      await tester.pumpWidget(shown());
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(6);
      await tester.pump();
      await tester.pump(frame);
      await tester.pump(frame);
      expect(placeOf(tester, 'Sat'), isInTheMiddle());
    });

    testWidgets('its rows are higher at once', (tester) async {
      tester.wantLessMotion();
      await tester.pumpWidget(shown());
      await tester.pumpWidget(shown(itemStyle: const Style(height: 50)));
      expect(heightOfRow(tester), 50);
      expect(tester.getSize(wheel).height, closeTo(5 * 50 + 8, 0.1));
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
    });

    testWidgets('a finger still turns it', (tester) async {
      tester.wantLessMotion();
      await tester.pumpWidget(shown());
      await tester.drag(wheel, const Offset(0, -56));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 5);
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
    });
  });

  for (final direction in TextDirection.values) {
    testWidgets('A screen reader hears one thing, ${direction.name}', (
      tester,
    ) async {
      await tester.pumpWidget(
        shown(direction: direction, isOptionEnabled: (day) => day != 5),
      );
      expect(
        tester.heard('Day'),
        isSemantics(
          label: 'Day',
          value: 'Thu',
          increasedValue: 'Sat',
          decreasedValue: 'Wed',
          isFocusable: true,
          hasEnabledState: true,
          isEnabled: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      expect(find.semantics.byLabel('Thu'), findsNothing);
      expect(find.semantics.byLabel('Wed'), findsNothing);
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          type: SemanticsAction.increase,
          viewId: tester.view.viewId,
          nodeId: tester.heard('Day').id,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 6);
      expect(tester.heard('Day').value, 'Sat');
      await tester.pumpWidget(shown(direction: direction, isEnabled: false));
      await tester.pumpAndSettle();
      expect(
        tester.heard('Day'),
        isSemantics(value: 'Sat', hasEnabledState: true, isEnabled: false),
      );
    });
  }

  group('A style', () {
    testWidgets('is there for each part', (tester) async {
      await tester.pumpWidget(
        shown(
          style: const Style(color: blue),
          itemStyle: const Style(
            textStyle: TextStyle(color: yellow),
            selected: Style(textStyle: TextStyle(color: red, fontSize: 20)),
          ),
          indicatorStyle: const Style(color: paper),
        ),
      );
      final looks = tester.looksIn(wheel);
      expect(looks.map((look) => look.color), containsAll([blue, paper]));
      expect(tester.textStyleOf('Wed').color, yellow);
      expect(tester.textStyleOf('Thu').color, red);
      expect(tester.textStyleOf('Thu').fontSize, 20);
    });

    testWidgets('with one color is enough', (tester) async {
      for (final color in [blue, yellow, green, ink, paper]) {
        await tester.pumpWidget(shown(indicatorStyle: Style(color: color)));
        await tester.pumpAndSettle();
        expect(isReadable(tester.textStyleOf('Thu').color!, color), isTrue);
        await tester.pumpWidget(
          shown(
            style: Style(color: color),
            indicatorStyle: const Style(),
          ),
        );
        await tester.pumpAndSettle();
        for (final (day, color) in [
          ('Wed', color),
          ('Thu', Color.alphaBlend(tester.lookIn(wheel, 1).color!, color)),
          ('Fri', color),
        ]) {
          expect(
            isReadable(tester.textStyleOf(day).color!, color),
            isTrue,
            reason: '$day on $color',
          );
        }
      }
    });

    testWidgets('says how it turns', (tester) async {
      await tester.pumpWidget(
        shown(
          style: const Style(
            motion: StyleMotion.spring(duration: Duration(seconds: 2)),
          ),
        ),
      );
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(5);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(placeOf(tester, 'Fri'), greaterThan(8));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Fri'), isInTheMiddle());
    });

    testWidgets('changes smoothly', (tester) async {
      Widget styled({required bool isOther}) => filmed(
        shown(
          style: Style(color: isOther ? blue : paper),
          itemStyle: Style(height: isOther ? 48 : 36),
          indicatorStyle: Style(color: isOther ? yellow : ink),
        ),
      );
      tester.resize(const Size.square(420));
      await tester.pumpWidget(styled(isOther: false));
      expectSmooth(
        await film(tester, () => tester.pumpWidget(styled(isOther: true))),
        'another style',
      );
      expect(placeOf(tester, 'Thu'), isInTheMiddle());
    });
  });

  group('Several wheels', () {
    final wheels = find.byType(Wheels);
    const ring = Color(0xFF445566);

    Widget several({
      ValueChanged<List<int>>? onTold,
      TextDirection direction = TextDirection.ltr,
      Widget Function(BuildContext context, List<Widget> wheels)? arrange,
    }) => app(
      direction: direction,
      Keeper(
        const [1, 5],
        builder: (rows, onChanged) => SizedBox(
          width: 300,
          child: Wheels(
            wheels: [
              RawPickerColumn(
                itemCount: 24,
                itemLabel: (hour) => '$hour h',
                semanticLabel: 'Hour',
                looping: true,
              ),
              RawPickerColumn(
                itemCount: 60,
                itemLabel: (minute) => '$minute min',
                semanticLabel: 'Minute',
              ),
            ],
            rows: rows,
            arrange: arrange,
            onChanged: (rows) {
              onTold?.call(rows);
              onChanged(rows);
            },
            indicatorStyle: const Style(
              color: markColor,
              focused: Style(side: BorderSide(color: ring, width: 3)),
            ),
          ),
        ),
      ),
    );

    testWidgets('share an indicator', (tester) async {
      await tester.pumpWidget(several());
      expect(mark, findsOne);
      expect(tester.getCenter(mark), tester.getCenter(wheels));
      expect(tester.getSize(mark), const Size(292, 36));
      expect(
        tester.getCenter(find.text('5 min')).dx,
        greaterThan(tester.getCenter(find.text('1 h')).dx + 100),
      );
    });

    testWidgets('can be as wide as somebody wants', (tester) async {
      await tester.pumpWidget(
        several(
          arrange: (context, wheels) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 60, child: wheels[0]),
              SizedBox(width: 100, child: wheels[1]),
            ],
          ),
        ),
      );
      final middle = tester.getCenter(wheels).dx;
      expect(tester.getCenter(find.text('1 h')).dx, middle - 50);
      expect(tester.getCenter(find.text('5 min')).dx, middle + 30);
      expect(tester.getSize(mark).width, 292);
    });

    testWidgets('turn one at a time', (tester) async {
      final told = <List<int>>[];
      await tester.pumpWidget(several(onTold: told.add));
      await tester.tap(find.text('6 min'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('1 h'), const Offset(0, 20 + 36 * 2));
      await tester.pumpAndSettle();
      expect(told.first, [1, 6]);
      expect(told.last, [23, 6]);
      expect(tester.kept<List<int>>(), [23, 6]);
      expect(find.text('23 h'), findsOne);
    });

    for (final direction in TextDirection.values) {
      testWidgets('show which one has the focus, ${direction.name}', (
        tester,
      ) async {
        await tester.pumpWidget(several(direction: direction));
        final focused = find.byWidgetPredicate(
          (widget) => widget is Part && widget.look.side?.color == ring,
        );
        expect(focused, findsNothing);
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.getSize(focused), const Size(146, 36));
        final sign = direction == TextDirection.ltr ? 1 : -1;
        final middle = tester.getCenter(wheels).dx;
        expect(tester.getCenter(focused).dx, middle - 73 * sign);
        await tester.pressKey(
          direction == TextDirection.ltr
              ? LogicalKeyboardKey.arrowRight
              : LogicalKeyboardKey.arrowLeft,
        );
        expect(tester.getCenter(focused).dx, middle + 73 * sign);
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        expect(tester.kept<List<int>>(), [1, 6]);
        expect(tester.heard('Hour').value, '1 h');
        expect(tester.heard('Minute').value, '6 min');
      });
    }
  });
}
