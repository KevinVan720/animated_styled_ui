import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final bar = find.byType(StyledPagination);

  Widget view({
    int first = 0,
    int pageCount = 12,
    double width = 700,
    bool isEnabled = true,
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    String? label,
  }) => app(
    direction: direction,
    disableAnimations: disableAnimations,
    SizedBox(
      width: width,
      child: Center(
        child: Keeper(
          first,
          builder: (value, onChanged) => StyledPagination(
            page: value,
            pageCount: pageCount,
            onPageChanged: isEnabled ? onChanged : null,
            buttonStyle: const Style(selected: Style(color: green)),
            semanticLabel: label,
          ),
        ),
      ),
    ),
  );

  /// The box behind the current page.
  Rect indicator(WidgetTester tester) => tester.getRect(
    find.byWidgetPredicate(
      (widget) => widget is StyledContainer && widget.style.color == green,
    ),
  );

  /// All numbers from left to right, with a point for a gap.
  String numbers(WidgetTester tester) {
    final texts = [
      for (final text in tester.widgetList<Text>(
        find.descendant(of: bar, matching: find.byType(Text)),
      ))
        (tester.getCenter(find.text(text.data!)).dx, text.data!),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return texts.map((text) => text.$2).join(' ');
  }

  testWidgets('Every page can be tapped', (tester) async {
    await tester.pumpWidget(view(pageCount: 5));
    await tester.pumpAndSettle();
    expect(numbers(tester), '1 2 3 4 5');
    for (final number in ['3', '5', '1']) {
      await tester.tap(find.text(number));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), int.parse(number) - 1);
      expect(indicator(tester).center, tester.getCenter(find.text(number)));
    }
    await tester.tap(find.text('1'));
    expect(tester.kept<int>(), 0);
  });

  testWidgets('There are only some of many pages', (tester) async {
    await tester.pumpWidget(view());
    final state = tester.state<KeeperState<int>>(find.byType(Keeper<int>));
    await tester.pumpAndSettle();
    final box = tester.getRect(bar);
    for (final (page, expected) in [
      (0, '1 2 3 4 5 12'),
      (3, '1 2 3 4 5 12'),
      (4, '1 4 5 6 12'),
      (6, '1 6 7 8 12'),
      (8, '1 8 9 10 11 12'),
      (11, '1 8 9 10 11 12'),
    ]) {
      state.set(page);
      await tester.pumpAndSettle();
      expect(numbers(tester), expected, reason: 'page $page');
      expect(
        indicator(tester).center,
        tester.getCenter(find.text('${page + 1}')),
      );
      // So a finger can stay on an arrow.
      expect(tester.getRect(bar), box);
    }
  });

  testWidgets('The less space there is, the fewer pages there are', (
    tester,
  ) async {
    for (final (width, expected) in [
      (360.0, '1 5 6 7 12'),
      (359.0, '1 6 12'),
      (280.0, '1 6 12'),
      (279.0, '6 of 12'),
      (180.0, '6 of 12'),
    ]) {
      await tester.pumpWidget(view(first: 5, width: width));
      await tester.pumpAndSettle();
      expect(numbers(tester), expected, reason: '$width');
      expect(tester.takeException(), isNull);
      expect(tester.getSize(bar).width, lessThanOrEqualTo(width));
    }
    await tester.tap(find.bySemanticsLabel('Next page'));
    await tester.pumpAndSettle();
    expect(find.text('7 of 12'), findsOneWidget);
  });

  testWidgets('The arrows go to the page before and after', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(view(pageCount: 3, direction: direction));
      await tester.pumpAndSettle();
      final [next, previous] = [
        for (final label in ['Next page', 'Previous page'])
          tester.getCenter(find.bySemanticsLabel(label)),
      ];
      expect(next.dx > previous.dx, direction == TextDirection.ltr);
      for (final (place, page) in [
        (previous, 0),
        (next, 1),
        (next, 2),
        (next, 2),
        (previous, 1),
      ]) {
        await tester.tapAt(place);
        await tester.pumpAndSettle();
        expect(tester.kept<int>(), page);
      }
    }
  });

  testWidgets('An arrow keeps the focus on the last page', (tester) async {
    await tester.pumpWidget(view(first: 1, pageCount: 3));
    await tester.pumpAndSettle();
    bool hasFocus(String label) => Focus.of(
      tester.element(
        find
            .descendant(
              of: find.bySemanticsLabel(label),
              matching: find.byType(StyledContainer),
            )
            .first,
      ),
    ).hasPrimaryFocus;

    // The arrow back is the first one.
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(hasFocus('Previous page'), isTrue);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(tester.kept<int>(), 0);
    expect(hasFocus('Previous page'), isTrue);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(tester.kept<int>(), 0);

    // It is still there, so Tab goes on from it. After that, it is disabled.
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(tester.kept<int>(), 1);
    await tester.tap(find.text('1'));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(hasFocus('Previous page'), isFalse);
  });

  testWidgets('A screen reader knows the pages', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(view(pageCount: 3, label: 'Results'));
    await tester.pumpAndSettle();
    expect(
      tester.heard('Results'),
      isSemantics(role: SemanticsRole.navigation),
    );
    expect(
      tester.heard('1 of 3'),
      isSemantics(isButton: true, isSelected: true, isEnabled: true),
    );
    expect(
      tester.heard('2 of 3'),
      isSemantics(isButton: true, isSelected: false, hasTapAction: true),
    );
    expect(
      tester.heard('Previous page'),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    expect(
      tester.heard('Next page'),
      isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('Without a callback, nobody can use it', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(view(first: 1, isEnabled: false));
    await tester.pumpAndSettle();
    for (final label in ['Next page', 'Previous page', '2 of 12', '3 of 12']) {
      expect(
        tester.heard(label),
        isSemantics(isEnabled: false, isFocusable: false, hasTapAction: false),
      );
    }
    // The box behind the number is as pale as everything else.
    for (final look in tester.looksIn(bar)) {
      expect(look.opacity, 0.4);
    }
    semantics.dispose();
  });

  testWidgets('The box moves to the page, and pages come and go', (
    tester,
  ) async {
    await tester.pumpWidget(view(first: 3));
    await tester.pumpAndSettle();
    final before = indicator(tester);
    final (five, last) = (
      tester.getCenter(find.text('5')).dx,
      tester.getRect(find.text('12')),
    );
    await tester.tap(find.text('5'));
    await tester.pump();
    var place = before.center.dx;
    for (var time = 0; time < 320; time += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      // The box goes to the 5, while that moves to where the box has been.
      final box = indicator(tester);
      expect((box.center.dx - place).abs(), lessThan(10));
      expect(box.size, before.size);
      expect(tester.getRect(find.text('12')).left, closeTo(last.left, 2));
      place = box.center.dx;
    }
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('5')).dx, lessThan(five));
    expect(
      indicator(tester).center,
      offsetMoreOrLessEquals(tester.getCenter(find.text('5'))),
    );
  });

  testWidgets('Without animations, everything is there at once', (
    tester,
  ) async {
    await tester.pumpWidget(view(first: 3, disableAnimations: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.pump();
    expect(numbers(tester), '1 4 5 6 12');
    expect(indicator(tester).center, tester.getCenter(find.text('5')));
  });

  testWidgets('All buttons are as wide as the longest number', (tester) async {
    await tester.pumpWidget(view(first: 1240, pageCount: 1250, width: 800));
    await tester.pumpAndSettle();
    expect(numbers(tester), '1 1,240 1,241 1,242 1,250');
    // A letter is as wide as it is high here.
    expect(indicator(tester).width, 5 * 14 + 2 * 4);
  });

  testWidgets('There can be only one page, or none', (tester) async {
    for (final count in [1, 0]) {
      await tester.pumpWidget(view(pageCount: count));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(numbers(tester), count == 0 ? '' : '1');
    }
  });
}
