import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/joined.dart';
import 'package:animated_styled_ui/src/line.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';

void main() {
  setUpAll(loadFonts);

  /// What has been tapped.
  final taps = <String>[];
  setUp(taps.clear);

  StyledButtonGroupItem item(String label, {Widget? icon, Style? style}) =>
      StyledButtonGroupItem(
        // This one can't be used.
        onPressed: label.startsWith('-') ? null : () => taps.add(label),
        label: label,
        icon: icon,
        style: style,
      );

  StyledButtonGroup groupOf(
    List<String> labels, {
    Key? key,
    Axis direction = Axis.horizontal,
    Style? style,
    Style? itemStyle,
    Style? separatorStyle,
  }) => StyledButtonGroup(
    key: key,
    direction: direction,
    style: style,
    itemStyle: itemStyle,
    separatorStyle: separatorStyle,
    semanticLabel: 'Zoom',
    items: [for (final label in labels) item(label)],
  );

  /// A group that a test can give other buttons, between two other buttons.
  Widget changing(List<String> labels) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      StyledButton(onPressed: () {}, child: const Text('Before')),
      Keeper(labels, builder: (labels, _) => groupOf(labels)),
      StyledButton(onPressed: () {}, child: const Text('After')),
    ],
  );

  Future<void> change(WidgetTester tester, List<String> labels) async {
    tester
        .state<KeeperState<List<String>>>(find.byType(Keeper<List<String>>))
        .set(labels);
    await tester.pump();
  }

  /// The part of the page that a button takes.
  Rect placeOf(WidgetTester tester, String label) => tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(RawButton)).first,
  );

  /// The text of the button that has the focus.
  String? focused(WidgetTester tester) {
    final node = FocusManager.instance.primaryFocus;
    final button = node?.context?.findAncestorWidgetOfExactType<RawButton>();
    if (button == null) return null;
    return tester
        .widget<Text>(
          find.descendant(
            of: find.byWidget(button),
            matching: find.byType(Text),
          ),
        )
        .data;
  }

  /// What a button looks like. The first one is the box around them.
  List<Style> looks(WidgetTester tester) =>
      tester.looksIn(find.byType(StyledButtonGroup));

  testWidgets('does what each button says', (tester) async {
    await tester.pumpWidget(app(groupOf(['Out', '-Fit', 'In'])));
    await tester.tap(find.text('Out'));
    await tester.tap(find.text('-Fit'));
    await tester.tap(find.text('In'));
    expect(taps, ['Out', 'In']);
  });

  testWidgets('has no line where a tap is lost', (tester) async {
    await tester.pumpWidget(
      app(
        groupOf(
          ['Out', 'In'],
          separatorStyle: const Style(height: 12),
          itemStyle: const Style(margin: EdgeInsets.all(2)),
        ),
      ),
    );
    final out = placeOf(tester, 'Out'), into = placeOf(tester, 'In');
    expect(into.left - out.right, 16);
    // On the line, closer to the first one, and closer to the second one.
    await tester.tapAt(Offset(out.right + 5, out.center.dy));
    await tester.tapAt(Offset(into.left - 5, out.center.dy));
    expect(taps, ['Out', 'In']);
  });

  group('with a keyboard', () {
    testWidgets('it is one stop of the tab key', (tester) async {
      await tester.pumpWidget(app(changing(['Out', '-Fit', 'In'])));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'Out');
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(focused(tester), 'In');
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.home);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(taps, ['In', 'Out']);
      await tester.pressKey(LogicalKeyboardKey.end);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'After');
      // It comes back to the one that was used last.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'In');
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'Before');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    });

    testWidgets('its arrows go where the buttons are', (tester) async {
      Future<void> check(
        Widget child,
        LogicalKeyboardKey there,
        LogicalKeyboardKey back,
      ) async {
        await tester.pumpWidget(child);
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(focused(tester), 'Out');
        await tester.pressKey(there);
        expect(focused(tester), 'In');
        await tester.pressKey(back);
        expect(focused(tester), 'Out');
      }

      await check(
        app(
          key: UniqueKey(),
          direction: TextDirection.rtl,
          groupOf(['Out', 'In']),
        ),
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
      );
      await check(
        app(key: UniqueKey(), groupOf(['Out', 'In'], direction: Axis.vertical)),
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.arrowUp,
      );
    });

    testWidgets('it shows the focus in front of the other buttons', (
      tester,
    ) async {
      await tester.pumpWidget(filmed(app(groupOf(['Out', 'In', 'Fit']))));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      final place = placeOf(tester, 'In');
      expect(await colorAt(tester, place.centerLeft - const Offset(3, 0)), ink);
      expect(
        await colorAt(tester, place.centerRight + const Offset(3, 0)),
        ink,
      );
    });

    testWidgets('goes on from a button that is gone', (tester) async {
      await tester.pumpWidget(app(changing(['Out', 'In', 'Fit'])));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(focused(tester), 'In');
      await change(tester, ['Out', 'Fit']);
      await tester.pumpAndSettle();
      // Whoever still holds the enter key doesn't start something else.
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(taps, isEmpty);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'Fit');
      await change(tester, ['Out']);
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'Out');
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'After');
    });

    testWidgets('goes on from a button that is disabled', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper(
            true,
            builder: (isOn, onChanged) => StyledButtonGroup(
              items: [
                StyledButtonGroupItem(
                  label: 'Undo',
                  onPressed: isOn ? () => onChanged(false) : null,
                ),
                StyledButtonGroupItem(
                  label: 'Redo',
                  onPressed: () => taps.add('Redo'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'Undo');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.kept<bool>(), isFalse);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(taps, isEmpty);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(tester), 'Redo');
    });
  });

  testWidgets('says what it is', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        StyledButtonGroup(
          semanticLabel: 'Zoom',
          items: [
            item('Out'),
            item('-Fit'),
            StyledButtonGroupItem(
              label: 'In',
              semanticLabel: 'Zoom in',
              onPressed: () => taps.add('In'),
            ),
          ],
        ),
      ),
    );
    expect(tester.heard('Zoom'), isSemantics(label: 'Zoom', isButton: false));
    expect(
      tester.heard('Out'),
      isSemantics(
        label: 'Out',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        isFocusable: true,
      ),
    );
    expect(
      tester.heard('-Fit'),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    expect(find.semantics.byLabel('In'), findsNothing);
    tester.semantics.tap(find.semantics.byLabel('Zoom in'));
    expect(taps, ['In']);
    semantics.dispose();
  });

  testWidgets('shows the name of a button that only has an icon', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        StyledButtonGroup(
          items: [
            StyledButtonGroupItem(
              icon: const Icon(homeIcon),
              semanticLabel: 'Home',
              onPressed: () => taps.add('Home'),
            ),
            item('Next', icon: const Icon(homeIcon)),
          ],
        ),
      ),
    );
    final box = tester.getSize(find.byType(RawButton).first);
    expect(box, const Size(40, 40));
    expect(tester.heard('Home'), isSemantics(label: 'Home', isButton: true));
    final mouse = await tester.hover(find.byType(Icon).first);
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOne);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsNothing);
    // The text says enough, and it is after the icon.
    await mouse.moveTo(tester.getCenter(find.text('Next')));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOne);
    expect(
      tester.getRect(find.byType(Icon).last).right,
      lessThan(tester.getRect(find.text('Next')).left),
    );
    await mouse.removePointer();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('needs a name for each button', (tester) async {
    expect(
      () => StyledButtonGroupItem(icon: const Text('+'), onPressed: () {}),
      throwsAssertionError,
    );
  });

  group('looks like one box', () {
    const round = Radius.circular(8);

    /// The corners of all buttons, without those of the box around them.
    List<BorderRadius> corners(WidgetTester tester) => [
      for (final look in looks(tester))
        if (look.minHeight != null)
          (look.shape! as RoundedRectangleBorder).borderRadius as BorderRadius,
    ];

    testWidgets('that is only round at the outside', (tester) async {
      await tester.pumpWidget(app(groupOf(['Out', 'Fit', 'In'])));
      const start = BorderRadius.horizontal(left: round);
      const end = BorderRadius.horizontal(right: round);
      expect(corners(tester), const [start, BorderRadius.zero, end]);
      await tester.pumpWidget(
        app(direction: TextDirection.rtl, groupOf(['Out', 'Fit', 'In'])),
      );
      await tester.pumpAndSettle();
      expect(corners(tester), const [end, BorderRadius.zero, start]);
      await tester.pumpWidget(
        app(groupOf(['Out', 'Fit', 'In'], direction: Axis.vertical)),
      );
      await tester.pumpAndSettle();
      expect(corners(tester), const [
        BorderRadius.vertical(top: round),
        BorderRadius.zero,
        BorderRadius.vertical(bottom: round),
      ]);
      await tester.pumpWidget(app(groupOf(['Out'])));
      await tester.pumpAndSettle();
      expect(corners(tester), const [BorderRadius.all(round)]);
    });

    testWidgets('that is as high as a button', (tester) async {
      await tester.pumpWidget(
        app(
          Row(
            children: [
              groupOf(['Out', 'In']),
              StyledButton(onPressed: () {}, child: const Text('Save')),
            ],
          ),
        ),
      );
      final box = tester.getRect(find.byType(StyledButtonGroup));
      final button = tester.getRect(find.byType(StyledButton));
      expect(box.top, button.top);
      expect(box.bottom, button.bottom);
    });

    testWidgets('that has the form of all buttons in the theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            button: Style(
              color: red,
              height: 52,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 6),
              shape: StadiumBorder(),
              textStyle: TextStyle(fontSize: 17),
            ),
            buttonGroupItem: Style(textStyle: TextStyle(letterSpacing: 1)),
          ),
          Row(
            children: [
              groupOf(['Out', 'In']),
              StyledButton(onPressed: () {}, child: const Text('Out')),
            ],
          ),
        ),
      );
      final style = tester
          .renderObject<RenderParagraph>(
            find
                .descendant(
                  of: find.byType(StyledButtonGroup),
                  matching: find.byType(RichText),
                )
                .first,
          )
          .text
          .style!;
      expect(style.fontSize, 17);
      expect(style.letterSpacing, 1);
      final box = looks(tester).first;
      expect(box.shape, const StadiumBorder());
      expect(box.color, isNot(red));
      final button = tester.getSize(find.byType(StyledButton));
      final first = tester.getSize(find.byType(RawButton).first);
      expect(first.height, 52);
      expect(first.width, closeTo(button.width + 3, 0.1));
    });

    testWidgets('with a line between two buttons', (tester) async {
      await tester.pumpWidget(app(groupOf(['Out', 'Fit', 'In'])));
      expect(find.byType(Line), findsNWidgets(2));
      Rect line() => tester.getRect(find.byType(Line).first);
      expect(line().size, const Size(1, 40));
      expect(line().left, placeOf(tester, 'Out').right);
      expect(line().right, placeOf(tester, 'Fit').left);

      await tester.pumpWidget(
        app(groupOf(['Out', 'Fit', 'In'], direction: Axis.vertical)),
      );
      await tester.pumpAndSettle();
      final width = tester.getSize(find.byType(StyledButtonGroup)).width;
      expect(line().size, Size(width, 1));
      expect(line().top, placeOf(tester, 'Out').bottom);
    });

    testWidgets('whose lines can look different', (tester) async {
      Future<List<Style>> linesWith(Style? style, [Style? theme]) async {
        await tester.pumpWidget(
          filmed(
            app(
              theme: StyledThemeData(separator: theme),
              groupOf(['Out', 'In'], separatorStyle: style),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return tester.looksIn(find.byType(Line));
      }

      final [own] = await linesWith(
        const Style(
          color: red,
          height: 3,
          margin: EdgeInsets.symmetric(horizontal: 10),
        ),
      );
      expect((own.color, own.width), (red, 3));
      final line = tester.getRect(find.byType(Line));
      final height = tester.getSize(find.byType(StyledButtonGroup)).height;
      expect(line.size, Size(3, height));
      // For a line that stands, what is at its sides is above and below it.
      final end = line.topCenter;
      expect(await colorAt(tester, line.center), red);
      expect(await colorAt(tester, end + const Offset(0, 12)), red);
      expect(await colorAt(tester, end + const Offset(0, 8)), isNot(red));

      final [themed] = await linesWith(null, const Style(color: blue));
      expect(themed.color, blue);
      await linesWith(const Style(height: 0));
      expect(
        placeOf(tester, 'In').left,
        moreOrLessEquals(placeOf(tester, 'Out').right),
      );
    });

    testWidgets('where a button can have its own style', (tester) async {
      await tester.pumpWidget(
        app(
          StyledButtonGroup(
            itemStyle: const Style(
              textStyle: TextStyle(color: blue, fontSize: 13),
            ),
            items: [
              item('Keep'),
              item(
                'Delete',
                style: const Style(textStyle: TextStyle(color: red)),
              ),
            ],
          ),
        ),
      );
      expect(tester.textStyleOf('Keep').color, blue);
      expect(tester.textStyleOf('Delete').color, red);
      expect(tester.textStyleOf('Delete').fontSize, 13);
    });
  });

  group('has space', () {
    Future<List<double>> widthsIn(
      WidgetTester tester,
      double width,
      List<String> labels, {
      Style? style,
      double textScale = 1,
    }) async {
      await tester.pumpWidget(
        app(
          key: UniqueKey(),
          textScale: textScale,
          SizedBox(
            width: width,
            child: Align(child: groupOf(labels, style: style)),
          ),
        ),
      );
      final widths = [for (final label in labels) placeOf(tester, label).width];
      final height = tester.getSize(find.byType(StyledButtonGroup)).height;
      for (final label in labels) {
        expect(placeOf(tester, label).height, height);
      }
      expect(tester.takeException(), isNull);
      return widths;
    }

    testWidgets('for a width that somebody has chosen', (tester) async {
      final [out, into] = await widthsIn(tester, 700, ['Out', 'Into it']);
      final [wideOut, wideInto] = await widthsIn(tester, 700, [
        'Out',
        'Into it',
      ], style: const Style(width: 501));
      expect(wideOut + wideInto, 500);
      // Both get the same amount more.
      expect(wideOut - out, moreOrLessEquals(wideInto - into));
    });

    testWidgets('for long texts, which get several lines', (tester) async {
      final [short, long, longer] = await widthsIn(tester, 301, [
        'OK',
        'Something long',
        'Something longer',
      ]);
      expect(short, lessThan(75));
      expect(long, longer);
      expect(short + long + longer, moreOrLessEquals(299));
      expect(
        tester.getSize(find.text('Something long')).height,
        greaterThan(tester.getSize(find.text('OK')).height),
      );
    });

    testWidgets('for each word, as long as that is possible', (tester) async {
      final labels = ['Cancel', 'I do not know'];
      final [cancel, _] = await widthsIn(tester, 700, labels, textScale: 2);
      final [narrow, other] = await widthsIn(tester, 356, labels, textScale: 2);
      expect(narrow, cancel);
      expect(other, moreOrLessEquals(355 - cancel));
      // Here, it isn't possible, but nothing sticks out.
      await widthsIn(tester, 120, labels, textScale: 2);
      expect(
        tester.getSize(find.byType(StyledButtonGroup)).width,
        moreOrLessEquals(120),
      );
    });

    testWidgets('for buttons that take as much as they can', (tester) async {
      await tester.pumpWidget(
        app(
          groupOf([
            'Out',
            'In',
          ], itemStyle: const Style(width: double.infinity)),
        ),
      );
      expect(tester.takeException(), isNull);
      final out = placeOf(tester, 'Out'), into = placeOf(tester, 'In');
      expect(into.left, out.right + 1);
      expect(into.right, tester.getRect(find.byType(StyledButtonGroup)).right);
    });

    testWidgets('for a finger in any design system', (tester) async {
      await tester.pumpWidget(
        RawTapTargetScope(
          targets: RawTapTargets.material,
          child: app(groupOf(['Out', 'In'])),
        ),
      );
      expect(placeOf(tester, 'Out').height, greaterThanOrEqualTo(48));
    });
  });

  group('moves', () {
    testWidgets('when a button comes and goes', (tester) async {
      await tester.pumpWidget(
        filmed(app(changing(['Out', 'In']), fontFamily: 'Roboto')),
      );
      final before = tester.getSize(find.byType(StyledButtonGroup)).width;
      for (final labels in [
        ['Out', 'Fit', 'In'],
        ['Fit', 'In'],
        ['Fit'],
        ['Fit', 'Reset'],
        ['Out', 'In'],
      ]) {
        expectSmooth(
          await film(tester, () => change(tester, labels)),
          '$labels',
        );
        await tester.pumpAndSettle();
        expect(find.byType(RawButton), findsNWidgets(labels.length + 2));
        expect(find.byType(Line), findsNWidgets(labels.length - 1));
      }
      expect(tester.getSize(find.byType(StyledButtonGroup)).width, before);
    });

    testWidgets('only the button that has another text', (tester) async {
      await tester.pumpWidget(app(changing(['Play', 'Next'])));
      final play = tester.element(find.text('Play'));
      final button = play.findAncestorStateOfType<State<RawButton>>();
      final next = tester.element(find.text('Next'));
      await change(tester, ['Pause', 'Next', 'Stop']);
      await tester.pumpAndSettle();
      expect(
        tester
            .element(find.text('Pause'))
            .findAncestorStateOfType<State<RawButton>>(),
        same(button),
      );
      expect(tester.element(find.text('Next')), same(next));
    });

    /// The size of something in every frame after a [change].
    Future<List<Size>> sizesOf(
      WidgetTester tester,
      Finder finder,
      List<String> labels,
    ) async {
      final sizes = [tester.getSize(find.byType(StyledButtonGroup))];
      await change(tester, labels);
      while (tester.binding.hasScheduledFrame) {
        sizes.add(tester.getSize(finder));
        await tester.pump(const Duration(milliseconds: 8));
      }
      return sizes;
    }

    testWidgets('a longer text in one line', (tester) async {
      await tester.pumpWidget(app(changing(['Play', 'Next'])));
      final sizes = await sizesOf(tester, find.byType(StyledButtonGroup), [
        'Something else',
        'Next',
      ]);
      expect({for (final size in sizes) size.height}, {40});
      final widths = [for (final size in sizes) size.width];
      expect(widths, [...widths]..sort());
      expect(widths.toSet(), hasLength(greaterThan(8)));
    });

    testWidgets('up and down when the highest one comes and goes', (
      tester,
    ) async {
      await tester.pumpWidget(app(changing(['Play', 'Two\nlines'])));
      final high = tester.getSize(find.byType(StyledButtonGroup)).height;
      expect(high, greaterThan(40));
      for (final labels in [
        ['Play'],
        ['Two\nlines', 'Play'],
      ]) {
        final sizes = await sizesOf(
          tester,
          find.byType(StyledButtonGroup),
          labels,
        );
        final heights = [for (final size in sizes) size.height];
        final isLess = labels.length == 1;
        expect(heights.last, closeTo(isLess ? 40 : high, 0.1));
        for (final (index, height) in heights.skip(1).indexed) {
          expect((height - heights[index]).abs(), lessThan(3));
        }
      }
    });

    testWidgets('back if a button comes again before it is gone', (
      tester,
    ) async {
      await tester.pumpWidget(app(changing(['Out', 'Fit', 'In'])));
      final whole = tester.getSize(find.byType(StyledButtonGroup)).width;
      await change(tester, ['Out', 'In']);
      await tester.pump(const Duration(milliseconds: 60));
      final less = tester.getSize(find.byType(StyledButtonGroup)).width;
      expect(less, lessThan(whole));
      // Nobody can use it in the meantime.
      await tester.tap(find.text('Fit'), warnIfMissed: false);
      expect(taps, isNot(contains('Fit')));
      await change(tester, ['Out', 'Fit', 'In']);
      expect(find.text('Fit'), findsOne);
      expect(
        tester.getSize(find.byType(StyledButtonGroup)).width,
        moreOrLessEquals(less, epsilon: 1),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(StyledButtonGroup)).width, whole);
      taps.clear();
      await tester.tap(find.text('Fit'));
      expect(taps, ['Fit']);
    });

    testWidgets('to another order, too', (tester) async {
      await tester.pumpWidget(app(changing(['Out', 'Fit', 'In'])));
      await change(tester, ['In', 'Out', 'Fit']);
      await tester.pumpAndSettle();
      final places = [
        for (final label in ['In', 'Out', 'Fit']) placeOf(tester, label).left,
      ];
      expect(places, [...places]..sort());
      expect(find.byType(RawButton), findsNWidgets(5));
      expect(find.byType(Line), findsNWidgets(2));
    });

    testWidgets('nothing for somebody who wants that', (tester) async {
      tester.wantLessMotion();
      await tester.pumpWidget(app(changing(['Out', 'Fit', 'In'])));
      final whole = tester.getSize(find.byType(StyledButtonGroup)).width;
      await change(tester, ['Out', 'In']);
      await tester.pump(const Duration(milliseconds: 60));
      // It fades in its place.
      expect(tester.getSize(find.byType(StyledButtonGroup)).width, whole);
      expect(find.text('Fit'), findsOne);
      await tester.pumpAndSettle();
      expect(find.text('Fit'), findsNothing);
      expect(
        tester.getSize(find.byType(StyledButtonGroup)).width,
        lessThan(whole),
      );
      await change(tester, ['Out', 'Fit', 'In']);
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getSize(find.byType(StyledButtonGroup)).width, whole);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('has a baseline, and room in an intrinsic width', (tester) async {
    await tester.pumpWidget(
      app(
        IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(width: 300, height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Text('Zoom'),
                  Expanded(
                    child: groupOf([
                      'Out',
                      'In',
                    ], style: const Style(width: double.infinity)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    // All of these texts have the same size.
    expect(
      tester.getRect(find.text('Out')).top,
      moreOrLessEquals(tester.getRect(find.text('Zoom')).top),
    );
    expect(placeOf(tester, 'In').right, moreOrLessEquals(550));
  });

  group('A piece of a shape', () {
    ShapeBorder piece(ShapeBorder shape, {bool isFirst = true}) => pieceOf(
      shape,
      direction: Axis.horizontal,
      textDirection: TextDirection.ltr,
      isFirst: isFirst,
      isLast: !isFirst,
    );
    const rect = Rect.fromLTWH(0, 0, 60, 40);

    test('has the corners of the whole at its end', () {
      for (final shape in const [
        StadiumBorder(),
        RoundedRectangleBorder(borderRadius: BorderRadius.all(.circular(20))),
        RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(.circular(20)),
        ),
        ContinuousRectangleBorder(
          borderRadius: BorderRadius.all(.circular(40)),
        ),
        BeveledRectangleBorder(borderRadius: BorderRadius.all(.circular(12))),
      ]) {
        final first = piece(shape).getOuterPath(rect);
        final last = piece(shape, isFirst: false).getOuterPath(rect);
        const atStart = Offset(1, 1), atEnd = Offset(59, 1);
        expect(first.contains(atStart), isFalse, reason: '$shape');
        expect(first.contains(atEnd), isTrue, reason: '$shape');
        expect(last.contains(atStart), isTrue, reason: '$shape');
        expect(last.contains(atEnd), isFalse, reason: '$shape');
        expect(first.getBounds().inflate(0.01).contains(rect.topRight), isTrue);
      }
    });

    test('turns into a piece of another shape', () {
      final round = piece(const StadiumBorder());
      final bent = piece(const CircleBorder(eccentricity: 1));
      expect(round, piece(const StadiumBorder()));
      expect(round.hashCode, piece(const StadiumBorder()).hashCode);
      expect(round, isNot(bent));
      final half = ShapeBorder.lerp(round, bent, 0.5)!.getOuterPath(rect);
      expect(half.contains(const Offset(1, 1)), isFalse);
      expect(half.contains(const Offset(59, 1)), isTrue);
    });
  });
}
