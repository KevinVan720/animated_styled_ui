@TestOn('vm')
library;

import 'dart:math' show min;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';

typedef _Jobs = Map<String, List<String>>;

/// Columns with cards.
void main() {
  setUpAll(loadFonts);

  const jobs = {
    'To do': ['Paper', 'Printer', 'Cover'],
    'Doing': ['Photos'],
    'Done': <String>[],
  };

  Finder boxIn(Color color) => find.byWidgetPredicate(
    (widget) => widget is StyledContainer && widget.style.color == color,
  );

  Widget board({
    double columnWidth = 120,
    double height = 300,
    _Jobs jobs = jobs,
    bool canMove = true,
    bool canChange = true,
    Style? columnStyle,
    Style? headerStyle,
    Style? itemStyle,
    Style? slotStyle,
    Widget Function(String name)? labelOf,
    ValueChanged<RawBoardMove<String>>? onMove,
  }) => Keeper<_Jobs>(
    {for (final MapEntry(:key, :value) in jobs.entries) key: value},
    builder: (jobs, onChanged) => SizedBox(
      height: height,
      child: StyledBoard<String>(
        columnWidth: columnWidth,
        columnStyle: columnStyle,
        headerStyle: headerStyle,
        itemStyle: itemStyle,
        slotStyle: slotStyle,
        columns: [
          for (final MapEntry(:key, :value) in jobs.entries)
            RawBoardColumn(
              id: key,
              label: key,
              labelWidget: labelOf?.call(key),
              items: value,
            ),
        ],
        labelOf: (job) => job,
        itemBuilder: (context, job) => Text(job),
        onMove: !canMove
            ? null
            : (move) {
                onMove?.call(move);
                if (!canChange) return;
                final next = {
                  for (final MapEntry(:key, :value) in jobs.entries)
                    key: [...value],
                };
                next[move.from.column]!.removeAt(move.from.index);
                next[move.to.column]!.insert(move.to.index, move.item);
                onChanged(next);
              },
      ),
    ),
  );

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    double width = 480,
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    bool isDark = false,
  }) async {
    tester.resize(Size(width, 340));
    await tester.pumpWidget(
      filmed(
        app(
          child,
          theme: theme,
          direction: direction,
          isDark: isDark,
          fontFamily: 'Roboto',
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The color of a card above its text. If somebody moves it, there can be two
  /// of them. The last one is the one that moves.
  Future<Color> colorOf(WidgetTester tester, String card) => colorAt(
    tester,
    tester.getCenter(find.text(card).last) - const Offset(0, 14),
  );

  /// Takes a card with the mouse.
  Future<TestGesture> take(WidgetTester tester, String card) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text(card)));
    await tester.pumpAndSettle();
    await mouse.down(tester.getCenter(find.text(card)));
    await tester.pump();
    await mouse.moveBy(const Offset(0, 6));
    await tester.pump();
    return mouse;
  }

  for (final direction in TextDirection.values) {
    testWidgets('Somebody can move a card, ${direction.name}', (tester) async {
      final moves = <RawBoardMove<String>>[];
      await show(
        tester,
        board(
          columnStyle: const Style(
            color: paper,
            dragged: Style(color: yellow),
          ),
          itemStyle: const Style(
            color: blue,
            dragged: Style(color: green, scale: 1),
          ),
          slotStyle: const Style(color: red),
          onMove: moves.add,
        ),
        direction: direction,
      );
      final isRtl = direction == TextDirection.rtl;
      final columns = [
        for (final name in jobs.keys) tester.getCenter(find.text(name)).dx,
      ];
      expect(
        columns,
        [...columns]..sort((a, b) => isRtl ? b.compareTo(a) : a.compareTo(b)),
      );
      expect(boxIn(blue), findsNWidgets(4));
      final size = tester.getSize(boxIn(blue).first);

      final mouse = await take(tester, 'Paper');
      await tester.pumpAndSettle();
      // Its place is free, and as large as it was.
      expect(boxIn(red), findsOne);
      expect(tester.getSize(boxIn(red)), size);
      expect(boxIn(yellow), findsOne);
      expect(tester.getRect(boxIn(yellow)).center.dx, closeTo(columns[0], 60));

      await mouse.moveBy(Offset(columns[2] - columns[0], 0));
      await tester.pump();
      await tester.pumpAndSettle();
      // Now it is in the other column.
      expect(tester.getRect(boxIn(yellow)).center.dx, closeTo(columns[2], 60));
      expect(tester.getRect(boxIn(red)).center.dx, closeTo(columns[2], 60));
      expect(moves, isEmpty);
      final change = await film(tester, mouse.up);
      expect(change.jump, lessThan(4));
      await tester.pumpAndSettle();
      expect(moves.single.item, 'Paper');
      expect(tester.kept<_Jobs>(), {
        'To do': ['Printer', 'Cover'],
        'Doing': ['Photos'],
        'Done': ['Paper'],
      });
      expect(boxIn(red), findsNothing);
      expect(boxIn(yellow), findsNothing);
      expect(tester.getSize(boxIn(blue).first), size);
    });
  }

  testWidgets('The card in the hand starts to look like that softly', (
    tester,
  ) async {
    await show(
      tester,
      board(
        itemStyle: const Style(
          color: blue,
          hovered: Style(color: green),
          dragged: Style(color: red, turns: 0.02, scale: 1.1),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Paper')));
    await tester.pumpAndSettle();
    await mouse.down(tester.getCenter(find.text('Paper')));
    await tester.pump();
    final colors = <Color>[];
    Future<void> look() async {
      // The last one is in the hand. Its place in the column is still there.
      final text = tester.getCenter(find.text('Paper').last);
      colors.add(await colorAt(tester, text - const Offset(0, 14)));
    }

    await look();
    await mouse.moveBy(const Offset(6, 0));
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      await look();
    }
    // From the color of a mouse over it to the one in the hand.
    expect(colors.first.g, closeTo(green.g, 0.03));
    expect(colors.last.r, closeTo(red.r, 0.03));
    expect(colors.toSet().length, greaterThan(8));
    for (var i = 1; i < colors.length; i++) {
      expect((colors[i].r - colors[i - 1].r).abs(), lessThan(0.25));
    }
    await mouse.up();
    await tester.pumpAndSettle();
    expect(
      await colorAt(
        tester,
        tester.getCenter(find.text('Paper')) - const Offset(0, 14),
      ),
      isNot(red),
    );
  });

  testWidgets('It goes back if the app does not want it', (tester) async {
    var count = 0;
    await show(tester, board(canChange: false, onMove: (_) => count++));
    final places = {
      for (final job in ['Paper', 'Printer', 'Cover', 'Photos'])
        job: tester.getRect(find.text(job)),
    };
    final mouse = await take(tester, 'Paper');
    await mouse.moveBy(const Offset(160, 40));
    await tester.pumpAndSettle();
    final change = await film(tester, mouse.up);
    expect(change.jump, lessThan(4));
    await tester.pumpAndSettle();
    expect(count, 1);
    for (final MapEntry(:key, :value) in places.entries) {
      expect(tester.getRect(find.text(key)), value);
    }
  });

  testWidgets('With the keys, it looks the same', (tester) async {
    await show(
      tester,
      board(
        itemStyle: const Style(
          color: blue,
          dragged: Style(color: red),
        ),
        columnStyle: const Style(
          color: paper,
          dragged: Style(color: yellow),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(await colorOf(tester, 'Paper'), red);
    expect(boxIn(yellow), findsOne);
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(tester.kept<_Jobs>(), jobs);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(tester.kept<_Jobs>()['To do'], ['Printer', 'Cover']);
    expect(tester.kept<_Jobs>()['Doing'], contains('Paper'));
    expect(await colorOf(tester, 'Paper'), isNot(red));
    expect(boxIn(yellow), findsNothing);
    // The escape key brings it back.
    await tester.pressKey(LogicalKeyboardKey.space);
    await tester.pressKey(LogicalKeyboardKey.arrowLeft);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(tester.kept<_Jobs>()['Doing'], contains('Paper'));
    expect(await colorOf(tester, 'Paper'), isNot(red));
  });

  testWidgets('With the keys, it never looks as if somebody presses it', (
    tester,
  ) async {
    await show(
      tester,
      board(
        itemStyle: const Style(
          color: paper,
          pressed: Style(color: red),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.space);
    for (final key in [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowRight,
    ]) {
      await tester.sendKeyEvent(key);
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(await colorOf(tester, 'Paper'), isSameColorAs(paper));
      }
    }
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(tester.kept<_Jobs>()['Done'], ['Paper']);
  });

  group('A card comes from its hidden look:', () {
    const style = Style(color: blue, hidden: Style(opacity: 0));

    /// How much of a card there is to see at least in the next frames.
    Future<double> least(WidgetTester tester, String card) async {
      var least = 1.0;
      for (var frame = 0; frame < 24; frame++) {
        await tester.pump(
          frame == 0 ? Duration.zero : const Duration(milliseconds: 16),
        );
        final color = await colorOf(tester, card);
        least = min(least, (1 - color.r) / (1 - blue.r));
      }
      return least;
    }

    testWidgets('a new one', (tester) async {
      await show(tester, board(itemStyle: style));
      tester.state<KeeperState<_Jobs>>(find.byType(Keeper<_Jobs>)).set({
        ...jobs,
        'Done': ['Letters'],
      });
      await tester.pump();
      expect(await least(tester, 'Letters'), lessThan(0.2));
      expect(await colorOf(tester, 'Letters'), isSameColorAs(blue));
    });

    testWidgets('not one that the app moves', (tester) async {
      await show(tester, board(itemStyle: style));
      tester.state<KeeperState<_Jobs>>(find.byType(Keeper<_Jobs>)).set({
        'To do': ['Printer', 'Cover'],
        'Doing': ['Photos'],
        'Done': ['Paper'],
      });
      await tester.pump();
      expect(await least(tester, 'Paper'), greaterThan(0.95));
    });

    testWidgets('not the one in the hand', (tester) async {
      await show(tester, board(itemStyle: style));
      final mouse = await take(tester, 'Paper');
      expect(await least(tester, 'Paper'), greaterThan(0.8));
      await mouse.moveBy(const Offset(160, 0));
      expect(await least(tester, 'Paper'), greaterThan(0.8));
      await mouse.up();
      expect(await least(tester, 'Paper'), greaterThan(0.8));
      await tester.pumpAndSettle();
      expect(tester.kept<_Jobs>()['Doing'], contains('Paper'));
    });

    testWidgets('not one that goes to another column with the keys', (
      tester,
    ) async {
      await show(tester, board(itemStyle: style));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(await least(tester, 'Paper'), greaterThan(0.95));
      await tester.pressKey(LogicalKeyboardKey.escape);
    });
  });

  testWidgets('It only answers to a mouse if something happens then', (
    tester,
  ) async {
    const style = Style(
      color: blue,
      hovered: Style(color: green),
    );
    for (final canMove in [false, true]) {
      await show(tester, board(canMove: canMove, itemStyle: style));
      final mouse = await tester.hover(find.text('Paper'));
      expect(
        await colorOf(tester, 'Paper'),
        isSameColorAs(canMove ? green : blue),
      );
      await mouse.removePointer();
    }
  });

  testWidgets('The columns share the space, or scroll to the side', (
    tester,
  ) async {
    const style = Style(color: yellow, margin: EdgeInsets.zero);
    List<double> widths() => [
      for (var i = 0; i < boxIn(yellow).evaluate().length; i++)
        tester.getSize(boxIn(yellow).at(i)).width,
    ];
    // They have enough space, but don't get very wide.
    await show(tester, board(columnStyle: style), width: 420);
    expect(widths(), everyElement(moreOrLessEquals(140)));
    await show(tester, board(columnStyle: style), width: 900);
    expect(widths(), everyElement(moreOrLessEquals(180)));
    // Not enough space.
    await show(tester, board(columnStyle: style), width: 280);
    expect(widths(), everyElement(moreOrLessEquals(120)));
    expect(tester.getRect(find.text('Done')).left, greaterThan(240));
    await tester.drag(find.text('Doing'), const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Done')).right, lessThan(280));
  });

  testWidgets('The spaces change smoothly along with the theme', (
    tester,
  ) async {
    final child = board();
    StyledThemeData theme(double space) => StyledThemeData(
      boardColumn: Style(
        margin: EdgeInsets.symmetric(horizontal: space),
        padding: EdgeInsets.all(space),
      ),
      boardItem: Style(margin: EdgeInsets.symmetric(vertical: space)),
    );
    await show(tester, child, theme: theme(2));
    final before = tester.getRect(find.text('Cover')).top;
    final tops = <double>[before];
    await tester.pumpWidget(
      filmed(app(child, theme: theme(12), fontFamily: 'Roboto')),
    );
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      tops.add(tester.getRect(find.text('Cover')).top);
    }
    await tester.pumpAndSettle();
    final after = tester.getRect(find.text('Cover')).top;
    // Above the first card, there is only the space of the column.
    expect(after - before, 10 + 2 * 20);
    expect(tops.last, closeTo(after, 1));
    for (var i = 1; i < tops.length; i++) {
      expect((tops[i] - tops[i - 1]).abs(), lessThan((after - before) / 4));
    }
  });

  testWidgets('The name of a column is a heading, and counts the cards', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(
      tester,
      board(
        headerStyle: const Style(textStyle: TextStyle(color: red)),
      ),
    );
    expect(
      find.semantics.byPredicate(
        (node) => node.label == 'To do' && node.flagsCollection.isHeader,
      ),
      findsOne,
    );
    expect(tester.textStyleOf('To do').color, red);
    List<int> counts() => [
      for (final counter in tester.widgetList<StyledCounter>(
        find.byType(StyledCounter),
      ))
        counter.value.toInt(),
    ];
    expect(counts(), [3, 1, 0]);
    final mouse = await take(tester, 'Cover');
    await mouse.moveBy(const Offset(160, -60));
    await tester.pumpAndSettle();
    await mouse.up();
    await tester.pumpAndSettle();
    expect(counts(), [2, 2, 0]);
    semantics.dispose();

    // Something else there has to do that itself.
    await show(tester, board(labelOf: (name) => Text('$name!')));
    expect(find.text('To do!'), findsOne);
    expect(find.byType(StyledCounter), findsNothing);
  });

  testWidgets('A screen reader can also move a card', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, board());
    final card = tester.heard(RegExp('Paper'));
    final names = [
      for (final id in card.getSemanticsData().customSemanticsActionIds!)
        CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(names, contains('Move to Done'));
    semantics.dispose();
  });

  testWidgets('A screen reader finds a card where it is', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, board());
    Rect heardAt(String card) {
      SemanticsNode? node = tester.heard(RegExp('^$card'));
      var place = node.rect;
      for (; node != null; node = node.parent) {
        if (node.transform case final transform?) {
          place = MatrixUtils.transformRect(transform, place);
        }
      }
      return place;
    }

    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.space);
    for (final (key, keys) in [
      (LogicalKeyboardKey.arrowDown, 1),
      (LogicalKeyboardKey.arrowUp, 1),
      (LogicalKeyboardKey.arrowRight, 1),
      (LogicalKeyboardKey.space, 0),
    ]) {
      await tester.pressKey(key);
      for (final card in ['Paper', 'Printer']) {
        final text = tester.getRect(find.text(card));
        final place = heardAt(card);
        expect(place.center.dy, closeTo(text.center.dy, 1), reason: '$keys');
        expect(place.left, lessThan(text.left));
        expect(place.right, greaterThan(text.right));
      }
    }
    semantics.dispose();
  });

  testWidgets('A column is there on every page', (tester) async {
    for (final isDark in [false, true]) {
      await show(tester, board(), isDark: isDark);
      final name = tester.getRect(find.text('Doing'));
      final column = await colorAt(tester, name.topLeft - const Offset(6, 4));
      final page = await colorAt(tester, const Offset(2, 2));
      final card = await colorAt(
        tester,
        tester.getCenter(find.text('Photos')) - const Offset(0, 14),
      );
      expect(column, isNot(page));
      expect(contrast(card, column), greaterThan(1.08));
    }
  });
}
