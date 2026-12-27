import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/steps_layout.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

const _gray = Color(0xFF999999);

void main() {
  final all = find.byType(StyledStepProgress);
  const names = ['Cart', 'Address', 'Payment', 'Done'];

  Widget view({
    int first = 1,
    List<String> labels = names,
    double width = 700,
    Axis axis = Axis.horizontal,
    bool isEnabled = true,
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    double textScale = 1,
  }) => app(
    direction: direction,
    disableAnimations: disableAnimations,
    textScale: textScale,
    SizedBox(
      width: width,
      child: Keeper(
        first,
        builder: (value, onChanged) => StyledStepProgress(
          steps: [for (final label in labels) StyledStep(label: label)],
          currentStep: value,
          onStepPressed: isEnabled ? onChanged : null,
          direction: axis,
          markStyle: const Style(
            color: blue,
            selected: Style(color: green),
            focused: Style(color: red),
          ),
          lineStyle: const Style(
            color: _gray,
            selected: Style(color: yellow),
          ),
          semanticLabel: 'Your order',
        ),
      ),
    ),
  );

  void goTo(WidgetTester tester, int step) =>
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(step);

  /// The boxes with one of these colors, in the order of the steps.
  List<Rect> boxes(WidgetTester tester, Set<Color> colors) => [
    for (final element in find.byType(StyledContainer).evaluate())
      if (element.widget case StyledContainer(:final style)
          when colors.contains(style.color))
        tester.getRect(find.byElementPredicate((it) => it == element)),
  ];
  final marks = {blue, green, red};

  /// What somebody taps is in front of the texts.
  Future<void> tapOn(WidgetTester tester, String name) async {
    await tester.tapAt(tester.getCenter(find.text(name)));
    await tester.pumpAndSettle();
  }

  testWidgets('The steps are in a row, with their labels below them', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(view(direction: direction));
      await tester.pumpAndSettle();
      final isLtr = direction == TextDirection.ltr;
      final box = tester.getRect(all);
      final circles = [
        for (final place in boxes(tester, marks))
          if (place.size == const Size(28, 28)) place,
      ];
      expect(circles, hasLength(4));
      // They go from one end to the other.
      expect((isLtr ? circles.first : circles.last).left, box.left);
      expect((isLtr ? circles.last : circles.first).right, box.right);
      for (final (index, name) in names.indexed) {
        final label = tester.getRect(find.text(name));
        expect(label.top, circles[index].bottom + 8);
        // The first and the last one don't leave the row.
        expect(
          label.center.dx,
          within(
            distance: index == 1 || index == 2 ? 0.1 : 40.0,
            from: circles[index].center.dx,
          ),
        );
        expect(label.left, greaterThanOrEqualTo(box.left));
        expect(label.right, lessThanOrEqualTo(box.right));
      }
    }
  });

  testWidgets('In a column, the labels are beside the steps', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(view(axis: Axis.vertical, direction: direction));
      await tester.pumpAndSettle();
      final isLtr = direction == TextDirection.ltr;
      final circles = [
        for (final place in boxes(tester, marks))
          if (place.size == const Size(28, 28)) place,
      ];
      for (final (index, name) in names.indexed) {
        final label = tester.getRect(find.text(name)), circle = circles[index];
        expect(label.center.dy, circle.center.dy);
        expect(
          isLtr ? label.left : label.right,
          isLtr ? circle.right + 8 : circle.left - 8,
        );
        if (index > 0) expect(circle.top, circles[index - 1].bottom + 28);
      }
    }
  });

  testWidgets('A step that is done has a check mark and a full line', (
    tester,
  ) async {
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    List<double> filled() => [
      for (final line in boxes(tester, {yellow})) line.width,
    ];
    final checks = find.byWidgetPredicate((widget) => widget is StyledGlyph);
    int visible(Finder finder) => [
      for (final element in finder.evaluate())
        if (element.findAncestorWidgetOfExactType<StyledContainer>()!.hidden ==
            false)
          element,
    ].length;
    final length = boxes(tester, {
      _gray,
    }).firstWhere((line) => line.height == 2).width;
    expect(length, greaterThan(100));
    expect(filled(), [length, 0, 0]);
    expect(visible(checks), 1);
    expect(visible(find.text('1')), 0);
    expect(visible(find.text('2')), 1);

    goTo(tester, 2);
    await tester.pump();
    var last = 0.0;
    for (var time = 0; time < 160; time += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(filled()[1], inInclusiveRange(last, length));
      expect(filled()[1] - last, lessThan(length * 0.4));
      last = filled()[1];
    }
    await tester.pumpAndSettle();
    expect(filled(), [length, length, 0]);
    expect(visible(checks), 2);

    goTo(tester, 4);
    await tester.pumpAndSettle();
    expect(filled(), [length, length, length]);
    expect(visible(checks), 4);
  });

  testWidgets('Without animations, everything is there at once', (
    tester,
  ) async {
    await tester.pumpWidget(view(disableAnimations: true));
    await tester.pumpAndSettle();
    goTo(tester, 2);
    await tester.pump();
    final lines = boxes(tester, {yellow});
    expect(lines[2].width, 0);
    expect(lines[1].width, lines[0].width);
  });

  testWidgets('Somebody can go back to a step that is done', (tester) async {
    for (final axis in Axis.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(view(first: 2, axis: axis));
      await tester.pumpAndSettle();
      // This one isn't done yet.
      await tapOn(tester, 'Done');
      await tapOn(tester, 'Payment');
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 2);
      await tapOn(tester, 'Address');
      expect(tester.kept<int>(), 1);
      // All around the mark counts, too.
      final mark = boxes(tester, marks).first;
      await tester.tapAt(mark.center + const Offset(0, 19));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 0);
    }
  });

  testWidgets('Without a callback, nobody can go back', (tester) async {
    await tester.pumpWidget(view(first: 2, isEnabled: false));
    await tapOn(tester, 'Address');
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(tester.kept<int>(), 2);
  });

  testWidgets('The keyboard keeps its place when it goes back', (tester) async {
    await tester.pumpWidget(view(first: 2));
    await tester.pumpAndSettle();
    List<int> rings() => [
      for (final (index, look) in tester.looksIn(all).indexed)
        if (look.outline != null) index,
    ];
    expect(rings(), isEmpty);
    await tester.pressKey(LogicalKeyboardKey.tab);
    final [first] = rings();
    await tester.pressKey(LogicalKeyboardKey.tab);
    final [second] = rings();
    expect(second, first + 1);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(tester.kept<int>(), 1);
    // This is the current step now, so nobody can press it any more. But it
    // still has the focus, so the one before it is not far away.
    expect(rings(), [second]);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(rings(), [first]);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(tester.kept<int>(), 0);
  });

  testWidgets('A screen reader hears each step once', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    expect(tester.heard('Your order'), isNotNull);
    expect(
      tester.heard('Cart'),
      isSemantics(isButton: true, value: '1 of 4, Done', hasTapAction: true),
    );
    expect(
      tester.heard('Address'),
      isSemantics(isButton: false, value: '2 of 4', isSelected: true),
    );
    expect(
      tester.heard('Payment'),
      isSemantics(
        isButton: false,
        value: '3 of 4',
        hasSelectedState: false,
        hasTapAction: false,
      ),
    );
    // Its number would be heard twice.
    expect(find.semantics.byLabel('2'), findsNothing);
    semantics.dispose();
  });

  testWidgets('In a small space, there is only the label of the current step', (
    tester,
  ) async {
    await tester.pumpWidget(view(width: 240));
    await tester.pumpAndSettle();
    final box = tester.renderObject<RenderSteps>(find.byType(StepsLayout));
    List<String> labels() => [
      for (final name in names)
        if (box.paintsChild(_childOf(box, tester, name))) name,
    ];
    expect(labels(), ['Address']);
    // The label is still below its mark.
    expect(
      tester.getCenter(find.text('Address')).dx,
      closeTo(boxes(tester, marks)[1].center.dx, 0.1),
    );
    goTo(tester, 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(labels(), ['Address', 'Payment']);
    await tester.pumpAndSettle();
    expect(labels(), ['Payment']);
    // If there is more space again, all of them are back.
    await tester.pumpWidget(view(width: 600));
    await tester.pumpAndSettle();
    expect(labels(), names);
  });

  testWidgets('Long labels can have two lines', (tester) async {
    await tester.pumpWidget(
      view(width: 300, labels: const ['Your cart', 'The address', 'Pay now']),
    );
    await tester.pumpAndSettle();
    final heights = [
      for (final name in ['Your cart', 'The address', 'Pay now'])
        tester.getSize(find.text(name)).height,
    ];
    expect(heights.toSet(), {26});
  });

  testWidgets('Steps can come and go while one has the focus', (tester) async {
    await tester.pumpWidget(view(first: 2));
    await tester.pressKey(LogicalKeyboardKey.tab);
    for (final labels in [
      names.sublist(0, 3),
      names.sublist(0, 2),
      const <String>[],
      names,
    ]) {
      await tester.pumpWidget(view(labels: labels));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final name in names) {
        expect(find.text(name), findsNWidgets(labels.contains(name) ? 1 : 0));
      }
    }
  });
}

/// The child of the [box] that shows this [text].
RenderBox _childOf(RenderSteps box, WidgetTester tester, String text) {
  RenderObject child = tester.renderObject(find.text(text));
  while (child.parent != box) {
    child = child.parent!;
  }
  return child as RenderBox;
}
