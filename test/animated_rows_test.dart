@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

/// Rows that come, go and move over.
void main() {
  /// How often each row has been built.
  final built = <String, int>{};
  setUp(built.clear);

  /// Rows in the upper left corner of a window with 400 by 600 pixels. Each of
  /// them is a black box that is 40 high.
  Future<void> show(
    WidgetTester tester,
    List<String> items, {
    double spacing = 0,
    Style? style,
    StyledThemeData? theme,
    bool disableAnimations = false,
    TextDirection direction = TextDirection.ltr,
    Widget Function(BuildContext context, String item)? itemBuilder,
  }) {
    tester.resize(const Size(400, 600));
    return tester.pumpWidget(
      filmed(
        app(
          isCentered: false,
          theme: theme,
          disableAnimations: disableAnimations,
          direction: direction,
          Align(
            alignment: Alignment.topLeft,
            child: StyledAnimatedRows<String>(
              items: items,
              spacing: spacing,
              style: style,
              itemBuilder: (context, item) {
                built[item] = (built[item] ?? 0) + 1;
                if (itemBuilder != null) return itemBuilder(context, item);
                return SizedBox(
                  key: ValueKey(item),
                  height: 40,
                  child: const ColoredBox(color: BaseLook.black),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  double topOf(WidgetTester tester, String item) =>
      tester.getTopLeft(find.byKey(ValueKey(item))).dy;

  double heightOfAll(WidgetTester tester) =>
      tester.getSize(find.byType(StyledAnimatedRows<String>)).height;

  /// How visible a black row is that has its middle [y] pixels below the top.
  Future<double> shareAt(WidgetTester tester, double y) async =>
      1 - (await colorAt(tester, Offset(200, y))).r;

  const frame = Duration(milliseconds: 16);

  testWidgets('A new row first gets its place, and then it appears', (
    tester,
  ) async {
    await show(tester, ['a', 'c']);
    // The first ones are just there.
    expect(await shareAt(tester, 60), 1);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(tester, ['a', 'b', 'c']);
    expect(topOf(tester, 'c'), 40);
    var place = 0.0, share = 0.0, biggest = 0.0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(frame);
      final now = topOf(tester, 'c') - 40;
      expect(now, greaterThanOrEqualTo(place));
      biggest = now - place > biggest ? now - place : biggest;
      place = now;
      // Nothing is ever in front of the row below it.
      if (place < 40) continue;
      final seen = await shareAt(tester, 60);
      expect(seen, greaterThanOrEqualTo(share - 0.01));
      share = seen;
    }
    expect(place, 40);
    expect(share, 1);
    expect(biggest, lessThan(10));
    expect(heightOfAll(tester), 120);
  });

  testWidgets('While its place opens, nobody sees it', (tester) async {
    await show(tester, ['a', 'c']);
    await show(
      tester,
      ['a', 'b', 'c'],
      itemBuilder: (context, item) {
        return SizedBox(
          key: ValueKey(item),
          height: 40,
          child: ColoredBox(color: item == 'b' ? red : BaseLook.white),
        );
      },
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(frame);
      expect(topOf(tester, 'c'), inExclusiveRange(39, 80));
      expect(await colorAt(tester, const Offset(200, 45)), BaseLook.white);
    }
    await tester.pumpAndSettle();
    expect(await colorAt(tester, const Offset(200, 45)), red);
  });

  testWidgets('A row that is gone fades out, and then its place closes', (
    tester,
  ) async {
    await show(tester, ['a', 'b', 'c'], spacing: 10);
    await show(tester, ['a', 'c'], spacing: 10);
    var share = 1.0, top = 100.0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(frame);
      final now = topOf(tester, 'c');
      expect(now, inInclusiveRange(50, top));
      top = now;
      if (now < 100) continue;
      final seen = await shareAt(tester, 70);
      expect(seen, lessThanOrEqualTo(share + 0.01));
      share = seen;
    }
    expect(share, lessThan(0.3));
    expect(top, 50);
    expect(find.byKey(const ValueKey('b')), findsNothing);
    expect(heightOfAll(tester), 90);
  });

  testWidgets('A row that comes back turns around, and keeps its state', (
    tester,
  ) async {
    Widget count(BuildContext context, String item) => SizedBox(
      key: ValueKey(item),
      height: 40,
      child: Keeper(0, builder: (value, onChanged) => Text('$item $value')),
    );
    await show(tester, ['a', 'b', 'c'], itemBuilder: count);
    tester
        .stateList<KeeperState<int>>(find.byType(Keeper<int>))
        .elementAt(1)
        .set(7);
    await tester.pump();
    await show(tester, ['a', 'c'], itemBuilder: count);
    await tester.pump(frame);
    await tester.pump(const Duration(milliseconds: 150));
    final top = topOf(tester, 'c');
    expect(top, inExclusiveRange(40, 80));
    await show(tester, ['a', 'b', 'c'], itemBuilder: count);
    expect(topOf(tester, 'c'), top);
    var before = top;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(frame);
      expect((topOf(tester, 'c') - before).abs(), lessThan(10));
      before = topOf(tester, 'c');
    }
    expect(before, 80);
    expect(find.text('b 7'), findsOne);
  });

  testWidgets('Rows in another order glide to their places', (tester) async {
    await show(tester, ['a', 'b', 'c']);
    await show(tester, ['c', 'a', 'b']);
    expect(
      [for (final row in 'abc'.split('')) topOf(tester, row)],
      [0, 40, 80],
    );
    var before = 80.0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(frame);
      expect(topOf(tester, 'c'), inInclusiveRange(before - 16, before));
      before = topOf(tester, 'c');
      expect(heightOfAll(tester), 120);
    }
    expect(
      [for (final row in 'abc'.split('')) topOf(tester, row)],
      [40, 80, 0],
    );
  });

  testWidgets('A field keeps its focus and its text wherever it goes', (
    tester,
  ) async {
    Widget field(BuildContext context, String item) =>
        StyledTextField(key: ValueKey(item), labelText: item);
    final input = find.descendant(
      of: find.byKey(const ValueKey('b')),
      matching: find.byType(EditableText),
    );
    await show(tester, ['a', 'b'], itemBuilder: field);
    await tester.tap(input);
    await tester.enterText(input, 'Hello');
    final state = tester.state<EditableTextState>(input);
    for (final items in [
      ['x', 'a', 'b'],
      ['b', 'x', 'a'],
      ['b'],
    ]) {
      await show(tester, items, itemBuilder: field);
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.state<EditableTextState>(input), same(state));
        expect(state.widget.focusNode.hasPrimaryFocus, isTrue);
        // The cursor blinks for as long as the field has the focus.
        if (!tester.hasRunningAnimations) break;
      }
      expect(state.textEditingValue.text, 'Hello');
    }
  });

  testWidgets('The next row gets the focus from one that goes', (tester) async {
    Widget button(BuildContext context, String item) =>
        StyledButton(onPressed: () {}, child: Text(item));
    Matcher hasFocus(bool hasFocus) => isSemantics(isFocused: hasFocus);
    await show(tester, ['a', 'b', 'c'], itemBuilder: button);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.heard('b'), hasFocus(true));
    await show(tester, ['a', 'c'], itemBuilder: button);
    await tester.pumpAndSettle();
    expect(tester.heard('c'), hasFocus(true));
    await show(tester, ['a'], itemBuilder: button);
    await tester.pumpAndSettle();
    expect(tester.heard('a'), hasFocus(true));
  });

  testWidgets('Nobody can tap or hear a row on its way out', (tester) async {
    final taps = <String>[];
    Widget button(BuildContext context, String item) => SizedBox(
      height: 40,
      child: StyledButton(onPressed: () => taps.add(item), child: Text(item)),
    );
    await show(tester, ['Oats', 'Milk'], itemBuilder: button);
    final place = tester.getCenter(find.text('Oats'));
    await show(tester, ['Milk'], itemBuilder: button);
    await tester.pump(frame);
    await tester.pump(frame);
    expect(find.text('Oats'), findsOne);
    expect(find.semantics.byLabel('Oats'), findsNothing);
    expect(find.semantics.byLabel('Milk'), findsOne);
    await tester.tapAt(place);
    expect(taps, isEmpty);
    await tester.pumpAndSettle();
    await tester.tapAt(place);
    expect(taps, ['Milk']);
  });

  testWidgets('A new row can be used before it is there', (tester) async {
    final taps = <String>[];
    Widget button(BuildContext context, String item) => SizedBox(
      height: 40,
      child: StyledButton(onPressed: () => taps.add(item), child: Text(item)),
    );
    await show(tester, ['Oats'], itemBuilder: button);
    await show(tester, ['Oats', 'Milk'], itemBuilder: button);
    await tester.pump(frame);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.semantics.byLabel('Milk'), findsOne);
    await tester.tap(find.text('Milk'));
    expect(taps, ['Milk']);
    await tester.pumpAndSettle();
  });

  testWidgets('An item can be another object than before', (tester) async {
    Future<void> show(List<(int, String)> items) => tester.pumpWidget(
      app(
        StyledAnimatedRows<(int, String)>(
          items: items,
          keyOf: (item) => item.$1,
          itemBuilder: (context, item) => Text(item.$2),
        ),
      ),
    );
    await show([(1, 'Draft'), (2, 'Sent')]);
    final element = tester.element(find.text('Draft'));
    await show([(1, 'Draft 2'), (2, 'Sent')]);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.element(find.text('Draft 2')), same(element));
    // One that is gone still says what it said last.
    await show([(2, 'Sent')]);
    await tester.pump(frame);
    expect(find.text('Draft 2'), findsOne);
    await tester.pumpAndSettle();
    expect(find.text('Draft 2'), findsNothing);
  });

  testWidgets('More space between the rows comes smoothly', (tester) async {
    await show(tester, ['a', 'b', 'c']);
    await show(tester, ['a', 'b', 'c'], spacing: 20);
    expect(topOf(tester, 'c'), 80);
    built.clear();
    var before = 80.0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(frame);
      expect(topOf(tester, 'c'), inInclusiveRange(before, before + 8));
      before = topOf(tester, 'c');
    }
    expect(before, 120);
    expect(built, isEmpty, reason: 'Only their places have changed.');
  });

  testWidgets('Rows that stand still cost nothing', (tester) async {
    List<String> names(int count) => [for (var i = 0; i < count; i++) 'row $i'];
    await show(tester, names(100));
    expect(find.byType(StyledContainer), findsNothing);
    built.clear();
    await show(tester, [...names(100), 'new']);
    expect(built.values, everyElement(1));
    expect(built, hasLength(101));
    built.clear();
    await tester.pumpAndSettle();
    expect(built.keys, everyElement('new'));
    expect(find.byType(StyledContainer), findsOne);
  });

  testWidgets('Each row has the look of the style', (tester) async {
    await show(
      tester,
      ['Oats', 'Milk'],
      theme: const StyledThemeData(
        animatedRow: Style(color: blue, padding: EdgeInsets.all(12)),
      ),
      style: const Style(
        color: green,
        margin: EdgeInsets.symmetric(horizontal: 8),
      ),
      itemBuilder: (context, item) => Row(
        children: [
          Expanded(child: Text(item)),
          // What is in the row fits its color.
          Text('${BaseLook.of(context).isDark}'),
        ],
      ),
    );
    expect(await colorAt(tester, const Offset(10, 2)), green);
    expect(await colorAt(tester, const Offset(2, 2)), BaseLook.white);
    expect(tester.getTopLeft(find.text('Oats')), const Offset(20, 12));
    expect(tester.textStyleOf('Oats').color, BaseLook.white);
    expect(find.text('true'), findsNWidgets(2));

    // Another one comes smoothly.
    await show(tester, ['Oats', 'Milk'], style: const Style(color: red));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final between = await colorAt(tester, const Offset(10, 42));
    expect(between, isNot(anyOf(green, red)));
    await tester.pumpAndSettle();
  });

  group('With a style of its own,', () {
    testWidgets('a row comes from there, and goes back', (tester) async {
      const style = Style(hidden: Style(offset: Offset(-200, 0), opacity: 1));
      double left() => tester.getTopLeft(find.byKey(const ValueKey('b'))).dx;
      await show(tester, ['a'], style: style);
      await show(tester, ['a', 'b'], style: style);
      expect(left(), -200);
      while (tester.binding.hasScheduledFrame) {
        final before = left();
        await tester.pump(frame);
        expect(left(), inInclusiveRange(before, 0));
        if (heightOfAll(tester) < 80) expect(left(), -200);
      }
      expect(left(), 0);
      await show(tester, ['a'], style: style);
      var last = 0.0;
      while (tester.binding.hasScheduledFrame) {
        if (tester.any(find.byKey(const ValueKey('b')))) last = left();
        await tester.pump(frame);
      }
      expect(last, -200);
      expect(find.byKey(const ValueKey('b')), findsNothing);
    });

    testWidgets('it can also open its place itself', (tester) async {
      const style = Style(hidden: Style(height: 0, opacity: 0));
      await show(tester, ['a', 'c'], style: style);
      await show(tester, ['a', 'b', 'c'], style: style);
      var before = 40.0;
      expect(topOf(tester, 'c'), before);
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(frame);
        expect(topOf(tester, 'c'), inInclusiveRange(before, before + 12));
        before = topOf(tester, 'c');
      }
      expect(before, 80);
    });

    testWidgets('it can turn into another shape', (tester) async {
      const style = Style(
        color: red,
        shape: RoundedRectangleBorder(),
        motion: StyleMotion.curve(Duration(milliseconds: 1000)),
        hidden: Style(opacity: 1, shape: StadiumBorder()),
      );
      Widget space(BuildContext context, String item) =>
          SizedBox(key: ValueKey(item), height: 40, width: 400);
      const corner = Offset(1.5, 1.5);
      await show(tester, [], style: style, itemBuilder: space);
      await show(tester, ['a'], style: style, itemBuilder: space);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(heightOfAll(tester), closeTo(40, 0.1));
      expect(await colorAt(tester, const Offset(200, 20)), red);
      expect(await colorAt(tester, corner), isNot(red));
      await tester.pumpAndSettle();
      expect(await colorAt(tester, corner), red);
    });

    testWidgets('it can bounce', (tester) async {
      const style = Style(
        motion: StyleMotion.spring(bounce: 0.5),
        hidden: Style(opacity: 1, scale: 0.5),
      );
      await show(tester, ['a'], style: style);
      await show(tester, ['a', 'b'], style: style);
      var widest = 0.0;
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(frame);
        final width = tester.getRect(find.byKey(const ValueKey('b'))).width;
        if (width > widest) widest = width;
        expect(heightOfAll(tester), lessThanOrEqualTo(80));
      }
      expect(widest, greaterThan(405));
      expect(tester.getRect(find.byKey(const ValueKey('b'))).width, 400);
    });

    testWidgets('it can be there at once', (tester) async {
      const style = Style(motion: StyleMotion.none);
      await show(tester, ['a', 'b'], style: style);
      await show(tester, ['c', 'a'], style: style);
      await tester.pump();
      expect(topOf(tester, 'c'), 0);
      expect(topOf(tester, 'a'), 40);
      expect(find.byKey(const ValueKey('b')), findsNothing);
      expect(await shareAt(tester, 20), 1);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('it can change while a row is on its way', (tester) async {
      Style style(Color color) => Style(
        color: color,
        hidden: const Style(offset: Offset(-100, 0)),
      );
      Widget space(BuildContext context, String item) =>
          SizedBox(key: ValueKey(item), height: 40, width: 400);
      await show(tester, ['a'], style: style(red), itemBuilder: space);
      await show(tester, ['a', 'b'], style: style(red), itemBuilder: space);
      await tester.pump(frame);
      await tester.pump(const Duration(milliseconds: 160));
      final before = tester.getTopLeft(find.byKey(const ValueKey('b'))).dx;
      expect(before, inExclusiveRange(-100, 0));
      await show(tester, ['a', 'b'], style: style(blue), itemBuilder: space);
      final after = tester.getTopLeft(find.byKey(const ValueKey('b'))).dx;
      expect(after, closeTo(before, 0.01));
      await tester.pumpAndSettle();
      expect(await colorAt(tester, const Offset(200, 60)), blue);
      expect(tester.getTopLeft(find.byKey(const ValueKey('b'))).dx, 0);
    });
  });

  group('For somebody who wants less motion,', () {
    const style = Style(hidden: Style(offset: Offset(-100, 0), scale: 0.5));

    for (final (name, disableAnimations) in const [
      ('all rows are in their places at once', true),
      ('it is the same on an iPhone', false),
    ]) {
      testWidgets(name, (tester) async {
        if (!disableAnimations) tester.wantLessMotion();
        Future<void> set(List<String> items) => show(
          tester,
          items,
          style: style,
          spacing: items.length.toDouble(),
          disableAnimations: disableAnimations,
        );
        await set(['a', 'b', 'c']);
        await set(['x', 'c', 'a']);
        await tester.pump();
        expect(
          [for (final row in 'xca'.split('')) topOf(tester, row)],
          [0, 43, 86],
        );
        expect(find.byKey(const ValueKey('b')), findsNothing);
        final x = find.byKey(const ValueKey('x'));
        expect(tester.getSize(x).width, 400);
        expect(tester.getTopLeft(x), Offset.zero);
        await tester.pump(const Duration(milliseconds: 160));
        await tester.pump();
        expect(tester.hasRunningAnimations, isFalse);
        expect(await shareAt(tester, 20), 1);
      });
    }

    testWidgets('it can also begin while a row is on its way', (tester) async {
      await show(tester, ['a', 'b'], style: style);
      await show(tester, ['b', 'c'], style: style);
      await tester.pump(frame);
      await tester.pump(const Duration(milliseconds: 160));
      await show(tester, ['b', 'c'], style: style, disableAnimations: true);
      await tester.pumpAndSettle();
      expect(topOf(tester, 'b'), 0);
      expect(topOf(tester, 'c'), 40);
      expect(await shareAt(tester, 60), 1);
    });
  });

  testWidgets('A screen reader gets the rows in their new order at once', (
    tester,
  ) async {
    Widget text(BuildContext context, String item) =>
        SizedBox(height: 40, child: Text(item));
    await show(tester, ['one', 'two', 'three'], itemBuilder: text);
    await show(tester, ['three', 'new', 'one'], itemBuilder: text);
    await tester.pump(frame);
    await tester.pumpAndSettle();
    expect(
      [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label,
      ],
      ['three', 'new', 'one'],
    );
  });

  testWidgets('A margin is at the other side from right to left', (
    tester,
  ) async {
    await show(
      tester,
      ['a'],
      direction: TextDirection.rtl,
      style: const Style(margin: EdgeInsetsDirectional.only(start: 30)),
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('a'))),
      const Rect.fromLTWH(0, 0, 370, 40),
    );
  });

  testWidgets('All of it can be gone while its rows move', (tester) async {
    await show(tester, ['a', 'b', 'c']);
    await show(tester, ['c', 'x', 'b']);
    await tester.pump(frame);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('The rest of the page comes along', (tester) async {
    Future<void> show(List<String> items) => tester.pumpWidget(
      app(
        ListView(
          children: [
            StyledAnimatedRows<String>(
              items: items,
              itemBuilder: (context, item) =>
                  SizedBox(height: 40, child: Text(item)),
            ),
            const Text('below'),
          ],
        ),
      ),
    );
    double below() => tester.getTopLeft(find.text('below')).dy;
    await show(['a', 'b']);
    expect(below(), 80);
    await show(['b']);
    while (tester.binding.hasScheduledFrame) {
      final before = below();
      await tester.pump(frame);
      expect(before - below(), inInclusiveRange(0, 10));
    }
    expect(below(), 40);
    // There can also be none at all.
    await show([]);
    await tester.pumpAndSettle();
    expect(below(), 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  });
}
