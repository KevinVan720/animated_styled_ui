import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// Some boxes that make space for each other.
void main() {
  Widget row(
    List<int> numbers, {
    Axis direction = Axis.vertical,
    bool disableAnimations = false,
    ValueChanged<int>? onTap,
  }) => app(
    disableAnimations: disableAnimations,
    isCentered: false,
    Align(
      alignment: Alignment.topLeft,
      child: ComeAndGo(
        direction: direction,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final number in numbers)
            GestureDetector(
              key: PartKey(number),
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap?.call(number),
              child: SizedBox.square(dimension: 40, child: Text('$number')),
            ),
        ],
      ),
    ),
  );

  double top(WidgetTester tester, int number) =>
      tester.getTopLeft(find.text('$number')).dy;

  testWidgets('At first, everything is just there', (tester) async {
    await tester.pumpWidget(row([1, 2, 3]));
    expect(top(tester, 3), 80);
    await tester.pump(const Duration(milliseconds: 60));
    expect(top(tester, 3), 80);
  });

  testWidgets('A new one makes space for itself', (tester) async {
    await tester.pumpWidget(row([1, 3]));
    await tester.pumpWidget(row([1, 2, 3]));
    expect(top(tester, 3), 40);
    var before = 40.0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(top(tester, 3) - before, inInclusiveRange(-1, 12));
      before = top(tester, 3);
    }
    expect(before, 80);
  });

  testWidgets('One that is gone closes its gap', (tester) async {
    await tester.pumpWidget(row([1, 2, 3]));
    await tester.pumpWidget(row([1, 3]));
    expect(top(tester, 3), 80);
    await tester.pump();
    expect(top(tester, 3), 80);
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('2'), findsOne);
    expect(top(tester, 3), inExclusiveRange(40, 80));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNothing);
    expect(top(tester, 3), 40);
  });

  testWidgets('Nobody can tap one that is on its way out', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(row([1, 2, 3], onTap: taps.add));
    await tester.pumpWidget(row([1, 3], onTap: taps.add));
    await tester.pump();
    await tester.tapAt(const Offset(20, 45));
    expect(taps, isEmpty);
    await tester.tapAt(const Offset(20, 20));
    expect(taps, [1]);
    await tester.pumpAndSettle();
  });

  testWidgets('One can come back on its way out', (tester) async {
    await tester.pumpWidget(row([1, 2, 3]));
    await tester.pumpWidget(row([1, 3]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final onTheWay = top(tester, 3);
    expect(onTheWay, inExclusiveRange(40, 80));
    await tester.pumpWidget(row([1, 2, 3]));
    expect(top(tester, 3), moreOrLessEquals(onTheWay, epsilon: 1));
    await tester.pumpAndSettle();
    expect(top(tester, 3), 80);
  });

  testWidgets('One can also come back before it has moved', (tester) async {
    await tester.pumpWidget(row([1, 2, 3]));
    await tester.pumpWidget(row([1, 3]));
    await tester.pumpWidget(row([1, 2, 3]));
    while (tester.binding.hasScheduledFrame) {
      expect(top(tester, 3), 80);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('2'), findsOne);
  });

  testWidgets('If one takes the place of another, nothing below moves', (
    tester,
  ) async {
    await tester.pumpWidget(row([1, 2, 9]));
    for (final numbers in [
      [1, 3, 9],
      [4, 3, 9],
      [4, 1, 9],
    ]) {
      await tester.pumpWidget(row(numbers));
      // What is new is there at once, but it still needs its space.
      for (final number in numbers) {
        expect(find.text('$number'), findsOne);
      }
      while (tester.binding.hasScheduledFrame) {
        expect(top(tester, 9), moreOrLessEquals(80, epsilon: 0.5));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(top(tester, 9), 80);
      expect(find.byType(GestureDetector), findsNWidgets(3));
    }
  });

  testWidgets('A new one can have the focus at once', (tester) async {
    Widget nodes(FocusNode node) => app(
      ComeAndGo(
        children: [
          Focus(
            key: ObjectKey(node),
            focusNode: node,
            child: const Text('text'),
          ),
        ],
      ),
    );
    final (first, second) = (FocusNode(), FocusNode());
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    await tester.pumpWidget(nodes(first));
    await tester.pumpWidget(nodes(second));
    second.requestFocus();
    await tester.pump();
    expect(second.hasPrimaryFocus, isTrue);
    await tester.pumpAndSettle();
    expect(second.hasPrimaryFocus, isTrue);
  });

  testWidgets('One that is gone before it could open leaves nothing behind', (
    tester,
  ) async {
    await tester.pumpWidget(row([1, 2]));
    await tester.pumpWidget(row([1, 3]));
    await tester.pumpWidget(row([1]));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNothing);
    expect(find.text('3'), findsNothing);
    expect(tester.getSize(find.byType(ComeAndGo)).height, 40);
  });

  testWidgets('Those with numbers stay in their order', (tester) async {
    List<String> all() => [
      for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
    ];
    await tester.pumpWidget(row([1, 2, 3, 4]));
    await tester.pumpWidget(row([3, 4, 5, 6]));
    expect(all(), ['1', '2', '3', '4', '5', '6']);
    // Now some go in the other direction before the others are gone.
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpWidget(row([0, 1, 2]));
    expect(all(), ['0', '1', '2', '3', '4', '5', '6']);
    await tester.pumpAndSettle();
    expect(all(), ['0', '1', '2']);
    // Nothing is left of what was between them.
    await tester.pumpWidget(row([8]));
    await tester.pumpAndSettle();
    expect(all(), ['8']);
    expect(top(tester, 8), 0);
  });

  testWidgets('They can also be beside each other', (tester) async {
    await tester.pumpWidget(row([1, 2, 3], direction: Axis.horizontal));
    await tester.pumpWidget(row([1, 3], direction: Axis.horizontal));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final left = tester.getTopLeft(find.text('3')).dx;
    expect(left, inExclusiveRange(40, 80));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('3')).dx, 40);
  });

  testWidgets('Without motion, there are no gaps', (tester) async {
    await tester.pumpWidget(row([1, 2, 3], disableAnimations: true));
    await tester.pumpWidget(row([1, 3], disableAnimations: true));
    expect(find.text('2'), findsNothing);
    expect(top(tester, 3), 40);
    await tester.pumpWidget(row([1, 2, 3], disableAnimations: true));
    expect(top(tester, 3), 80);
  });
}
