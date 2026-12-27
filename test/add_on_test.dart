import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final input = find.byType(EditableText), field = find.byType(StyledTextField);

  Widget website({
    String? prefix = 'https://',
    String? suffix = '.com',
    double width = 300,
    double textScale = 1,
    TextDirection direction = TextDirection.ltr,
    StyledThemeData? theme,
    Style? addOnStyle,
  }) => app(
    theme: theme,
    textScale: textScale,
    direction: direction,
    SizedBox(
      width: width,
      child: StyledTextField(
        labelText: 'Website',
        hintText: 'example',
        prefixText: prefix,
        suffixText: suffix,
        addOnStyle: addOnStyle,
      ),
    ),
  );

  testWidgets('The texts beside a text are at both ends of the field', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(website(direction: direction));
      await tester.pumpAndSettle();
      final box = tester.getRect(field), text = tester.getRect(input);
      final prefix = tester.getRect(find.text('https://'));
      final suffix = tester.getRect(find.text('.com'));
      // How far each one is from the next one, from the left to the right.
      final gaps = switch (direction) {
        TextDirection.ltr => [
          prefix.left - box.left,
          text.left - prefix.right,
          suffix.left - text.right,
          box.right - suffix.right,
        ],
        TextDirection.rtl => [
          suffix.left - box.left,
          text.left - suffix.right,
          prefix.left - text.right,
          box.right - prefix.right,
        ],
      };
      expect(gaps.map((gap) => gap.roundToDouble()), [12, 6, 6, 12]);
    }
  });

  testWidgets('A tap on a text beside a text goes to the text', (tester) async {
    for (final text in ['https://', '.com']) {
      await tester.pumpWidget(website());
      await tester.pumpAndSettle();
      FocusNode node() => tester.widget<EditableText>(input).focusNode;
      expect(node().hasFocus, isFalse);
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
      expect(node().hasFocus, isTrue, reason: text);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('A screen reader says the texts beside a text with its name', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(website());
    await tester.enterText(input, 'ada');
    await tester.pumpAndSettle();
    final heard = tester.heard(RegExp('^Website')).getSemanticsData();
    expect(heard.label.split('\n'), ['Website', 'https://', '.com']);
    expect(heard.value, 'ada');
    expect(find.semantics.byLabel('https://'), findsNothing);
    semantics.dispose();
  });

  testWidgets('The texts beside a text give way to it if there is no space', (
    tester,
  ) async {
    await tester.pumpWidget(
      website(prefix: 'https://www.example.com/users/', width: 200),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // The box has 176 beside its padding.
    expect(
      tester.getSize(input).width,
      moreOrLessEquals(176 * 0.4, epsilon: 1),
    );
    // Large letters need more space, too.
    await tester.pumpWidget(website(width: 200, textScale: 3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(input).width,
      moreOrLessEquals(176 * 0.4, epsilon: 1),
    );
    expect(
      tester.getRect(find.text('.com')).right,
      lessThanOrEqualTo(tester.getRect(field).right - 12),
    );
  });

  testWidgets('A text beside a text can have any size on the same line', (
    tester,
  ) async {
    const small = Style(textStyle: TextStyle(fontSize: 9, color: red));
    await tester.pumpWidget(website(addOnStyle: small));
    await tester.pumpAndSettle();
    double lineOf(Finder text) {
      final box = tester.renderObject<RenderBox>(text);
      final line = box.getDryBaseline(box.constraints, TextBaseline.alphabetic);
      return tester.getTopLeft(text).dy + line!;
    }

    expect(tester.textStyleOf('https://').color, red);
    final line = lineOf(input);
    expect(lineOf(find.text('https://')), moreOrLessEquals(line, epsilon: 1));
    expect(lineOf(find.text('.com')), moreOrLessEquals(line, epsilon: 1));

    // The style of a theme is below its own one.
    await tester.pumpWidget(
      website(
        theme: const StyledThemeData(
          fieldAddOn: Style(textStyle: TextStyle(color: blue)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.textStyleOf('https://').color, blue);
  });

  testWidgets('A text beside a text comes and goes smoothly', (tester) async {
    await tester.pumpWidget(website(suffix: null));
    await tester.pumpAndSettle();
    double width() => tester.getSize(input).width;
    final before = width();
    expect(find.text('.com'), findsNothing);

    await tester.pumpWidget(website());
    await tester.pump(const Duration(milliseconds: 40));
    final opening = width();
    await tester.pumpAndSettle();
    final open = width();
    expect(opening, allOf(lessThan(before), greaterThan(open)));

    await tester.enterText(input, 'ada');
    await tester.pumpWidget(website(suffix: null));
    await tester.pump(const Duration(milliseconds: 40));
    expect(width(), allOf(lessThan(before), greaterThan(open)));
    expect(find.text('.com'), findsOne);
    await tester.pumpAndSettle();
    expect(width(), before);
    expect(find.text('.com'), findsNothing);
    expect(find.text('ada'), findsOne);
  });
}
