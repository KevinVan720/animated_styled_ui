import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  /// What has been used.
  final log = <String>[];
  setUp(log.clear);

  StyledIconButton tool(String name, {Key? key, bool isEnabled = true}) =>
      StyledIconButton(
        key: key,
        onPressed: isEnabled ? () => log.add(name) : null,
        semanticLabel: name,
        showTooltip: false,
        icon: const StyledGlyph(RawGlyph.add),
      );

  Finder iconButton(String name) => find.byWidgetPredicate(
    (widget) => widget is StyledIconButton && widget.semanticLabel == name,
  );
  final toolbar = find.byType(StyledToolbar);
  Finder box() =>
      find.descendant(of: toolbar, matching: find.byType(Part)).first;

  /// Presses these [keys], and enter after each one. Returns what that did.
  Future<List<String>> use(
    WidgetTester tester,
    List<LogicalKeyboardKey> keys,
  ) async {
    log.clear();
    for (final key in keys) {
      await tester.pressKey(key);
      await tester.pressKey(LogicalKeyboardKey.enter);
    }
    return [...log];
  }

  const LogicalKeyboardKey tab = LogicalKeyboardKey.tab,
      right = LogicalKeyboardKey.arrowRight,
      left = LogicalKeyboardKey.arrowLeft,
      down = LogicalKeyboardKey.arrowDown,
      up = LogicalKeyboardKey.arrowUp,
      home = LogicalKeyboardKey.home,
      end = LogicalKeyboardKey.end;

  group('The keyboard', () {
    Widget page({
      TextDirection direction = TextDirection.ltr,
      Axis axis = Axis.horizontal,
    }) => app(
      direction: direction,
      Column(
        children: [
          StyledButton(
            onPressed: () => log.add('before'),
            child: const Text('Before'),
          ),
          StyledToolbar(
            direction: axis,
            children: [
              tool('a'),
              tool('off', isEnabled: false),
              tool('b'),
              tool('c'),
            ],
          ),
          StyledButton(
            onPressed: () => log.add('after'),
            child: const Text('After'),
          ),
        ],
      ),
    );

    testWidgets('stops once, and the arrow keys go through it', (tester) async {
      await tester.pumpWidget(page());
      expect(await use(tester, [tab, tab, right, right]), [
        'before',
        'a',
        'b',
        'c',
      ]);
      // It goes on at the other end.
      expect(await use(tester, [right, left, left]), ['a', 'c', 'b']);
      expect(await use(tester, [home, end, left]), ['a', 'c', 'b']);
      // Next time, it starts where it was.
      expect(await use(tester, [tab]), ['after']);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(await use(tester, [right]), ['c']);
    });

    testWidgets('goes the other way from right to left', (tester) async {
      await tester.pumpWidget(page(direction: TextDirection.rtl));
      expect(await use(tester, [tab, tab, left, left]), [
        'before',
        'a',
        'b',
        'c',
      ]);
      expect(
        tester.getCenter(iconButton('a')).dx,
        greaterThan(tester.getCenter(iconButton('b')).dx),
      );
    });

    testWidgets('goes up and down in a column', (tester) async {
      await tester.pumpWidget(page(axis: Axis.vertical));
      expect(await use(tester, [tab, tab, down, down, down, up]), [
        'before',
        'a',
        'b',
        'c',
        'a',
        'c',
      ]);
      expect(
        tester.getCenter(iconButton('a')).dy,
        lessThan(tester.getCenter(iconButton('b')).dy),
      );
    });

    testWidgets('goes through everything that can be in there', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper(
            const <String>{},
            builder: (values, onChanged) => StyledToolbar(
              children: [
                tool('first'),
                StyledToggleGroup(
                  options: const {'bold': Text('B'), 'italic': Text('I')},
                  values: values,
                  onChanged: onChanged,
                ),
                StyledButtonGroup(
                  items: [
                    for (final name in ['in', 'out'])
                      StyledButtonGroupItem(
                        label: name,
                        onPressed: () => log.add(name),
                      ),
                  ],
                ),
                StyledSplitButton(
                  onPressed: () => log.add('save'),
                  items: [
                    StyledMenuItem(
                      label: 'Save as',
                      onPressed: () => log.add('save as'),
                    ),
                  ],
                  child: const Text('Save'),
                ),
                StyledMenuButton.icon(
                  semanticLabel: 'More',
                  items: [
                    StyledMenuItem(
                      label: 'Print',
                      onPressed: () => log.add('print'),
                    ),
                  ],
                ),
                const SizedBox(width: 90, child: StyledTextField()),
                tool('last'),
              ],
            ),
          ),
        ),
      );
      Set<String> values() => tester.kept();
      expect(await use(tester, [tab, right]), ['first']);
      expect(values(), {'bold'});
      await use(tester, [right]);
      expect(values(), {'bold', 'italic'});
      expect(await use(tester, [right, right, right]), ['in', 'out', 'save']);

      // The arrow and the menu button open something, and then the focus is
      // back in the toolbar.
      await tester.pressKey(right);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Save as'), findsOne);
      expect(await use(tester, [LogicalKeyboardKey.enter]), ['save as']);
      if (find.text('Save as').evaluate().isNotEmpty) {
        await tester.pressKey(LogicalKeyboardKey.escape);
      }
      await tester.pressKey(right);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Print'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('Print'), findsNothing);

      // In a text field, the arrow keys belong to the text.
      await tester.pressKey(right);
      tester.testTextInput.enterText('ab');
      await tester.pumpAndSettle();
      await tester.pressKey(right);
      await tester.pressKey(left);
      expect(await use(tester, [right]), isEmpty);
      expect(find.text('ab'), findsOne);
    });
  });

  testWidgets('A screen reader hears a group with a name', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        StyledToolbar(
          semanticLabel: 'Format',
          children: [tool('Undo'), tool('Redo', isEnabled: false)],
        ),
      ),
    );
    final group = find.semantics.byLabel('Format');
    expect(group, findsOne);
    expect(
      find.semantics.descendant(
        of: group,
        matching: find.semantics.byLabel('Undo'),
      ),
      findsOne,
    );
    expect(tester.heard('Redo'), isSemantics(isButton: true, isEnabled: false));
    semantics.dispose();
  });

  testWidgets('It is as large as what is in there', (tester) async {
    Future<Size> sizeOf(
      List<Widget> children, {
      Axis direction = Axis.horizontal,
      Style? style,
    }) async {
      await tester.pumpWidget(
        app(
          StyledToolbar(direction: direction, style: style, children: children),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getSize(box());
    }

    Widget square(double size) => SizedBox.square(dimension: size);
    final children = [square(30), square(50), square(20)];
    // There are 4 pixels around and between them.
    expect(await sizeOf(children), const Size(116, 58));
    expect(
      await sizeOf(children, direction: Axis.vertical),
      const Size(58, 116),
    );
    expect(
      await sizeOf(
        children,
        style: const Style(padding: EdgeInsets.all(10), width: 300),
      ),
      const Size(300, 70),
    );
    expect(
      await sizeOf(children, style: const Style(width: double.infinity)),
      const Size(800, 58),
    );
    expect(tester.getTopLeft(find.byWidget(children.first)).dx, 4);
  });

  testWidgets('A line in it is never longer than the others', (tester) async {
    for (final direction in Axis.values) {
      final across = flipAxis(direction);
      await tester.pumpWidget(
        app(
          StyledToolbar(
            direction: direction,
            children: [
              const SizedBox.square(dimension: 40),
              StyledSeparator(direction: across),
              const SizedBox.square(dimension: 60),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final size = tester.getSize(find.byType(StyledSeparator));
      final (length, width) = direction == Axis.horizontal
          ? (size.height, size.width)
          : (size.width, size.height);
      expect(width, 1);
      expect(length, inInclusiveRange(20, 60));
      expect(
        tester.getSize(box()),
        direction == Axis.horizontal
            ? const Size(117, 68)
            : const Size(68, 117),
      );
    }
  });

  testWidgets('It has the look of its theme', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          toolbar: Style(color: blue, padding: EdgeInsets.all(10)),
        ),
        StyledToolbar(
          style: const Style(padding: EdgeInsets.all(6)),
          children: [tool('a')],
        ),
      ),
    );
    final look = tester.lookIn(toolbar);
    expect((look.color, look.padding), (blue, const EdgeInsets.all(6)));
    // Everything in there can be seen on that.
    final icon = IconTheme.of(tester.element(find.byType(StyledGlyph))).color!;
    expect(contrast(icon, blue), greaterThan(4.5));
  });

  group('If there is too little space, somebody can scroll to the others', () {
    Widget narrow({
      double width = 120,
      Axis direction = Axis.horizontal,
      TextDirection textDirection = TextDirection.ltr,
    }) => app(
      direction: textDirection,
      SizedBox(
        width: direction == Axis.horizontal ? width : null,
        height: direction == Axis.vertical ? width : null,
        child: StyledToolbar(
          direction: direction,
          children: [for (final name in 'abcdefg'.split('')) tool(name)],
        ),
      ),
    );

    testWidgets('with a finger', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(narrow(textDirection: direction));
        await tester.pumpAndSettle();
        expect(tester.getSize(box()).width, 120);
        expect(find.byType(RawScrollbar), findsNothing);
        final area = tester.getRect(box());
        expect(area.overlaps(tester.getRect(iconButton('g'))), isFalse);
        await tester.drag(
          toolbar,
          Offset(direction == TextDirection.ltr ? -400 : 400, 0),
        );
        await tester.pumpAndSettle();
        final last = tester.getRect(iconButton('g'));
        expect(area.expandToInclude(last), area);
        await tester.tap(iconButton('g'));
        expect(log, ['g']);
        log.clear();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('with the arrow keys', (tester) async {
      for (final direction in Axis.values) {
        await tester.pumpWidget(narrow(direction: direction));
        await tester.pumpAndSettle();
        final next = direction == Axis.horizontal ? right : down;
        await tester.pressKey(tab);
        final area = tester.getRect(box());
        for (final name in 'bcdefg'.split('')) {
          expect(await use(tester, [next]), [name]);
          // There is also enough space for the ring around it.
          final tool = tester.getRect(
            find.descendant(of: iconButton(name), matching: find.byType(Part)),
          );
          expect(area.deflate(3.9).expandToInclude(tool), area.deflate(3.9));
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('and nothing is cut off before that', (tester) async {
      await tester.pumpWidget(narrow(width: 500));
      await tester.pumpAndSettle();
      expect(tester.lookIn(toolbar).clipBehavior, isNot(Clip.antiAlias));
      await tester.pumpWidget(narrow());
      await tester.pumpAndSettle();
      expect(tester.lookIn(toolbar).clipBehavior, Clip.antiAlias);
      await tester.pumpWidget(narrow(width: 500));
      await tester.pumpAndSettle();
      expect(tester.lookIn(toolbar).clipBehavior, isNot(Clip.antiAlias));
    });
  });

  group('A button can hold what there is no space for', () {
    const names = ['a', 'b', '', 'c', 'd', 'e'];

    /// Which places the button gets.
    var given = <int>[];

    /// All of them need 5 * 40 + 1 + 5 * 4 = 221 pixels.
    Widget page(
      double space, {
      Axis direction = Axis.horizontal,
      TextDirection textDirection = TextDirection.ltr,
      bool folds = true,
      List<String> names = names,
      double textScale = 1,
      Widget? extra,
    }) => app(
      direction: textDirection,
      textScale: textScale,
      isCentered: false,
      Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: direction == Axis.horizontal
              ? BoxConstraints(maxWidth: space + 8)
              : BoxConstraints(maxHeight: space + 8),
          child: StyledToolbar(
            direction: direction,
            overflowBuilder: folds
                ? (context, hidden) {
                    given = hidden;
                    return StyledMenuButton.icon(
                      semanticLabel: 'More',
                      items: [
                        for (final name in [
                          for (final index in hidden)
                            index < names.length ? names[index] : 'extra',
                        ])
                          StyledMenuItem(
                            label: 'Tool $name',
                            onPressed: () => log.add('menu $name'),
                          ),
                      ],
                    );
                  }
                : null,
            children: [
              for (final name in names)
                if (name.isEmpty)
                  StyledSeparator(direction: flipAxis(direction))
                else
                  tool(name, key: ValueKey(name)),
              ?extra,
            ],
          ),
        ),
      ),
    );

    /// The tools that somebody can tap.
    List<String> shown() => [
      for (final name in ['a', 'b', 'c', 'd', 'e'])
        if (iconButton(name).hitTestable().evaluate().isNotEmpty) name,
    ];
    final more = find.byWidgetPredicate(
      (widget) => widget is StyledMenuButton && widget.semanticLabel == 'More',
    );
    bool isMoreShown() => more.hitTestable().evaluate().isNotEmpty;

    testWidgets('only if there is too little', (tester) async {
      for (final direction in Axis.values) {
        await tester.pumpWidget(page(221, direction: direction));
        await tester.pumpAndSettle();
        expect(shown(), ['a', 'b', 'c', 'd', 'e']);
        expect(isMoreShown(), isFalse);
        expect(given, isEmpty);

        // The button is as large as each of them, so it needs the place of two.
        await tester.pumpWidget(page(220, direction: direction));
        await tester.pumpAndSettle();
        expect(shown(), ['a', 'b', 'c']);
        expect(isMoreShown(), isTrue);
        expect(given, [4, 5]);

        await tester.tap(more);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tool e'));
        await tester.pumpAndSettle();
        expect(log, ['menu e']);
        log.clear();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('and no line is at the end', (tester) async {
      // There would be enough space for the line, but not for the next one.
      await tester.pumpWidget(page(150));
      await tester.pumpAndSettle();
      expect(shown(), ['a', 'b']);
      expect(given, [3, 4, 5]);
      final button = tester.getRect(more), b = tester.getRect(iconButton('b'));
      expect(button.left - b.right, 4);
      expect(tester.getRect(box()).right, button.right + 4);
      // Not even for the first one.
      await tester.pumpWidget(page(60));
      await tester.pumpAndSettle();
      expect(shown(), isEmpty);
      expect(given, [0, 1, 3, 4, 5]);
      expect(isMoreShown(), isTrue);
    });

    testWidgets('from right to left', (tester) async {
      await tester.pumpWidget(page(180, textDirection: TextDirection.rtl));
      await tester.pumpAndSettle();
      expect(shown(), ['a', 'b', 'c']);
      expect(
        tester.getRect(iconButton('c')).left - tester.getRect(more).right,
        4,
      );
      expect(tester.getRect(iconButton('a')).right, 800 - 4);
    });

    testWidgets('while everybody can use the others', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(page(150));
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('a'), findsOne);
      expect(find.semantics.byLabel('d'), findsNothing);
      expect(find.semantics.byLabel('More'), findsOne);
      expect(await use(tester, [tab, right]), ['a', 'b']);
      await tester.pressKey(right);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Tool c'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(await use(tester, [right]), ['a']);

      await tester.pumpWidget(page(300));
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('d'), findsOne);
      expect(find.semantics.byLabel('More'), findsNothing);
      expect(await use(tester, [left]), ['e']);
      semantics.dispose();
    });

    testWidgets('and it gets the focus of what goes in there', (tester) async {
      await tester.pumpWidget(page(300));
      await tester.pumpAndSettle();
      expect(await use(tester, [tab, left]), ['a', 'e']);
      await tester.pumpWidget(page(150));
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Tool e'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);

      // This one stays, and keeps it.
      expect(await use(tester, [left]), ['b']);
      await tester.pumpWidget(page(110));
      await tester.pumpAndSettle();
      expect(shown(), ['a']);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Tool b'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      await tester.pumpWidget(page(300));
      await tester.pumpAndSettle();
      expect(more.hitTestable(), findsNothing);
    });

    testWidgets('and an open menu closes when it is empty', (tester) async {
      await tester.pumpWidget(page(150));
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('Tool c'), findsOne);
      await tester.pumpWidget(page(300));
      await tester.pumpAndSettle();
      expect(find.text('Tool c'), findsNothing);
      expect(shown(), hasLength(5));
    });

    testWidgets('and more of them go in there for large letters', (
      tester,
    ) async {
      final button = StyledButton.plain(
        onPressed: () => log.add('text'),
        child: const Text('Text'),
      );
      await tester.pumpWidget(page(330, extra: button));
      await tester.pumpAndSettle();
      expect(isMoreShown(), isFalse);
      await tester.pumpWidget(page(330, extra: button, textScale: 2));
      await tester.pumpAndSettle();
      expect(isMoreShown(), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('and all of them keep what they know', (tester) async {
      const field = SizedBox(
        key: ValueKey('field'),
        width: 90,
        child: StyledTextField(),
      );
      await tester.pumpWidget(page(600, extra: field));
      await tester.enterText(find.byType(StyledTextField), 'abc');
      await tester.pumpWidget(page(100, extra: field));
      await tester.pumpAndSettle();
      expect(find.byType(EditableText).hitTestable(), findsNothing);
      await tester.pumpWidget(page(600, names: ['x', ...names], extra: field));
      await tester.pumpAndSettle();
      expect(find.text('abc').hitTestable(), findsOne);
    });

    testWidgets('and both are there from the start', (tester) async {
      await tester.pumpWidget(filmed(page(150)));
      final size = tester.getSize(box()), place = tester.getCenter(more);
      await tester.pump();
      expect(shown(), ['a', 'b']);
      expect(isMoreShown(), isTrue);
      final dot = await colorAt(tester, place);
      expect(dot, isNot(await colorAt(tester, place - const Offset(0, 10))));
      await tester.pumpAndSettle();
      expect((tester.getSize(box()), tester.getCenter(more)), (size, place));
      expect(await colorAt(tester, place), dot);
    });

    testWidgets('and they make place for each other', (tester) async {
      await tester.pumpWidget(page(300));
      await tester.pumpAndSettle();
      expect(tester.getSize(box()).width, 229);
      final widths = <double>[];
      final places = <double>[];
      Future<void> change(double space) async {
        await tester.pumpWidget(page(space));
        widths.clear();
        places.clear();
        while (tester.binding.hasScheduledFrame) {
          await tester.pump(const Duration(milliseconds: 4));
          widths.add(tester.getSize(box()).width);
          places.add(tester.getTopLeft(more).dx);
        }
      }

      await change(200);
      expect(shown(), ['a', 'b', 'c']);
      expect(widths, hasLength(greaterThan(20)));
      expect(widths.last, moreOrLessEquals(185, epsilon: 0.1));
      for (final numbers in [widths, places]) {
        for (final (index, number) in numbers.skip(1).indexed) {
          expect(number, lessThanOrEqualTo(numbers[index] + 0.01));
          expect(number, greaterThan(numbers[index] - 12));
        }
      }
      await change(300);
      expect(shown(), hasLength(5));
      expect(widths, hasLength(greaterThan(20)));
      expect(widths.last, moreOrLessEquals(229, epsilon: 0.1));

      // Whoever wants less motion sees them there at once.
      tester.wantLessMotion();
      await tester.pumpWidget(page(200));
      await tester.pump();
      await tester.pump();
      expect(tester.getSize(box()).width, 185);
      expect(shown(), ['a', 'b', 'c']);
    });
  });

  group('One that comes and goes', () {
    Widget page({
      bool hasNew = false,
      TextDirection direction = TextDirection.ltr,
      Axis axis = Axis.horizontal,
      Widget? what,
    }) => filmed(
      app(
        direction: direction,
        StyledToolbar(
          direction: axis,
          children: [
            tool('a'),
            tool('b'),
            if (hasNew) what ?? tool('new', key: const ValueKey('new')),
            tool('c'),
            const SizedBox(width: 90, child: StyledTextField()),
          ],
        ),
      ),
    );

    testWidgets('makes space for itself', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(page(direction: direction));
        await tester.enterText(find.byType(StyledTextField), 'abc');
        await tester.pumpAndSettle();
        final before = tester.getSize(box()).width;
        for (final hasNew in [true, false]) {
          final widths = [tester.getSize(box()).width];
          await tester.pumpWidget(page(hasNew: hasNew, direction: direction));
          while (tester.binding.hasScheduledFrame) {
            await tester.pump(const Duration(milliseconds: 4));
            widths.add(tester.getSize(box()).width);
          }
          for (final (index, width) in widths.skip(1).indexed) {
            expect((width - widths[index]).abs(), lessThan(4));
          }
          expect(widths.last, before + (hasNew ? 44 : 0));
        }
        // The others are still the same ones.
        expect(find.text('abc'), findsOne);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('can also be a line, which is never longer than the others', (
      tester,
    ) async {
      for (final axis in Axis.values) {
        Widget here({required bool hasNew}) => page(
          hasNew: hasNew,
          axis: axis,
          what: StyledSeparator(
            key: const ValueKey('line'),
            direction: flipAxis(axis),
          ),
        );
        double across() => switch (axis) {
          Axis.horizontal => tester.getSize(box()).height,
          Axis.vertical => tester.getSize(box()).width,
        };
        await tester.pumpWidget(here(hasNew: false));
        await tester.pumpAndSettle();
        final before = across();
        for (final hasNew in [true, false]) {
          await tester.pumpWidget(here(hasNew: hasNew));
          while (tester.binding.hasScheduledFrame) {
            await tester.pump(const Duration(milliseconds: 20));
            expect(across(), moreOrLessEquals(before, epsilon: 0.1));
          }
          expect(
            find.byType(StyledSeparator),
            hasNew ? findsOne : findsNothing,
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('leaves the keyboard in the toolbar', (tester) async {
      await tester.pumpWidget(page(hasNew: true));
      expect(await use(tester, [tab, right, right]), ['a', 'b', 'new']);
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(iconButton('new'), findsNothing);
      final used = await use(tester, [right]);
      expect(['a', 'b', 'c'], contains(used.single));
    });
  });
}
