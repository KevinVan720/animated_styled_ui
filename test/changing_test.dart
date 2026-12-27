import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

/// Something turns into something else.
void main() {
  const motion = StyleMotion.curve(Duration(milliseconds: 200));
  final place = find.byType(Changing);

  /// Something that is ten times as wide as its number, between two texts.
  Widget between(
    int number, {
    Object? value,
    bool hasOrder = false,
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    Color color = blue,
    ValueChanged<int>? onTap,
  }) => app(
    direction: direction,
    disableAnimations: disableAnimations,
    isCentered: false,
    Align(
      alignment: AlignmentDirectional.topStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 60, height: 40),
          Changing(
            value: value ?? number,
            order: hasOrder ? number : null,
            motion: motion,
            child: GestureDetector(
              onTap: () => onTap?.call(number),
              child: ColoredBox(
                color: color,
                child: SizedBox(
                  width: number * 10,
                  height: 20,
                  child: Text('$number', style: const TextStyle(fontSize: 10)),
                ),
              ),
            ),
          ),
          const SizedBox(key: ValueKey('after'), width: 60, height: 40),
        ],
      ),
    ),
  );

  /// How opaque this one is now.
  double opacityOf(WidgetTester tester, int number) {
    final box = find.ancestor(
      of: find.text('$number'),
      matching: find.byWidgetPredicate(
        (widget) => '${widget.runtimeType}' == '_StyledBox',
      ),
    );
    // As long as it has always been there, it needs no box.
    if (box.evaluate().isEmpty) return 1;
    final dynamic widget = tester.widget(box.first);
    // ignore: avoid_dynamic_calls
    return (widget.animation.now as Style).opacity ?? 1;
  }

  /// Something for each frame until everything is still.
  Future<List<T>> everyFrame<T>(WidgetTester tester, T Function() read) async {
    final all = [read()];
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 10));
      all.add(read());
    }
    return all;
  }

  /// Nothing jumps on this way.
  void expectNoJump(List<double> way) {
    for (var i = 1; i < way.length; i++) {
      expect((way[i] - way[i - 1]).abs(), lessThan(12), reason: '$way');
    }
  }

  testWidgets('At first, it is just there', (tester) async {
    await tester.pumpWidget(between(4));
    for (var frame = 0; frame < 5; frame++) {
      expect(tester.getSize(place), const Size(40, 20));
      expect(opacityOf(tester, 4), 1);
      await tester.pump(const Duration(milliseconds: 16));
    }
  });

  testWidgets('It grows and shrinks smoothly', (tester) async {
    double width() => tester.getSize(place).width;
    await tester.pumpWidget(between(4));
    for (final (from, to) in const [(4, 12), (12, 2)]) {
      await tester.pumpWidget(between(to));
      // Both are there in the meantime, each one with its own size.
      expect(width(), from * 10);
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getSize(find.byType(ColoredBox).at(1)).width, from * 10);
      expect(tester.getSize(find.byType(ColoredBox).at(2)).width, to * 10);
      expect(opacityOf(tester, from), inExclusiveRange(0, 1));
      expect(opacityOf(tester, to), inExclusiveRange(0, 1));

      final widths = await everyFrame(tester, width);
      expectNoJump(widths);
      expect(widths.last, to * 10);
      // It never turns around.
      final isGrowing = to > from;
      for (var i = 1; i < widths.length; i++) {
        final step = widths[i] - widths[i - 1];
        expect(isGrowing ? step : -step, greaterThanOrEqualTo(0));
      }
      expect(find.text('$from'), findsNothing);
      expect(opacityOf(tester, to), 1);
    }
  });

  testWidgets('What is beside it moves along', (tester) async {
    double left() => tester.getTopLeft(find.byKey(const ValueKey('after'))).dx;
    await tester.pumpWidget(between(4));
    await tester.pumpWidget(between(12));
    final lefts = await everyFrame(tester, left);
    expect(lefts.first, 100);
    expect(lefts.last, 180);
    expectNoJump(lefts);
  });

  testWidgets('Both are in the middle of each other', (tester) async {
    await tester.pumpWidget(between(4));
    await tester.pumpWidget(between(12));
    await everyFrame(tester, () {
      final middle = tester.getCenter(place);
      for (final box in find.byType(ColoredBox).evaluate().skip(1)) {
        final center = tester.getCenter(find.byWidget(box.widget));
        expect((center - middle).distance, lessThan(0.001));
      }
    });
  });

  testWidgets('A larger number comes from below, a smaller one from above', (
    tester,
  ) async {
    double top(int number) => tester.getTopLeft(find.text('$number')).dy;
    await tester.pumpWidget(between(4, hasOrder: true));
    final rest = top(4);
    for (final (from, to, side) in const [(4, 5, 1), (5, 3, -1)]) {
      await tester.pumpWidget(between(to, hasOrder: true));
      expect((top(to) - rest) * side, greaterThan(4));
      expect(top(from), rest);
      await tester.pump(const Duration(milliseconds: 100));
      expect((top(to) - rest) * side, inExclusiveRange(0, 8));
      expect((top(from) - rest) * side, inExclusiveRange(-8, 0));
      await tester.pumpAndSettle();
      expect(top(to), rest);
    }
    // Without an order, there is no up and down.
    await tester.pumpWidget(between(3));
    await tester.pumpWidget(between(6));
    await everyFrame(tester, () => expect(top(6), rest));
  });

  testWidgets('An old one that comes back turns around', (tester) async {
    double width() => tester.getSize(place).width;
    await tester.pumpWidget(between(4, hasOrder: true));
    await tester.pumpWidget(between(12, hasOrder: true));
    await tester.pump(const Duration(milliseconds: 80));
    final (wide, pale) = (width(), opacityOf(tester, 4));
    expect(pale, inExclusiveRange(0, 1));

    await tester.pumpWidget(between(4, hasOrder: true));
    expect(find.text('4'), findsOne);
    expect(width(), moreOrLessEquals(wide, epsilon: 0.01));
    final frames = await everyFrame(
      tester,
      () => (width(), opacityOf(tester, 4)),
    );
    expectNoJump([for (final (width, _) in frames) width]);
    expect(frames.first.$2, moreOrLessEquals(pale, epsilon: 0.05));
    expect(frames.last, (40, 1));
    expect(find.text('12'), findsNothing);
  });

  testWidgets('It can change again before it is there', (tester) async {
    double width() => tester.getSize(place).width;
    await tester.pumpWidget(between(4));
    final widths = <double>[width()];
    for (final number in [12, 6, 9]) {
      await tester.pumpWidget(between(number));
      widths.add(width());
      for (var frame = 0; frame < 5; frame++) {
        await tester.pump(const Duration(milliseconds: 10));
        widths.add(width());
      }
    }
    expect(find.byType(Text), findsAtLeast(3));
    widths.addAll(await everyFrame(tester, width));
    expectNoJump(widths);
    expect(widths.last, 90);
    expect(find.byType(Text), findsOne);
  });

  testWidgets('A number that changes in each frame can always be read', (
    tester,
  ) async {
    await tester.pumpWidget(between(4, hasOrder: true));
    // The first one fades in, and all others are in its place.
    for (var number = 5; number < 40; number++) {
      await tester.pumpWidget(between(number, hasOrder: true));
      expect(find.byType(Text).evaluate().length, lessThan(3));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(Text), findsOne);
    expect(opacityOf(tester, 39), 1);
    // Later, one can fade in again.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(between(3, hasOrder: true));
    expect(find.byType(Text), findsExactly(2));
    await tester.pumpAndSettle();
    expect(tester.getSize(place).width, 30);
  });
  testWidgets('It can change very often', (tester) async {
    await tester.pumpWidget(between(4));
    for (var number = 5; number < 30; number++) {
      await tester.pumpWidget(between(number));
      await tester.pump(const Duration(milliseconds: 5));
    }
    expect(tester.widgetList(find.byType(Text)).length, lessThan(6));
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsOne);
    expect(tester.getSize(place).width, 290);
  });

  testWidgets('From right to left, it is a mirror image', (tester) async {
    Future<List<List<double>>> film(TextDirection direction) async {
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(between(4, direction: direction));
      await tester.pumpWidget(between(12, direction: direction));
      return everyFrame(
        tester,
        () => [
          for (final rect in [
            tester.getRect(place),
            tester.getRect(find.byType(ColoredBox).last),
          ])
            direction == TextDirection.ltr ? rect.left : width - rect.right,
        ],
      );
    }

    final left = await film(TextDirection.ltr);
    final right = await film(TextDirection.rtl);
    expect(right.length, left.length);
    for (final (i, places) in left.indexed) {
      for (final (k, place) in places.indexed) {
        expect(right[i][k], moreOrLessEquals(place, epsilon: 0.001));
      }
    }
  });

  testWidgets('Whoever wants less motion only sees it fade', (tester) async {
    tester.wantLessMotion();
    await tester.pumpWidget(between(4, hasOrder: true));
    final top = tester.getTopLeft(find.text('4')).dy;
    await tester.pumpWidget(between(12, hasOrder: true));
    final opacities = await everyFrame(tester, () {
      expect(tester.getSize(place), const Size(120, 20));
      expect(tester.getTopLeft(find.text('12')).dy, top);
      if (tester.any(find.text('4'))) {
        expect(tester.getTopLeft(find.text('4')).dy, top);
      }
      return opacityOf(tester, 12);
    });
    expect(opacities.first, lessThan(0.1));
    expect(opacities.where((o) => o > 0.2 && o < 0.8), isNotEmpty);
    expect(opacities.last, 1);
    expect(find.text('4'), findsNothing);
  });

  testWidgets('Without animations, the new one is there at once', (
    tester,
  ) async {
    await tester.pumpWidget(between(4, disableAnimations: true));
    await tester.pumpWidget(between(12, disableAnimations: true));
    expect(tester.getSize(place), const Size(120, 20));
    await tester.pump();
    expect(opacityOf(tester, 12), 1);
    await tester.pumpAndSettle();
    expect(find.text('4'), findsNothing);
  });

  testWidgets('As long as the value is the same, it does not change', (
    tester,
  ) async {
    await tester.pumpWidget(between(4, value: 'same'));
    await tester.pumpWidget(between(12, value: 'same'));
    expect(find.text('4'), findsNothing);
    expect(tester.getSize(place), const Size(120, 20));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Only the new one can be heard and tapped', (tester) async {
    final semantics = tester.ensureSemantics();
    final taps = <int>[];
    await tester.pumpWidget(between(4, onTap: taps.add));
    await tester.pumpWidget(between(12, onTap: taps.add));
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.semantics.byLabel('4'), findsNothing);
    expect(find.semantics.byLabel('12'), findsOne);
    await tester.tapAt(tester.getCenter(place));
    expect(taps, [12]);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('It never covers what is beside it', (tester) async {
    tester.resize(const Size(300, 60));
    await tester.pumpWidget(filmed(between(2, color: paper)));
    await tester.pumpWidget(filmed(between(16, color: red)));
    for (var frame = 0; frame < 12; frame++) {
      final Rect(:left, :right, :center) = tester.getRect(place);
      expect(await colorAt(tester, Offset(left - 4, center.dy)), paper);
      expect(await colorAt(tester, Offset(right + 4, center.dy)), paper);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(
      await colorAt(
        tester,
        tester.getRect(place).bottomRight.translate(-2, -2),
      ),
      red,
    );
  });

  testWidgets('An old one keeps its form when there is less space', (
    tester,
  ) async {
    Widget inside(double width, String text) => app(
      SizedBox(
        width: width,
        child: Changing(value: text, motion: motion, child: Text(text)),
      ),
    );
    await tester.pumpWidget(inside(100, 'some words'));
    final before = tester.getSize(find.text('some words'));
    await tester.pumpWidget(inside(30, 'a'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getSize(find.text('some words')), before);
    await tester.pumpAndSettle();
  });

  testWidgets('The line of a text stays where it is', (tester) async {
    Widget line(String text, double size) => app(
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          const Text('Before', style: TextStyle(fontSize: 30)),
          Changing(
            value: text,
            motion: motion,
            child: Text(text, style: TextStyle(fontSize: size)),
          ),
        ],
      ),
    );
    // In a test, each letter is a box that has a quarter of itself below the
    // line.
    double lineOf(String text, double size) =>
        tester.getRect(find.text(text)).bottom - size / 4;

    await tester.pumpWidget(line('one', 10));
    expect(lineOf('one', 10), moreOrLessEquals(lineOf('Before', 30)));
    await tester.pumpWidget(line('two', 20));
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(lineOf('two', 20), moreOrLessEquals(lineOf('Before', 30)));
    }
  });

  for (final (name, around) in <(String, Widget Function(Widget))>[
    ('as wide as it is', (child) => IntrinsicWidth(child: child)),
    (
      'as wide as whole pixels',
      (child) => IntrinsicWidth(stepWidth: 1, child: child),
    ),
    (
      'as high as an endless row',
      (child) => UnconstrainedBox(
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Flexible(child: child)],
          ),
        ),
      ),
    ),
  ]) {
    testWidgets('A longer text has no more lines on the way in a box $name', (
      tester,
    ) async {
      Widget text(String text) =>
          app(around(Changing(value: text, motion: motion, child: Text(text))));
      await tester.pumpWidget(text('One'));
      final height = tester.getSize(place).height;
      var width = tester.getSize(place).width;
      final start = width;
      await tester.pumpWidget(text('One and some more words'));
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        final size = tester.getSize(place);
        expect(size.height, height);
        expect(size.width - width, inInclusiveRange(0, 80));
        width = size.width;
      }
      expect(width, greaterThan(start + 100));
    });
  }

  testWidgets('It can tell how large it would be in another space', (
    tester,
  ) async {
    Widget build(String text) => app(
      Center(
        child: SizedBox(
          width: 200,
          child: Changing(value: text, motion: motion, child: Text(text)),
        ),
      ),
    );
    double heightIn(double width) =>
        tester.renderObject<RenderBox>(place).getMaxIntrinsicHeight(width);
    const long = 'The server can not be reached at the moment. ';
    final line = await tester
        .pumpWidget(build('Wait'))
        .then((_) => heightIn(200));
    await tester.pumpWidget(build(long));
    for (final height in await everyFrame(
      tester,
      () => heightIn(double.infinity),
    )) {
      // It would be one line all the time.
      expect(height, moreOrLessEquals(line));
    }
    expect(heightIn(200), greaterThan(2 * line));
    await tester.pumpWidget(build('Wait'));
    final heights = await everyFrame(tester, () => heightIn(double.infinity));
    expect(heights.last, line);
    expect(heights.every((height) => height >= line), isTrue);
  });

  testWidgets('A text has the lines that it needs in a little space', (
    tester,
  ) async {
    Widget text(String text) => app(
      SizedBox(
        width: 100,
        child: Changing(value: text, motion: motion, child: Text(text)),
      ),
    );
    await tester.pumpWidget(text('One'));
    final height = tester.getSize(place).height;
    await tester.pumpWidget(text('One and some more words'));
    await tester.pump();
    final lines = tester.getSize(find.text('One and some more words')).height;
    expect(lines, greaterThan(height));
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.getSize(find.text('One and some more words')).height,
        lines,
      );
    }
    expect(tester.getSize(place).height, lines);
  });
}
