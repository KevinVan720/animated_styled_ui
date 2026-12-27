import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

/// A border with gaps.
void main() {
  Future<Pixels> show(WidgetTester tester, Style style) async {
    tester.resize(const Size(110, 110));
    await tester.pumpWidget(
      pictured(
        app(
          StyledContainer(
            style: const Style(
              width: 90,
              height: 90,
              color: yellow,
              side: BorderSide(color: red, width: 4),
              painter: DashedBorder(dash: 6, gap: 4),
            ).merge(style),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return picture(tester);
  }

  testWidgets('There are dashes along all sides', (tester) async {
    final pixels = await show(tester, const Style());
    for (var i = 0; i < 9; i++) {
      final dash = 10.0 * i, gap = 10.0 * i + 5;
      for (final depth in [0.0, 3.0]) {
        // Clockwise from the top left corner.
        for (final (name, Offset Function(double) at) in [
          ('top', (way) => Offset(10 + way, 10 + depth)),
          ('right', (way) => Offset(99 - depth, 10 + way)),
          ('bottom', (way) => Offset(99 - way, 99 - depth)),
          ('left', (way) => Offset(10 + depth, 99 - way)),
        ]) {
          expect(pixels.at(at(gap)), yellow, reason: '$name, $i, $depth');
          // The first one is around a corner.
          if (i == 0 && depth > 0) continue;
          expect(pixels.at(at(dash)), red, reason: '$name, $i, $depth');
        }
      }
    }
  });

  testWidgets('All dashes fit around the box', (tester) async {
    // There is space for 36 and a half of them.
    final pixels = await show(
      tester,
      const Style(painter: DashedBorder(dash: 6, gap: 3.86)),
    );
    final isDash = [
      for (final place in [
        for (var way = 0.0; way < 89; way++) Offset(10 + way, 10),
        for (var way = 0.0; way < 89; way++) Offset(99, 10 + way),
        for (var way = 0.0; way < 89; way++) Offset(99 - way, 99),
        for (var way = 0.0; way < 89; way++) Offset(10, 99 - way),
      ])
        pixels.at(place).g < (red.g + yellow.g) / 2,
    ];
    final starts = [
      for (var i = 0; i < isDash.length; i++)
        if (isDash[i] && !isDash[i - 1 < 0 ? isDash.length - 1 : i - 1]) i,
    ];
    // So all of them are a little shorter, and there is no piece of one. A gap
    // beside a corner is a little larger.
    expect(starts, hasLength(37));
    for (var i = 1; i < starts.length; i++) {
      expect(starts[i] - starts[i - 1], closeTo(360 / 37, 3));
    }
  });

  testWidgets('What is around the box has no gaps', (tester) async {
    final pixels = await show(
      tester,
      const Style(outline: BorderSide(color: blue, width: 3)),
    );
    // The outline begins 2 pixels away.
    for (var way = 10.0; way < 100; way++) {
      for (final distance in [3.0, 4.0]) {
        expect(pixels.at(Offset(way, 9 - distance)), blue);
        expect(pixels.at(Offset(100 + distance, way)), blue);
      }
    }
  });

  testWidgets('Without a border, there is nothing to cut', (tester) async {
    for (final style in const [
      Style(side: BorderSide.none),
      Style(painter: DashedBorder(gap: 0)),
      Style(painter: StylePainter()),
    ]) {
      final pixels = await show(tester, style);
      final color = style.side == null ? red : yellow;
      for (var way = 10.0; way < 100; way++) {
        expect(pixels.at(Offset(way, 11)), color);
      }
    }
  });

  testWidgets('The shape can have the border, too', (tester) async {
    await tester.pumpWidget(
      pictured(
        app(
          const StyledContainer(
            style: Style(
              width: 90,
              height: 90,
              color: yellow,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: red, width: 4),
              ),
              painter: DashedBorder(dash: 6, gap: 4),
            ),
          ),
        ),
      ),
    );
    final pixels = await picture(tester);
    final corner = tester.getTopLeft(find.byType(StyledContainer));
    expect(pixels.at(corner + const Offset(10, 2)), red);
    expect(pixels.at(corner + const Offset(15, 2)), yellow);
  });

  test('It can turn into other dashes, and fades into a line', () {
    const short = DashedBorder(dash: 4, gap: 2);
    const long = DashedBorder(dash: 8, gap: 6);
    expect(short.lerpTo(long, 0.5), const DashedBorder(dash: 6));
    expect(short.lerpTo(const StylePainter(), 0.5), isNull);
    expect(short, isNot(long));
    expect(short.hashCode, const DashedBorder(dash: 4, gap: 2).hashCode);
  });
}
