import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

/// Some stars, or other marks.
void main() {
  final rating = find.byType(StyledRating);

  /// Circles instead of stars, so that it is easy to find a pixel in them. They
  /// are red, and green if they are filled.
  const circles = Style(
    shape: CircleBorder(),
    color: red,
    side: BorderSide.none,
    selected: Style(color: green, side: BorderSide.none),
  );

  Widget stars({
    double first = 3,
    bool allowHalf = false,
    int max = 5,
    FocusNode? focusNode,
    ValueChanged<double>? onChanged,
  }) => Keeper(
    first,
    builder: (value, set) => StyledRating(
      value: value,
      onChanged: (value) {
        set(value);
        onChanged?.call(value);
      },
      allowHalf: allowHalf,
      max: max,
      focusNode: focusNode,
      markStyle: circles,
    ),
  );

  /// The middle of a mark. They are 24 wide, with 4 in between.
  Offset mark(WidgetTester tester, int index, {bool isRtl = false}) {
    final all = tester.getRect(rating);
    final start = index * 28 + 12.0;
    return Offset(isRtl ? all.right - start : all.left + start, all.center.dy);
  }

  testWidgets('A tap on a mark fills all marks up to it', (tester) async {
    await tester.pumpWidget(filmed(app(stars())));
    // All of them, and what is around them for a finger.
    expect(tester.getSize(rating), const Size(5 * 24 + 4 * 4, 40));
    expect(await colorAt(tester, mark(tester, 2)), green);
    expect(await colorAt(tester, mark(tester, 3)), red);
    await tester.tapAt(mark(tester, 3));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 4);
    expect(await colorAt(tester, mark(tester, 3)), green);
    // Also above and below the mark.
    await tester.tapAt(mark(tester, 1) + const Offset(0, 17));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 2);
    expect(await colorAt(tester, mark(tester, 3)), red);
    // And between two of them.
    await tester.tapAt(mark(tester, 3) + const Offset(13, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 4);
  });

  for (final direction in TextDirection.values) {
    final isRtl = direction == TextDirection.rtl;
    testWidgets('It can have halves (${direction.name})', (tester) async {
      await tester.pumpWidget(
        filmed(app(direction: direction, stars(first: 1, allowHalf: true))),
      );
      final toStart = Offset(isRtl ? 6 : -6, 0);
      final third = mark(tester, 2, isRtl: isRtl);
      await tester.tapAt(third + toStart);
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), 2.5);
      expect(await colorAt(tester, third + toStart), green);
      expect(await colorAt(tester, third - toStart), red);
      await tester.tapAt(third - toStart);
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), 3);
      expect(await colorAt(tester, third - toStart), green);
    });
  }

  testWidgets('A finger can move over it', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(app(stars(first: 0, onChanged: values.add)));
    final finger = await tester.startGesture(mark(tester, 0));
    for (var x = 0; x < 28 * 4 + 30; x += 6) {
      await finger.moveBy(const Offset(6, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(values.first, lessThan(3));
    expect(values.last, 5);
    expect(values, [...values]..sort());
    await finger.moveTo(mark(tester, 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 2);
  });

  testWidgets('Without motion, it shows a new number of marks at once', (
    tester,
  ) async {
    await tester.pumpWidget(filmed(app(disableAnimations: true, stars())));
    await tester.tapAt(mark(tester, 3));
    await tester.pump();
    expect(tester.kept<double>(), 4);
    expect(await colorAt(tester, mark(tester, 3)), green);
    await tester.tapAt(mark(tester, 1));
    await tester.pump();
    expect(await colorAt(tester, mark(tester, 1)), green);
    expect(await colorAt(tester, mark(tester, 2)), red);
  });

  testWidgets('A mouse shows what it would choose', (tester) async {
    await tester.pumpWidget(filmed(app(stars(first: 1))));
    final mouse = await tester.hover(rating);
    await mouse.moveTo(mark(tester, 3));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 1);
    final shown = await colorAt(tester, mark(tester, 3));
    // It is darker than usual, because the mouse is there.
    expect(shown.g, greaterThan(shown.r));
    expect(shown, isNot(green));
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(await colorAt(tester, mark(tester, 3)), red);
    expect(await colorAt(tester, mark(tester, 0)), green);
  });

  testWidgets('Its marks are filled one after the other', (tester) async {
    await tester.pumpWidget(filmed(app(stars(first: 1))));
    await tester.tapAt(mark(tester, 4));
    await tester.pump();
    var isBetween = false;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      final second = await colorAt(tester, mark(tester, 1));
      final last = await colorAt(tester, mark(tester, 4));
      isBetween |= second.g > second.r && last.r > last.g;
    }
    expect(isBetween, isTrue);
    expect(await colorAt(tester, mark(tester, 4)), green);
  });

  for (final direction in TextDirection.values) {
    testWidgets('The keyboard can change it (${direction.name})', (
      tester,
    ) async {
      final isRtl = direction == TextDirection.rtl;
      await tester.pumpWidget(
        app(direction: direction, stars(allowHalf: true)),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(rating).outline?.color, ink);
      for (final (key, value) in [
        (LogicalKeyboardKey.arrowUp, 3.5),
        (LogicalKeyboardKey.arrowDown, 3.0),
        (LogicalKeyboardKey.arrowRight, isRtl ? 2.5 : 3.5),
        (LogicalKeyboardKey.arrowLeft, 3.0),
        (LogicalKeyboardKey.end, 5.0),
        (LogicalKeyboardKey.arrowUp, 5.0),
        (LogicalKeyboardKey.home, 0.0),
      ]) {
        await tester.pressKey(key);
        expect(tester.kept<double>(), value, reason: '$key');
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4, character: '4');
      expect(tester.kept<double>(), 4);
    });
  }

  testWidgets('A screen reader hears the score', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(stars()));
    expect(
      tester.heard('Rating'),
      isSemantics(
        label: 'Rating',
        value: '3 of 5',
        increasedValue: '4 of 5',
        decreasedValue: '2 of 5',
        isSlider: true,
        isEnabled: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    await tester.pumpWidget(
      app(
        const StyledRating(value: 4.5, readOnly: true, semanticLabel: 'Score'),
      ),
    );
    expect(
      tester.heard('Score'),
      isSemantics(
        label: 'Score',
        value: '4.5 of 5',
        isSlider: false,
        hasIncreaseAction: false,
      ),
    );
    semantics.dispose();
  });

  testWidgets('It can only show a score', (tester) async {
    await tester.pumpWidget(
      filmed(
        app(
          const StyledRating(value: 2.25, readOnly: true, markStyle: circles),
        ),
      ),
    );
    // It doesn't need space for a finger.
    expect(tester.getSize(rating).height, 24);
    final third = mark(tester, 2);
    expect(await colorAt(tester, third - const Offset(8, 0)), green);
    expect(await colorAt(tester, third - const Offset(4, 0)), red);
    await tester.tapAt(mark(tester, 4));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(rating).outline, isNull);
    expect(tester.lookIn(rating).opacity, isNull);

    // Without any of that, it is disabled.
    await tester.pumpWidget(app(const StyledRating(value: 2)));
    await tester.pumpAndSettle();
    expect(tester.lookIn(rating).opacity, 0.4);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(rating).outline, isNull);
  });

  testWidgets('It can have the focus from the start, or later', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(app(stars(focusNode: node)));
    node.requestFocus();
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.arrowUp);
    expect(tester.kept<double>(), 4);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(StyledRating(value: 1, onChanged: (_) {}, autofocus: true)),
    );
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'rating');
  });

  testWidgets('It can have any number of marks', (tester) async {
    await tester.pumpWidget(app(stars(max: 10, first: 8)));
    expect(tester.getSize(rating).width, 10 * 24 + 9 * 4);
    // There can suddenly be less of them than the value.
    await tester.pumpWidget(app(stars(max: 3)));
    await tester.pumpAndSettle();
    expect(tester.getSize(rating).width, 3 * 24 + 2 * 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('In a narrow place, its marks are smaller', (tester) async {
    await tester.pumpWidget(
      filmed(app(SizedBox(width: 68, child: stars(first: 1)))),
    );
    expect(tester.takeException(), isNull);
    final all = tester.getRect(rating);
    await tester.tapAt(all.centerRight - const Offset(5, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 5);
    await tester.tapAt(all.center);
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 3);
  });

  testWidgets('In a field, it can be wrong', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(errorColor: red),
        StyledField(
          labelText: 'Your stay',
          errorText: 'Please give it some stars.',
          child: StyledRating(value: 0, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.lookIn(rating, 1).side?.color, red);
  });

  testWidgets('It has a style for the box and for each mark', (tester) async {
    Widget styled({double margin = 6}) => app(
      theme: const StyledThemeData(
        rating: Style(color: yellow),
        ratingMark: Style(width: 30),
      ),
      StyledRating(
        value: 1,
        max: 2,
        onChanged: (_) {},
        style: const Style(padding: EdgeInsets.all(10)),
        markStyle: Style(
          height: 30,
          margin: EdgeInsets.symmetric(horizontal: margin),
        ),
      ),
    );
    await tester.pumpWidget(styled());
    expect(tester.lookIn(rating).color, yellow);
    // There is only space between the marks.
    expect(tester.getSize(rating), const Size(30 * 2 + 12 + 20, 50));
    await tester.pumpWidget(styled(margin: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getSize(rating).width, inExclusiveRange(84, 92));
    await tester.pumpAndSettle();
    expect(tester.getSize(rating).width, 84);
  });

  testWidgets('A tap on its margin does nothing', (tester) async {
    await tester.pumpWidget(
      app(
        Keeper(
          1.0,
          builder: (value, onChanged) => StyledRating(
            value: value,
            onChanged: onChanged,
            style: const Style(margin: EdgeInsets.all(20)),
          ),
        ),
      ),
    );
    final all = tester.getRect(rating);
    await tester.tapAt(all.centerRight - const Offset(10, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 1);
    await tester.tapAt(all.centerRight - const Offset(30, 0));
    await tester.pumpAndSettle();
    expect(tester.kept<double>(), 5);
  });
}
