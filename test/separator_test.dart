import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/line.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final lines = find.byType(Line);

  Rect lineIn(WidgetTester tester, [int index = 0]) => tester.getRect(
    find
        .descendant(of: lines, matching: find.byType(StyledContainer))
        .at(index),
  );

  testWidgets('A line is as long as the space, without its indents', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        app(
          direction: direction,
          const SizedBox(
            width: 200,
            child: StyledSeparator(indent: 30, endIndent: 10),
          ),
        ),
      );
      final all = tester.getRect(find.byType(StyledSeparator));
      final line = lineIn(tester);
      expect(line.size, const Size(160, 1));
      expect(
        line.left - all.left,
        direction == TextDirection.ltr ? 30 : 10,
        reason: '$direction',
      );
    }
  });

  testWidgets('A vertical one is as high as what is beside it', (tester) async {
    Widget row(double height) => app(
      IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 20, height: height),
            const StyledSeparator(
              direction: Axis.vertical,
              indent: 6,
              endIndent: 4,
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(row(90));
    expect(lineIn(tester).size, const Size(1, 80));
    // Without anything that limits it, it is as high as a line of text.
    await tester.pumpWidget(
      app(
        const SingleChildScrollView(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [StyledSeparator(direction: Axis.vertical)],
          ),
        ),
      ),
    );
    expect(lineIn(tester).size, const Size(1, 24));
  });

  testWidgets('A label is in the middle of the line', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        app(
          direction: direction,
          const SizedBox(
            width: 200,
            child: StyledSeparator(indent: 20, label: Text('or')),
          ),
        ),
      );
      final isRight = direction == TextDirection.rtl;
      final all = tester.getRect(find.byType(StyledSeparator));
      final label = tester.getRect(find.text('or'));
      final places = [lineIn(tester), lineIn(tester, 1)]
        ..sort((a, b) => a.left.compareTo(b.left));
      final [first, last] = places;
      expect(first.left, all.left + (isRight ? 0 : 20));
      expect(last.right, all.right - (isRight ? 20 : 0));
      expect(first.width, last.width);
      expect(label.left - first.right, 12);
      expect(last.left - label.right, 12);
      expect(first.center.dy, moreOrLessEquals(label.center.dy, epsilon: 1));
    }
  });

  testWidgets('A long label gets several lines', (tester) async {
    await tester.pumpWidget(
      app(
        const SizedBox(
          width: 200,
          child: StyledSeparator(label: Text('everything before this is old')),
        ),
      ),
    );
    final all = tester.getRect(find.byType(StyledSeparator));
    final label = tester.getRect(find.byType(Text));
    expect(all.height, greaterThan(24));
    expect(label.left, greaterThan(lineIn(tester).left));
    expect(label.right, lessThan(all.right));
    // There still is a line at both sides.
    expect(lineIn(tester).width, greaterThan(0));
    expect(lineIn(tester, 1).width, greaterThan(0));
  });

  testWidgets('A screen reader only reads the label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Sign in'),
            StyledSeparator(),
            Text('Sign up'),
            StyledSeparator(label: Text('or')),
            Text('Go back'),
          ],
        ),
      ),
    );
    expect(
      tester.semantics.simulatedAccessibilityTraversal().map(
        (node) => node.label,
      ),
      ['Sign in', 'Sign up', 'or', 'Go back'],
    );
    semantics.dispose();
  });

  testWidgets('One style is for lines in both directions', (tester) async {
    const theme = StyledThemeData(
      separator: Style(
        height: 3,
        color: red,
        margin: EdgeInsets.only(top: 5, bottom: 9),
      ),
    );
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        app(theme: theme, direction: direction, const StyledSeparator()),
      );
      await tester.pumpAndSettle();
      final all = tester.getRect(find.byType(StyledSeparator));
      expect(all.height, 3 + 5 + 9);
      expect(tester.lookIn(lines).color, red);

      await tester.pumpWidget(
        app(
          theme: theme,
          direction: direction,
          const SizedBox(
            height: 50,
            child: StyledSeparator(direction: Axis.vertical),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final look = tester.lookIn(lines);
      expect(look.width, 3);
      expect(look.color, red);
      expect(
        look.margin!.resolve(direction),
        direction == TextDirection.ltr
            ? const EdgeInsets.only(left: 5, right: 9)
            : const EdgeInsets.only(left: 9, right: 5),
      );
      expect(tester.getSize(find.byType(StyledSeparator)), const Size(17, 50));
    }
  });

  testWidgets('The lines in a menu look like the others', (tester) async {
    Future<void> show(StyledThemeData? theme) async {
      await tester.pumpWidget(
        app(
          theme: theme,
          key: ValueKey(theme),
          StyledMenuButton(
            items: [
              StyledMenuItem(label: 'Copy', onPressed: () {}),
              StyledMenuItem(
                label: 'Delete',
                startsGroup: true,
                onPressed: () {},
              ),
            ],
            child: const Text('Edit'),
          ),
        ),
      );
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
    }

    double gap() =>
        tester.getTopLeft(find.text('Delete')).dy -
        tester.getBottomLeft(find.text('Copy')).dy;

    await show(null);
    final usual = gap();
    expect(tester.lookIn(lines).height, 1);
    await show(const StyledThemeData(separator: Style(height: 5, color: red)));
    expect(tester.lookIn(lines).color, red);
    expect(gap(), usual + 4);
  });
}
