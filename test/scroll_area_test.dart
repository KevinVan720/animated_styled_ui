import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  /// Things that are 40 high and 60 wide.
  Widget items(int count, {Axis axis = Axis.vertical}) => Flex(
    direction: axis,
    children: [
      for (var i = 0; i < count; i++)
        SizedBox(width: 60, height: 40, child: Text('$i')),
    ],
  );

  final area = find.byType(StyledScrollArea);

  /// Where the thumb is in the area, and how large it is.
  Rect thumb(WidgetTester tester) => tester
      .getRect(find.descendant(of: area, matching: find.byType(Part)).last)
      .shift(-tester.getTopLeft(area));

  bool isVisible(WidgetTester tester) =>
      tester.looksIn(area).isNotEmpty && tester.looksIn(area).last.opacity != 0;

  double offsetOf(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(of: area, matching: find.byType(Scrollable)),
      )
      .position
      .pixels;

  testWidgets('It is as large as its child, or as there is space', (
    tester,
  ) async {
    Future<void> show(int count) => tester.pumpWidget(
      app(
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 200),
          child: StyledScrollArea(child: items(count)),
        ),
      ),
    );
    await show(2);
    await tester.pumpAndSettle();
    expect(tester.getSize(area), const Size(60, 80));
    await tester.hover(area);
    expect(tester.looksIn(area), isEmpty, reason: 'nothing can scroll');
    await show(20);
    await tester.pumpAndSettle();
    expect(tester.getSize(area), const Size(60, 200));
    expect(isVisible(tester), true);
    await show(2);
    await tester.pumpAndSettle();
    expect(tester.looksIn(area), isEmpty);
  });

  testWidgets('The scrollbar is there while something scrolls', (tester) async {
    await tester.pumpWidget(
      app(SizedBox(height: 200, child: StyledScrollArea(child: items(20)))),
    );
    await tester.pumpAndSettle();
    expect(isVisible(tester), false);
    // The first 20 only say that it is not a tap.
    await tester.drag(area, const Offset(0, -140));
    await tester.pump();
    expect(offsetOf(tester), 120);
    expect(isVisible(tester), true);
    await tester.pump(const Duration(seconds: 1));
    expect(isVisible(tester), true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(isVisible(tester), false);
    await tester.pumpAndSettle();
  });

  testWidgets('With a mouse, the scrollbar can be used', (tester) async {
    await tester.pumpWidget(
      app(SizedBox(height: 200, child: StyledScrollArea(child: items(20)))),
    );
    await tester.pumpAndSettle();
    final mouse = await tester.hover(area);
    expect(isVisible(tester), true);
    // The mouse is above the bar, and then on it.
    expect(tester.lookIn(area, 1).width, 6);
    final corner = tester.getTopLeft(area);
    await mouse.moveTo(corner + const Offset(54, 20));
    await tester.pumpAndSettle();
    expect(tester.lookIn(area, 1).width, 8);
    // 800 pixels are 200 high, so 20 are 80. The first move only says that this
    // is not a click.
    await mouse.down(corner + const Offset(54, 20));
    await mouse.moveBy(const Offset(0, 2));
    await mouse.moveBy(const Offset(0, 20));
    await tester.pump();
    expect(offsetOf(tester), 80);
    await mouse.up();
    // Beside the thumb, it goes a page further.
    await mouse.down(corner + const Offset(54, 190));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(offsetOf(tester), 80 + 160);
    await mouse.moveTo(Offset.zero);
    await tester.pump(const Duration(seconds: 2));
    expect(isVisible(tester), false);
    await tester.pumpAndSettle();
  });

  testWidgets('A finger can tap on what is below the scrollbar', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        SizedBox(
          height: 200,
          child: StyledScrollArea(
            child: GestureDetector(
              onTap: () => taps++,
              behavior: HitTestBehavior.opaque,
              child: items(20),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopRight(area) + const Offset(-4, 100));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(offsetOf(tester), 0);
  });

  testWidgets('A scrollbar that is always there is beside the content', (
    tester,
  ) async {
    Future<void> show(bool thumbVisibility) => tester.pumpWidget(
      app(
        SizedBox(
          height: 200,
          child: StyledScrollArea(
            thumbVisibility: thumbVisibility,
            child: items(20),
          ),
        ),
      ),
    );
    await show(false);
    await tester.pumpAndSettle();
    expect(tester.getSize(area).width, 60);
    await show(true);
    await tester.pumpAndSettle();
    expect(tester.getSize(area).width, 72);
    expect(tester.getSize(find.byType(Flex)).width, 60);
    expect(isVisible(tester), true);
  });

  testWidgets('The keyboard scrolls it', (tester) async {
    tester.resize(const Size(400, 900));
    final node = FocusNode();
    addTearDown(node.dispose);
    Future<void> show(double height) => tester.pumpWidget(
      app(
        SizedBox(
          height: height,
          child: StyledScrollArea(focusNode: node, child: items(20)),
        ),
      ),
    );
    await show(200);
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(node.hasPrimaryFocus, true);
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(offsetOf(tester), 48);
    await tester.pressKey(LogicalKeyboardKey.pageDown);
    expect(offsetOf(tester), 48 + 160);
    await tester.pressKey(LogicalKeyboardKey.end);
    expect(offsetOf(tester), 600);
    await tester.pressKey(LogicalKeyboardKey.home);
    expect(offsetOf(tester), 0);
    // There is nothing to scroll any more.
    await show(800);
    await tester.pumpAndSettle();
    expect(node.hasFocus, false);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(node.hasFocus, false);
  });

  testWidgets('Its line is only there while it has the focus itself', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          height: 200,
          child: StyledScrollArea(
            child: Column(
              children: [
                StyledButton(onPressed: () {}, child: const Text('Save')),
                items(20),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    bool hasLine() => tester
        .widgetList<StyledContainer>(
          find.descendant(of: area, matching: find.byType(StyledContainer)),
        )
        .any((box) => box.style.side != null && box.style.color == null);
    expect(hasLine(), false);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(hasLine(), true);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.heard('Save'), isSemantics(isFocused: true));
    expect(hasLine(), false);
  });

  testWidgets('It can have the focus at the start', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        SizedBox(
          height: 200,
          child: StyledScrollArea(
            focusNode: node,
            autofocus: true,
            child: items(20),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, true);
  });

  testWidgets('It goes to the side, from where people start to read', (
    tester,
  ) async {
    Future<void> show(TextDirection direction) => tester.pumpWidget(
      app(
        direction: direction,
        SizedBox(
          width: 200,
          child: StyledScrollArea(
            axis: Axis.horizontal,
            thumbVisibility: true,
            child: items(20, axis: Axis.horizontal),
          ),
        ),
      ),
    );
    await show(TextDirection.ltr);
    await tester.pumpAndSettle();
    expect(tester.getSize(area), const Size(200, 40 + 12));
    expect(thumb(tester).left, 0);
    expect(thumb(tester).bottom, 40 + 12);
    expect(tester.lookIn(area, 1).height, 6);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(offsetOf(tester), 48);
    expect(thumb(tester).left, moreOrLessEquals(48 / 1200 * 200));

    await show(TextDirection.rtl);
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.home);
    expect(thumb(tester).right, moreOrLessEquals(200));
    await tester.pressKey(LogicalKeyboardKey.arrowLeft);
    expect(offsetOf(tester), 48);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    final start = tester.getTopLeft(area) + thumb(tester).center;
    await mouse.moveTo(start);
    await mouse.down(start);
    await mouse.moveBy(const Offset(-2, 0));
    await mouse.moveBy(const Offset(-10, 0));
    await tester.pumpAndSettle();
    expect(offsetOf(tester), moreOrLessEquals(48 + 60));
    await mouse.up();
  });

  testWidgets('A long list only builds what somebody sees', (tester) async {
    final built = <int>{};
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Future<void> show({required bool isReversed}) => tester.pumpWidget(
      app(
        SizedBox(
          width: 100,
          height: 200,
          child: StyledScrollArea.builder(
            controller: controller,
            thumbVisibility: true,
            builder: (context, controller) => ListView.builder(
              controller: controller,
              reverse: isReversed,
              itemExtent: 40,
              itemCount: 1000,
              itemBuilder: (context, index) {
                built.add(index);
                return Text('$index');
              },
            ),
          ),
        ),
      ),
    );
    await show(isReversed: false);
    await tester.pumpAndSettle();
    expect(built, hasLength(lessThan(20)));
    expect(tester.getSize(find.byType(ListView)).width, 100 - 12);
    expect(thumb(tester).top, 0);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('999'), findsOne);
    expect(thumb(tester).bottom, 200);
    // This one starts at the bottom, like a chat.
    controller.jumpTo(0);
    await show(isReversed: true);
    await tester.pumpAndSettle();
    expect(thumb(tester).bottom, 200);
  });

  testWidgets('A screen reader hears its name, and what is in it', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          height: 100,
          child: StyledScrollArea(
            semanticLabel: 'Stops',
            thumbVisibility: true,
            child: items(5),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.heard('Stops'), isSemantics(isFocusable: true));
    expect(tester.heard('0'), isSemantics(label: '0'));
    expect(
      find.semantics.scrollable(),
      findsOne,
      reason: 'The scrollbar is only for a mouse',
    );
  });

  testWidgets('What is in it stays the same when it starts to scroll', (
    tester,
  ) async {
    Future<void> show(double height) => tester.pumpWidget(
      app(
        SizedBox(
          height: height,
          child: StyledScrollArea(
            child: Keeper(
              0,
              builder: (value, onChanged) => GestureDetector(
                onTap: () => onChanged(value + 1),
                child: SizedBox(height: 300, child: Text('$value taps')),
              ),
            ),
          ),
        ),
      ),
    );
    await show(400);
    await tester.tap(find.text('0 taps'));
    await tester.pumpAndSettle();
    await show(200);
    await tester.pumpAndSettle();
    expect(find.text('1 taps'), findsOne);
  });

  testWidgets('It gets another controller', (tester) async {
    final one = ScrollController(), other = ScrollController();
    addTearDown(one.dispose);
    addTearDown(other.dispose);
    Future<void> show(ScrollController? controller) => tester.pumpWidget(
      app(
        SizedBox(
          height: 200,
          child: StyledScrollArea(controller: controller, child: items(20)),
        ),
      ),
    );
    await show(one);
    one.jumpTo(100);
    await tester.pumpAndSettle();
    await show(other);
    await tester.pumpAndSettle();
    expect(one.hasClients, false);
    other.jumpTo(80);
    await show(null);
    await tester.pumpAndSettle();
    expect(offsetOf(tester), 80, reason: 'it stays where it is');
  });

  testWidgets('Its styles say how the scrollbar looks', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          height: 200,
          child: StyledScrollArea(
            thumbVisibility: true,
            scrollbarStyle: const Style(width: 20, color: green),
            thumbStyle: const Style(color: red, hovered: Style(width: 16)),
            child: items(20),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(area).width, 60 + 20);
    expect(tester.lookIn(area).color, green);
    expect(tester.lookIn(area, 1).color, red);
    expect(tester.lookIn(area, 1).width, 6);
    final mouse = await tester.hover(area);
    await mouse.moveTo(tester.getTopRight(area) + const Offset(-5, 10));
    await tester.pumpAndSettle();
    expect(tester.lookIn(area, 1).width, 16);
  });
}
