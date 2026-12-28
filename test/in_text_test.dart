import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  Widget inText(Widget child) => Text.rich(
    TextSpan(
      text: 'Now ',
      children: [
        WidgetSpan(child: child),
        const TextSpan(text: ' there'),
      ],
    ),
  );

  Widget page(double scale, Widget child) => app(
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    ),
  );

  for (final (component, name) in [
    (const StyledKbd('Esc'), 'A key'),
    (const StyledBadge(count: 12), 'A number'),
    (const StyledBadge(), 'A dot'),
    (const StyledTag(label: 'Draft', icon: SizedBox.square()), 'A tag'),
    (const StyledCounter(12), 'A counter'),
    (
      StyledSwap(value: 'Draft', builder: (_, value) => Text(value)),
      'A swapped word',
    ),
    (StyledLink(onPressed: () {}, child: const Text('Draft')), 'A link'),
  ]) {
    testWidgets('$name in a text gets larger along with the words', (
      tester,
    ) async {
      final part = find.byType(component.runtimeType);
      Future<Size> sizeAt(double scale) async {
        await tester.pumpWidget(page(scale, inText(component)));
        await tester.pumpAndSettle();
        // That is how large it is on the screen.
        return tester.getRect(part).size;
      }

      final usual = await sizeAt(1), large = await sizeAt(2);
      expect(large.width, moreOrLessEquals(usual.width * 2, epsilon: 2));
      expect(large.height, moreOrLessEquals(usual.height * 2, epsilon: 2));
    });
  }

  testWidgets('A popup of a button in a text is as large as any other one', (
    tester,
  ) async {
    Future<Size> sizeIn(Widget Function(Widget button) around) async {
      await tester.pumpWidget(
        page(
          2,
          around(
            StyledPopover.secondary(
              builder: (_, _) => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StyledKbd('Esc'),
                  StyledTag(label: 'Draft'),
                ],
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final size = tester.getRect(find.byType(StyledKbd)).size;
      await tester.pumpWidget(const SizedBox());
      return size;
    }

    final usual = await sizeIn((button) => button);
    expect(await sizeIn(inText), usual);
  });
}
