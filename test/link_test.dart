import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final link = find.byType(StyledLink);

  /// A link in the middle of some words.
  Widget inText(StyledLink link, {TextStyle? style, TextScaler? textScaler}) =>
      Text.rich(
        TextSpan(
          text: 'Read the ',
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: link,
            ),
            const TextSpan(text: ' first.'),
          ],
        ),
        style: style,
        textScaler: textScaler,
      );

  Color? lineOf(WidgetTester tester) =>
      tester.textStyleOf('Terms').decorationColor;

  testWidgets('opens something with a tap and with a key', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      app(
        StyledLink(
          onPressed: () => count++,
          autofocus: true,
          child: const Text('Terms'),
        ),
      ),
    );
    await tester.tap(find.text('Terms'));
    expect(count, 1);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(count, 2);
  });

  testWidgets('is a link for a screen reader', (tester) async {
    await tester.pumpWidget(
      app(StyledLink(onPressed: () {}, child: const Text('Terms'))),
    );
    expect(
      tester.heard('Terms'),
      isSemantics(
        label: 'Terms',
        isLink: true,
        isButton: false,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
      ),
    );

    await tester.pumpWidget(
      app(
        StyledLink(
          onPressed: () {},
          semanticLabel: 'Terms of use',
          child: const Text('Terms'),
        ),
      ),
    );
    expect(
      tester.heard('Terms of use'),
      isSemantics(label: 'Terms of use', isLink: true, hasTapAction: true),
    );
    expect(find.semantics.byLabel('Terms'), findsNothing);
  });

  testWidgets('only has words without something to open', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    Widget build(VoidCallback? onPressed) => app(
      StyledLink(
        onPressed: onPressed,
        focusNode: node,
        child: const Text('Terms'),
      ),
    );
    await tester.pumpWidget(build(() {}));
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
    expect(lineOf(tester)!.a, greaterThan(0));
    final before = tester.getRect(find.text('Terms'));

    await tester.pumpWidget(build(null));
    await tester.pumpAndSettle();
    expect(node.hasFocus, isFalse);
    expect(lineOf(tester)!.a, 0);
    expect(tester.lookIn(link).opacity, 0.4);
    expect(tester.getRect(find.text('Terms')), before);
    expect(
      tester.heard('Terms'),
      isSemantics(
        label: 'Terms',
        isLink: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
  });

  testWidgets('has a line that is stronger under a mouse', (tester) async {
    await tester.pumpWidget(
      app(StyledLink(onPressed: () {}, child: const Text('Terms'))),
    );
    expect(tester.textStyleOf('Terms').decoration, TextDecoration.underline);
    // Somebody who can't see colors needs the line to find the link.
    expect(
      contrast(Color.alphaBlend(lineOf(tester)!, paper), paper),
      greaterThan(3),
    );
    expect(lineOf(tester)!.a, lessThan(0.6));

    final mouse = await tester.hover(link);
    await tester.pumpAndSettle();
    expect(lineOf(tester)!.a, 1);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(lineOf(tester)!.a, lessThan(0.6));

    tester.wantContrast();
    await tester.pumpAndSettle();
    expect(lineOf(tester)!.a, 1);
  });

  testWidgets('has a line in the color of its words', (tester) async {
    Widget build(TextStyle style) => app(
      StyledLink(
        onPressed: () {},
        style: Style(textStyle: style),
        child: const Text('Terms'),
      ),
    );
    await tester.pumpWidget(build(const TextStyle(color: blue)));
    expect(tester.textStyleOf('Terms').color, blue);
    expect(lineOf(tester)!.withValues(alpha: 1), blue);

    await tester.pumpWidget(build(const TextStyle(decorationColor: red)));
    await tester.pumpAndSettle();
    expect(lineOf(tester), red);
  });

  testWidgets('answers to a mouse without a line, too', (tester) async {
    await tester.pumpWidget(
      app(
        StyledLink(
          onPressed: () {},
          style: const Style(
            textStyle: TextStyle(decoration: TextDecoration.none),
          ),
          child: const Text('Terms'),
        ),
      ),
    );
    expect(tester.textStyleOf('Terms').decoration, TextDecoration.none);
    expect(tester.lookIn(link).overlayColor, isNull);
    await tester.hover(link);
    await tester.pumpAndSettle();
    expect(tester.lookIn(link).overlayColor, isNotNull);
  });

  testWidgets('shows where the focus is, and what is pressed', (tester) async {
    await tester.pumpWidget(
      app(
        StyledLink(
          onPressed: () {},
          autofocus: true,
          child: const Text('Terms'),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.shiftLeft);
    expect(tester.lookIn(link).outline?.color, ink);

    final finger = await tester.startGesture(tester.getCenter(link));
    await tester.pumpAndSettle();
    expect(tester.lookIn(link).opacity, 0.6);
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.lookIn(link).opacity ?? 1, 1);
  });

  testWidgets('starts where other texts start, and is easy to tap', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      var count = 0;
      await tester.pumpWidget(
        app(
          direction: direction,
          SizedBox(
            width: 200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Above'),
                StyledLink(onPressed: () => count++, child: const Text('Go')),
              ],
            ),
          ),
        ),
      );
      double startOf(String text) {
        final rect = tester.getRect(find.text(text));
        return direction == TextDirection.ltr ? rect.left : -rect.right;
      }

      expect(startOf('Go'), startOf('Above'));
      final target = tester.getSemantics(find.text('Go')).rect.size;
      expect(target.width, greaterThanOrEqualTo(40));
      expect(target.height, greaterThanOrEqualTo(40));

      final words = tester.getRect(find.text('Go'));
      await tester.tapAt(words.center.translate(0, 18));
      expect(count, 1);
      // Far away from its words, there is nothing to tap.
      final farAway = direction == TextDirection.ltr ? 120.0 : -120.0;
      await tester.tapAt(words.center.translate(farAway, 0));
      expect(count, 1);
    }
  });

  testWidgets('has several lines if there is not enough space', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 80,
          child: StyledLink(
            onPressed: () {},
            child: const Text('A long name of a page'),
          ),
        ),
      ),
    );
    expect(tester.getSize(link).width, 80);
    expect(tester.getSize(find.byType(RichText)).height, greaterThan(30));
  });

  group('In a text, it', () {
    testWidgets('can be used', (tester) async {
      var count = 0;
      await tester.pumpWidget(
        app(
          inText(
            StyledLink(
              onPressed: () => count++,
              autofocus: true,
              child: const Text('terms'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('terms'));
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(count, 2);
      expect(
        tester.heard('terms'),
        isSemantics(label: 'terms', isLink: true, hasTapAction: true),
      );
    });

    testWidgets('looks like the words around it', (tester) async {
      final build = inText(
        StyledLink(onPressed: () {}, child: const Text('terms')),
        style: const TextStyle(
          color: Color(0xFF7C2D12),
          fontSize: 23,
          fontWeight: FontWeight.w700,
        ),
      );
      await tester.pumpWidget(app(build));
      final style = tester.textStyleOf('terms');
      expect(style.fontSize, 23);
      expect(style.fontWeight, FontWeight.w700);
      expect(style.color, const Color(0xFF7C2D12));

      // It is as high as the line that it is in, and on it.
      final words = tester.renderObject<RenderBox>(find.text('terms'));
      final text = tester.renderObject<RenderBox>(find.byType(RichText).first);
      double lineIn(RenderBox box) =>
          box.localToGlobal(Offset.zero).dy +
          box.getDryBaseline(box.constraints, TextBaseline.alphabetic)!;
      expect(lineIn(words), moreOrLessEquals(lineIn(text), epsilon: 0.5));
    });

    testWidgets('looks like the part of the text that it is in', (
      tester,
    ) async {
      Widget build(double size) => app(
        Text.rich(
          TextSpan(
            style: TextStyle(fontSize: size),
            children: [
              const TextSpan(text: 'Read '),
              WidgetSpan(
                child: StyledLink(onPressed: () {}, child: const Text('this')),
              ),
              TextSpan(
                text: ' and ',
                style: const TextStyle(fontWeight: FontWeight.w700),
                children: [
                  WidgetSpan(
                    child: Padding(
                      padding: const EdgeInsets.all(1),
                      child: StyledLink(
                        onPressed: () {},
                        child: const Text('that'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      for (final size in [23.0, 31.0]) {
        await tester.pumpWidget(build(size));
        final light = tester.textStyleOf('this');
        final bold = tester.textStyleOf('that');
        expect((light.fontSize, bold.fontSize), (size, size));
        expect(light.fontWeight, isNot(FontWeight.w700));
        expect(bold.fontWeight, FontWeight.w700);
      }
    });

    testWidgets('moves along with the words around it', (tester) async {
      final text = inText(
        StyledLink(onPressed: () {}, child: const Text('terms')),
      );
      Widget build(double size) => app(
        StyledContainer(
          style: Style(
            textStyle: TextStyle(fontSize: size),
            motion: const StyleMotion.curve(
              Duration(milliseconds: 100),
              Curves.linear,
            ),
          ),
          child: text,
        ),
      );
      double? around() => tester
          .widget<RichText>(find.byType(RichText).first)
          .text
          .style!
          .fontSize;
      await tester.pumpWidget(build(10));
      await tester.pumpAndSettle();
      expect(tester.textStyleOf('terms').fontSize, 10);
      await tester.pumpWidget(build(30));
      await tester.pump(const Duration(milliseconds: 50));
      expect(around(), closeTo(20, 1));
      expect(tester.textStyleOf('terms').fontSize, around());
      await tester.pumpAndSettle();
      expect(tester.textStyleOf('terms').fontSize, 30);
    });

    testWidgets('is as large as they are if somebody needs that', (
      tester,
    ) async {
      double heightOf(String text) => tester
          .getSize(
            find.byWidgetPredicate(
              (widget) =>
                  widget is RichText && widget.text.toPlainText() == text,
            ),
          )
          .height;
      final link = StyledLink(onPressed: () {}, child: const Text('terms'));
      await tester.pumpWidget(app(inText(link)));
      final before = heightOf('terms');

      await tester.pumpWidget(app(textScale: 2, inText(link)));
      await tester.pumpAndSettle();
      // The text around it does that by making all of the link larger.
      expect(heightOf('terms'), before);
      expect(
        tester.getRect(find.text('terms')).height,
        moreOrLessEquals(2 * before, epsilon: 1),
      );
    });

    testWidgets('leaves the lines as high as they are', (tester) async {
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Read the terms first.', key: ValueKey('without')),
              KeyedSubtree(
                key: const ValueKey('with'),
                child: inText(
                  StyledLink(onPressed: () {}, child: const Text('terms')),
                ),
              ),
            ],
          ),
        ),
      );
      double height(String key) =>
          tester.getSize(find.byKey(ValueKey(key))).height;
      expect(height('with'), height('without'));
    });
  });

  testWidgets('goes on top of the style in a theme', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          link: Style(
            color: yellow,
            textStyle: TextStyle(color: ink),
          ),
        ),
        StyledLink(
          onPressed: () {},
          style: const Style(padding: EdgeInsets.all(5)),
          child: const Text('Terms'),
        ),
      ),
    );
    final look = tester.lookIn(link);
    expect(look.color, yellow);
    expect(look.padding, const EdgeInsets.all(5));
  });
}
