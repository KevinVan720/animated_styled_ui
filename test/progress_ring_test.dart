import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

void main() {
  group('StyledProgressRing', () {
    /// The colors in the middle of the line on the right, on the left, and 10
    /// pixels further inside on the right.
    Future<(Color, Color, Color)> colors(
      WidgetTester tester,
      Style style,
    ) async {
      tester.resize(const Size.square(100));
      await tester.pumpWidget(
        pictured(
          app(
            StyledProgressRing(
              value: 0.5,
              style: const Style(width: 80, height: 80).merge(style),
              fillStyle: const Style(color: blue, side: BorderSide(width: 6)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pixels = await picture(tester);
      return (
        pixels.at(const Offset(87, 50)),
        pixels.at(const Offset(13, 50)),
        pixels.at(const Offset(77, 50)),
      );
    }

    testWidgets('has its filled part in front of any color', (tester) async {
      const line = BorderSide(width: 6);
      expect(await colors(tester, const Style(color: red, side: line)), (
        blue,
        red,
        paper,
      ));
      expect(
        await colors(
          tester,
          const Style(side: BorderSide(color: red, width: 6)),
        ),
        (blue, red, paper),
      );
    });

    testWidgets('can be thicker without another color', (tester) async {
      Future<List<BorderSide>> sides(Style? style) async {
        await tester.pumpWidget(
          app(StyledProgressRing(value: 0.5, style: style, fillStyle: style)),
        );
        await tester.pumpAndSettle();
        return [
          for (final box in tester.widgetList<StyledContainer>(
            find.descendant(
              of: find.byType(StyledProgressRing),
              matching: find.byType(StyledContainer),
            ),
          ))
            ?box.style.side,
        ];
      }

      final usual = await sides(null);
      final thick = await sides(const Style(side: BorderSide(width: 9)));
      expect(usual, hasLength(2));
      expect([for (final side in thick) side.width], [9, 9]);
      for (final (index, side) in thick.indexed) {
        expect(side.color, usual[index].color);
        expect(
          (side as DynamicBorderSide).strokeCap,
          (usual[index] as DynamicBorderSide).strokeCap,
        );
      }
      final black = await sides(
        const Style(color: Color(0xFF000000), side: BorderSide(width: 9)),
      );
      expect(black.first.color, const Color(0xFF000000));
    });

    testWidgets('has its padding only around what is in it', (tester) async {
      expect(
        await colors(
          tester,
          const Style(
            color: red,
            side: BorderSide(width: 6),
            padding: EdgeInsets.all(8),
          ),
        ),
        (blue, red, paper),
      );
    });
  });
}
