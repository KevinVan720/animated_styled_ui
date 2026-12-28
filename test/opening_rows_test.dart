@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';

/// An order: a number, a name, and what somebody has written about it.
typedef _Order = (int id, String name, String? note);

/// Rows of a data table with something inside.
void main() {
  setUpAll(loadFonts);

  const orders = <_Order>[
    (1, 'Paper', 'Two boxes came late.'),
    (2, 'Ink', null),
    (3, 'Posters', 'They are folded once.'),
  ];
  final table = find.byType(StyledDataTable<_Order>);
  final arrow = find.byType(InnerButton);

  Widget show({
    List<_Order> rows = orders,
    bool canOpen = true,
    bool canSelect = false,
    ValueChanged<_Order>? onRowPressed,
    Widget Function(String note)? detailOf,
    int? pageSize,
    double width = 340,
    double? columnWidth,
    Style? rowStyle,
    TextDirection direction = TextDirection.ltr,
    bool isDark = false,
  }) => filmed(
    app(
      direction: direction,
      isDark: isDark,
      fontFamily: 'Roboto',
      SizedBox(
        width: width,
        child: Keeper<Set<Object>>(
          const {},
          builder: (selected, onChanged) => StyledDataTable<_Order>(
            rows: rows,
            rowId: (order) => order.$1,
            selected: canSelect ? selected : null,
            onSelectedChanged: canSelect ? onChanged : null,
            onRowPressed: onRowPressed,
            pageSize: pageSize,
            rowStyle: rowStyle,
            detailBuilder: !canOpen
                ? null
                : (context, order) => switch (order.$3) {
                    final note? => detailOf?.call(note) ?? Text(note),
                    null => null,
                  },
            columns: [
              StyledDataColumn(
                label: 'Name',
                width: columnWidth,
                textOf: (order) => order.$2,
                sortKey: (order) => order.$2,
              ),
              StyledDataColumn(
                label: 'Number',
                width: columnWidth,
                isNumeric: true,
                textOf: (order) => '${order.$1}',
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, Widget app) async {
    tester.resize(const Size(420, 420));
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  /// Whether somebody can see a text.
  bool isThere(WidgetTester tester, String text) =>
      tester.any(find.text(text).hitTestable());

  for (final direction in TextDirection.values) {
    testWidgets('A tap opens it below the row, ${direction.name}', (
      tester,
    ) async {
      await pump(tester, show(direction: direction));
      final isRtl = direction == TextDirection.rtl;
      final before = tester.getRect(table);

      /// How far a text is below the top of the table.
      double topOf(String text) =>
          tester.getRect(find.text(text)).top - tester.getRect(table).top;

      final [ink, posters] = [topOf('Ink'), topOf('Posters')];
      expect(isThere(tester, 'Two boxes came late.'), isFalse);
      // Only the rows with something inside have an arrow.
      expect(arrow, findsNWidgets(2));
      final glyph = tester.getRect(
        find.descendant(of: arrow.first, matching: find.byType(StyledGlyph)),
      );
      expect(
        isRtl ? before.right - glyph.right : glyph.left - before.left,
        inInclusiveRange(8, 20),
      );

      final opening = await film(tester, () => tester.tap(find.text('Paper')));
      expectSmooth(opening, 'It opens');
      expect(opening.jump, lessThan(4));
      await tester.pumpAndSettle();
      final paper = tester.getRect(find.text('Paper'));
      final note = tester.getRect(find.text('Two boxes came late.'));
      expect(note.top, greaterThan(paper.bottom));
      // It starts where the names do.
      expect(
        isRtl ? note.right : note.left,
        moreOrLessEquals(isRtl ? paper.right : paper.left, epsilon: 0.6),
      );
      expect(tester.getRect(find.text('Ink')).top, greaterThan(note.bottom));
      final by = topOf('Ink') - ink;
      expect(topOf('Posters') - posters, by);
      expect(tester.getRect(table).height, before.height + by);

      final closing = await film(tester, () => tester.tap(find.text('Paper')));
      expectSmooth(closing, 'It closes');
      await tester.pumpAndSettle();
      expect(tester.getRect(table), before);
      expect(isThere(tester, 'Two boxes came late.'), isFalse);
      // There is nothing in this one.
      await tester.tap(find.text('Ink'));
      await tester.pumpAndSettle();
      expect(tester.getRect(table), before);
    });

    testWidgets('The arrow keys open and close it, ${direction.name}', (
      tester,
    ) async {
      final [opens, closes] = direction == TextDirection.ltr
          ? [LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft]
          : [LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight];
      for (final canSelect in [false, true]) {
        await pump(tester, show(canSelect: canSelect, direction: direction));
        // The names of the columns come first.
        final paper = tester.getCenter(find.text('Paper'));
        for (var i = 0; i < 6; i++) {
          await tester.pressKey(LogicalKeyboardKey.tab);
          final focus = FocusManager.instance.primaryFocus!;
          if (focus.rect.contains(paper)) break;
        }
        await tester.pressKey(closes);
        expect(isThere(tester, 'Two boxes came late.'), isFalse);
        await tester.pressKey(opens);
        expect(isThere(tester, 'Two boxes came late.'), isTrue);
        await tester.pressKey(opens);
        expect(isThere(tester, 'Two boxes came late.'), isTrue);
        // The next row has nothing inside, and the one after that does.
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        await tester.pressKey(opens);
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        await tester.pressKey(opens);
        expect(isThere(tester, 'They are folded once.'), isTrue);
        await tester.pressKey(closes);
        expect(isThere(tester, 'They are folded once.'), isFalse);
        expect(isThere(tester, 'Two boxes came late.'), isTrue);
        await tester.pressKey(LogicalKeyboardKey.home);
        await tester.pressKey(closes);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('The arrow opens it if the row does something else', (
    tester,
  ) async {
    final pressed = <int>[];
    await pump(
      tester,
      show(canSelect: true, onRowPressed: (order) => pressed.add(order.$1)),
    );
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    expect(pressed, [1]);
    expect(isThere(tester, 'Two boxes came late.'), isFalse);
    final size = tester.getSize(arrow.first);
    expect(size.shortestSide, greaterThanOrEqualTo(24));
    await tester.tap(arrow.first);
    await tester.pumpAndSettle();
    expect(pressed, [1]);
    expect(isThere(tester, 'Two boxes came late.'), isTrue);
    expect(tester.kept<Set<Object>>(), isEmpty);
    // A tap on what is inside doesn't press the row.
    await tester.tap(find.text('Two boxes came late.'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(pressed, [1]);
    expect(isThere(tester, 'Two boxes came late.'), isTrue);
  });

  testWidgets('It stays open on another page, and in another order', (
    tester,
  ) async {
    await pump(tester, show(pageSize: 2));
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StyledIconButton).last);
    await tester.pumpAndSettle();
    expect(find.text('Posters'), findsOne);
    expect(isThere(tester, 'Two boxes came late.'), isFalse);
    await tester.tap(find.byType(StyledIconButton).first);
    await tester.pumpAndSettle();
    expect(isThere(tester, 'Two boxes came late.'), isTrue);

    await pump(tester, show());
    expect(isThere(tester, 'Two boxes came late.'), isTrue);
    final change = await film(tester, () => tester.tap(find.text('Name')));
    expectSmooth(change, 'The new order');
    await tester.pumpAndSettle();
    final [ink, paper, note, posters] = [
      for (final text in ['Ink', 'Paper', 'Two boxes came late.', 'Posters'])
        tester.getRect(find.text(text)),
    ];
    expect(ink.bottom, lessThan(paper.top));
    expect(paper.bottom, lessThan(note.top));
    expect(note.bottom, lessThan(posters.top));
  });

  testWidgets('Nothing jumps when a row has something inside, or not', (
    tester,
  ) async {
    const some = <_Order>[(1, 'Paper', 'Late'), (2, 'Ink', null)];
    const none = <_Order>[(1, 'Paper', null), (2, 'Ink', null)];
    await pump(tester, show(rows: some));
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    final open = tester.getSize(table).height;
    for (final (rows, what) in [(none, 'It goes'), (some, 'It comes')]) {
      final change = await film(
        tester,
        () => tester.pumpWidget(show(rows: rows)),
      );
      expectSmooth(change, what);
      expect(change.jump, lessThan(4), reason: what);
      await tester.pumpAndSettle();
      final isOpen = rows == some;
      expect(arrow, isOpen ? findsOne : findsNothing);
      expect(isThere(tester, 'Late'), isOpen);
      expect(tester.getSize(table).height, isOpen ? open : lessThan(open - 20));
    }
  });

  testWidgets('The cells make space for the arrows, and take it back', (
    tester,
  ) async {
    await pump(tester, show(canOpen: false));
    double left() => tester.getRect(find.text('Paper')).left;
    final before = left();
    for (final canOpen in [true, false]) {
      final change = await film(
        tester,
        () => tester.pumpWidget(show(canOpen: canOpen)),
      );
      expectSmooth(change, 'canOpen: $canOpen');
      await tester.pumpAndSettle();
      expect(left(), canOpen ? greaterThan(before + 20) : before);
    }
  });

  testWidgets('All rows are as high, also those without an arrow', (
    tester,
  ) async {
    for (final space in [0.0, 6.0, 20.0]) {
      await pump(
        tester,
        show(
          rowStyle: Style(padding: EdgeInsets.all(space)),
          rows: const [
            (1, 'Paper', 'Late'),
            (2, 'Ink', null),
            (3, 'Map', null),
          ],
        ),
      );
      final [paper, ink, map] = [
        for (final name in ['Paper', 'Ink', 'Map'])
          tester.getCenter(find.text(name)).dy,
      ];
      expect(ink - paper, map - ink, reason: '$space');
    }
  });

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('It closes evenly after a tap, ${kind.name}', (tester) async {
      await pump(
        tester,
        show(rows: [(1, 'Paper', 'They came late. ' * 24), (2, 'Ink', null)]),
      );
      final pointer = await tester.createGesture(kind: kind);
      Offset paper() => tester.getCenter(find.text('Paper'));
      if (kind == PointerDeviceKind.mouse) {
        await pointer.addPointer(location: paper());
        addTearDown(pointer.removePointer);
        await tester.pumpAndSettle();
      }
      Future<void> tap() async {
        await pointer.down(paper());
        await tester.pump(const Duration(milliseconds: 60));
        await pointer.up();
      }

      await tap();
      await tester.pumpAndSettle();
      await tap();
      // The row also gets the color of a row that nobody presses any more.
      final heights = <double>[];
      for (var frame = 0; frame < 30; frame++) {
        heights.add(tester.getSize(table).height);
        await tester.pump(const Duration(milliseconds: 16));
      }
      final steps = [
        for (var i = 1; i < heights.length; i++) heights[i - 1] - heights[i],
      ];
      // It gets faster, and then slower, without any stop between.
      for (var i = 2; i < 14; i++) {
        expect(
          steps[i],
          greaterThan(0.4 * min(steps[i - 1], steps[i + 1])),
          reason: '${steps.map((step) => step.round()).toList()}',
        );
      }
      await tester.pumpAndSettle();
      expect(heights.first - tester.getSize(table).height, greaterThan(100));
    });
  }

  testWidgets('What is inside keeps its state, and can be used', (
    tester,
  ) async {
    await pump(
      tester,
      show(detailOf: (note) => StyledTextField(hintText: note)),
    );
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    final field = find.byType(EditableText).hitTestable();
    await tester.enterText(field, 'Hello');
    await tester.tap(find.text('Posters'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOne);
    // The focus goes back to the row if its field closes.
    await tester.tap(find.text('Hello'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    expect(isThere(tester, 'Hello'), isFalse);
    expect(
      FocusManager.instance.primaryFocus!.context!
          .findAncestorWidgetOfExactType<EditableText>(),
      isNull,
    );
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    expect(isThere(tester, 'Hello'), isTrue);
  });

  testWidgets('It stays in view while the columns move to the side', (
    tester,
  ) async {
    const long = 'Two boxes came late, and the rest should be there on Friday.';
    await pump(
      tester,
      show(
        width: 260,
        columnWidth: 220,
        rows: const [(1, 'Paper', long), (2, 'Ink', null)],
      ),
    );
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    final box = tester.getRect(table);
    void expectInView() {
      final note = tester.getRect(find.text(long));
      expect(note.left, greaterThanOrEqualTo(box.left));
      expect(note.right, lessThanOrEqualTo(box.right));
    }

    expectInView();
    final before = tester.getRect(find.text('Ink'));
    await tester.drag(find.text('Ink'), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Ink')).left, lessThan(before.left - 100));
    expectInView();
  });

  testWidgets('A screen reader hears whether it is open', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, show());
    final row = RegExp('Paper');
    SemanticsNode rowNode() => tester.heard(row);
    expect(rowNode(), isSemantics(isExpanded: false, hasExpandedState: true));
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    expect(rowNode(), isSemantics(isExpanded: true, hasExpandedState: true));
    expect(find.semantics.byLabel('Two boxes came late.'), findsOne);
    // There is nothing to open in this one.
    expect(
      tester.heard(RegExp('Ink')),
      isNot(isSemantics(hasExpandedState: true)),
    );
    semantics.dispose();
  });

  testWidgets('The look of a row is around all of it', (tester) async {
    await pump(
      tester,
      show(
        rowStyle: const Style(
          color: yellow,
          margin: EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(),
        ),
      ),
    );
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    final paper = tester.getRect(find.text('Paper'));
    final note = tester.getRect(find.text('Two boxes came late.'));
    for (final place in [
      paper.centerRight + const Offset(20, 0),
      Offset(note.right + 6, note.center.dy),
      Offset(note.right + 6, (paper.bottom + note.top) / 2),
    ]) {
      expect(await colorAt(tester, place), yellow);
    }
  });
}
