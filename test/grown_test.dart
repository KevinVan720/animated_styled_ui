import 'dart:math' show min;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

void main() {
  final popup = find.byType(GrowingPopup);
  final box = find.descendant(
    of: popup,
    matching: find.byType(StyledContainer),
  );
  final note = find.text('New note');
  late List<String> log;
  setUp(() => log = []);

  List<StyledMenuItem> items([int count = 0]) => [
    StyledMenuItem(label: 'New note', onPressed: () => log.add('note')),
    StyledMenuItem(label: 'New photo', onPressed: () => log.add('photo')),
    StyledMenuItem(label: 'New list', onPressed: () => log.add('list')),
    for (var i = 0; i < count; i++)
      StyledMenuItem(label: 'Item $i', onPressed: () => log.add('$i')),
  ];
  const plus = StyledGlyph(RawGlyph.add);
  Widget add({
    int count = 0,
    bool morphs = true,
    RawPopoverPlacement? placement,
    Style? style,
    Style? menuStyle,
    Key? key,
  }) => StyledMenuButton.floating(
    key: key,
    icon: plus,
    semanticLabel: 'Add',
    morphs: morphs,
    placement:
        placement ??
        const RawPopoverPlacement(
          side: RawPopoverSide.above,
          align: RawPopoverAlign.end,
        ),
    style: style,
    menuStyle: menuStyle,
    items: items(count),
  );

  /// A page with something in one of its corners, for example.
  Widget page(
    Widget button, {
    Alignment alignment = Alignment.bottomRight,
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    bool isApart = false,
  }) => app(
    isCentered: false,
    theme: theme,
    direction: direction,
    Padding(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: alignment,
        child: isApart ? RepaintBoundary(child: button) : button,
      ),
    ),
  );

  /// The box of the button, without the space around it for a finger. An item of
  /// a menu can also turn into something, but comes after this.
  Rect buttonOf(WidgetTester tester) =>
      tester.getRect(find.byType(ButtonFrame).first);

  Rect boxOf(WidgetTester tester) => tester.getRect(box.first);

  /// Whether there is more to come. In Flutter 3.47, something always waits for
  /// the next frame as long as a popup is open. So
  /// [WidgetTester.hasRunningAnimations] is always true.
  bool isMoving(WidgetTester tester) => tester.binding.hasScheduledFrame;

  /// Where the box is in each frame until it stops.
  Future<List<Rect>> way(WidgetTester tester, {bool closes = false}) async {
    final all = <Rect>[];
    for (var i = 0; i < 200 && isMoving(tester); i++) {
      await tester.pump(const Duration(milliseconds: 8));
      if (popup.evaluate().isEmpty) break;
      all.add(boxOf(tester));
    }
    expect(all.length, inInclusiveRange(10, 150));
    return all;
  }

  /// The four sides of a box.
  List<double> sides(Rect rect) => [
    rect.left,
    rect.top,
    rect.right,
    rect.bottom,
  ];

  Matcher isAt(Rect rect) => within<Rect>(
    distance: 0.5,
    from: rect,
    distanceFunction: (a, b) => [
      for (final (index, side) in sides(a).indexed)
        (side - sides(b)[index]).abs(),
    ].reduce((a, b) => a > b ? a : b),
  );

  /// Each side is on a way without a jump, and never goes back.
  void expectSmooth(List<Rect> way, Rect begin, Rect end) {
    expect(way.first, isAt(begin));
    expect(way.last, isAt(end));
    for (var side = 0; side < 4; side++) {
      final all = [for (final rect in way) sides(rect)[side]];
      final length = (all.last - all.first).abs();
      for (var i = 1; i < all.length; i++) {
        final step = (all[i] - all[i - 1]) * (all.last < all.first ? -1 : 1);
        expect(step, greaterThan(-0.1), reason: 'Side $side goes back.');
        expect(step, lessThan(length / 5 + 0.1), reason: 'Side $side jumps.');
      }
    }
  }

  final kinds = <String, Widget Function()>{
    'a menu button': () => StyledMenuButton(
      morphs: true,
      items: items(),
      child: const Text('More'),
    ),
    'a secondary menu button': () => StyledMenuButton.secondary(
      morphs: true,
      items: items(),
      child: const Text('More'),
    ),
    'a plain menu button': () => StyledMenuButton.plain(
      morphs: true,
      items: items(),
      child: const Text('More'),
    ),
    'a menu button with an icon': () => StyledMenuButton.icon(
      morphs: true,
      semanticLabel: 'More',
      items: items(),
    ),
    'a floating menu button': add,
    'a floating menu button with a text': () => StyledMenuButton.floating(
      icon: plus,
      items: items(),
      child: const Text('Create'),
    ),
    'a popover': () => StyledPopover(
      morphs: true,
      builder: (context, close) => const Text('New note'),
      child: const Text('More'),
    ),
    'a floating popover': () => StyledPopover.floating(
      icon: plus,
      semanticLabel: 'Add',
      popoverStyle: const Style(width: 240, height: 160),
      builder: (context, close) => const Text('New note'),
    ),
  };
  for (final MapEntry(key: name, value: button) in kinds.entries) {
    testWidgets('The popup of $name starts as the button', (tester) async {
      await tester.pumpWidget(pictured(page(button())));
      // With the keys, nothing looks as if it is pressed.
      await tester.pressKey(LogicalKeyboardKey.tab);
      final place = buttonOf(tester);
      // Above it, there can be a tooltip.
      Future<Pixels> look() async =>
          (await exactPicture(tester)).cut(place.inflate(3));
      final before = await look();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(boxOf(tester), isAt(place));
      expect((await look()).differencesTo(before), lessThan(12));
      await tester.pumpAndSettle();
      expect(note, findsOne);
      final open = boxOf(tester);
      expect(open.expandToInclude(place), isAt(open), reason: 'It covers it.');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect((await look()).differencesTo(before), 0);
    });
  }

  testWidgets('A popup starts without anything that only it has', (
    tester,
  ) async {
    await tester.pumpWidget(
      pictured(
        page(
          StyledMenuButton.plain(
            morphs: true,
            items: items(),
            menuStyle: const Style(
              gradient: LinearGradient(colors: [blue, green]),
              overlayColor: Color(0x66000000),
              side: BorderSide(color: red, width: 6),
              outline: BorderSide(color: yellow, width: 4),
              shadows: [BoxShadow(color: red, blurRadius: 9)],
              insetShadows: [BoxShadow(color: green, blurRadius: 9)],
              shape: BeveledRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
              opacity: 0.6,
              backdropBlur: 3,
              scale: 1.1,
              turns: 0.02,
              offset: Offset(-9, -9),
              offsetFraction: Offset(-0.1, 0),
              margin: EdgeInsets.all(12),
            ),
            child: const Text('More'),
          ),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    final before = await exactPicture(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(popup, findsOne);
    expect((await exactPicture(tester)).differencesTo(before), lessThan(12));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect((await exactPicture(tester)).differencesTo(before), 0);
  });

  testWidgets('Nothing shines through a popup from a button without a color', (
    tester,
  ) async {
    await tester.pumpWidget(
      pictured(
        page(
          ColoredBox(
            color: blue,
            child: SizedBox.expand(
              child: Align(
                alignment: Alignment.topLeft,
                child: StyledMenuButton.icon(
                  morphs: true,
                  icon: plus,
                  semanticLabel: 'Add',
                  menuStyle: const Style(
                    color: Color(0xFFFFFFFF),
                    side: BorderSide.none,
                  ),
                  items: items(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final button = buttonOf(tester);

    /// How much there is of the blue behind the popup, by how far it is.
    Future<List<(double, double)>> shares(double height) async => [
      for (var i = 0; i < 60 && popup.evaluate().isNotEmpty; i++)
        await () async {
          final box = boxOf(tester);
          final pixel = (await picture(tester))
              .at(Offset(box.left + 3, box.center.dy));
          await tester.pump(const Duration(milliseconds: 8));
          return (
            (box.height - button.height) / (height - button.height),
            (pixel.b - pixel.r) / (blue.b - blue.r),
          );
        }(),
    ];
    await tester.tap(find.byType(StyledMenuButton));
    await tester.pumpAndSettle();
    final height = boxOf(tester).height;
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    final closing = await shares(height);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(StyledMenuButton));
    await tester.pump();
    final opening = await shares(height);
    for (final way in [opening, closing]) {
      expect(way.map((frame) => frame.$2), contains(greaterThan(0.6)));
      for (final (open, shining) in way) {
        if (open > 0.35) expect(shining, lessThan(0.02), reason: '$open');
      }
    }
  });

  testWidgets('What a button does not say is like without a style', (
    tester,
  ) async {
    final opener = Opener(), growth = Growth(opener);
    addTearDown(growth.dispose);
    Style start({bool slides = true}) => [
      for (final way in growth.waysTo(
        kAlwaysDismissedAnimation,
        slides: slides,
        closed: null,
      ))
        way.frames.first,
    ].reduce((a, b) => a.merge(b));
    // Nobody knows anything about a button that an app has brought along.
    const invisible = Style(opacity: 0);
    expect(start(), invisible);
    await tester.pumpWidget(
      ButtonFrame(opener: opener, look: const Style(), child: const SizedBox()),
    );
    expect(
      start(),
      const Style(
        color: Color(0x00000000),
        overlayColor: Color(0x00000000),
        shape: RoundedRectangleBorder(),
        side: BorderSide.none,
        shadows: [],
        insetShadows: [],
        outline: BorderSide.none,
        opacity: 0,
        backdropBlur: 0,
        offset: Offset.zero,
        offsetFraction: Offset.zero,
        scale: 1,
        turns: 0,
        transformAlignment: Alignment.center,
        painter: StylePainter(),
      ),
    );
    expect(start(slides: false), invisible);
  });

  testWidgets('A popup moves to its place and back', (tester) async {
    await tester.pumpWidget(page(add()));
    final button = buttonOf(tester);
    // Without a finger, nothing gets a little smaller.
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    final opening = [boxOf(tester)], text = tester.getTopLeft(note);
    while (isMoving(tester)) {
      await tester.pump(const Duration(milliseconds: 8));
      opening.add(boxOf(tester));
      expect(
        tester.getTopLeft(note),
        offsetMoreOrLessEquals(text),
        reason: 'The box uncovers what is in it.',
      );
    }
    final open = boxOf(tester);
    // This is the corner that it is in.
    expect(open.bottomRight, offsetMoreOrLessEquals(button.bottomRight));
    expect(open.width, greaterThan(button.width + 40));
    expect(open.height, greaterThan(button.height + 40));
    expectSmooth(opening, button, open);

    await tester.tap(note);
    expect(log, ['note']);
    expectSmooth(await way(tester), open, button);
    await tester.pumpAndSettle();
    expect(popup, findsNothing);
  });

  testWidgets(
    'What is in a popup stays at its place, also from right to left',
    (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          page(
            direction: direction,
            alignment: Alignment.center,
            StyledMenuButton(
              key: ValueKey(direction),
              morphs: true,
              items: items(),
              child: const Text('More'),
            ),
          ),
        );
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        final place = tester.getRect(note);
        await tester.tapAt(const Offset(20, 20));
        await tester.pump();
        var frames = 0;
        while (popup.evaluate().isNotEmpty) {
          expect(tester.getRect(note), place, reason: '$direction, $frames');
          await tester.pump(const Duration(milliseconds: 8));
          frames++;
        }
        expect(frames, greaterThan(10));
      }
    },
  );

  testWidgets('A popup can turn back at any time', (tester) async {
    await tester.pumpWidget(page(add()));
    final button = find.byType(StyledMenuButton);
    for (final time in [16, 60, 120, 200]) {
      await tester.tap(button);
      await tester.pump();
      await tester.pump(Duration(milliseconds: time));
      final half = boxOf(tester);
      await tester.tapAt(const Offset(20, 20));
      await tester.pump();
      expect(boxOf(tester), isAt(half));
      // It still goes on for a moment.
      Rect last = half;
      while (popup.evaluate().isNotEmpty) {
        final now = boxOf(tester);
        for (final (index, side) in sides(now).indexed) {
          expect(side, closeTo(sides(last)[index], 40), reason: '$time');
        }
        last = now;
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(last, isAt(buttonOf(tester)));
      // While it closes, the button can be pressed again.
    }
    await tester.tap(button);
    await tester.pumpAndSettle();
    final open = boxOf(tester);
    await tester.tapAt(const Offset(20, 20));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final half = boxOf(tester);
    await tester.tap(button);
    await tester.pump();
    expect(boxOf(tester), isAt(half));
    await tester.pumpAndSettle();
    expect(boxOf(tester), isAt(open));
  });

  testWidgets('A popup that bounces has the size of the button at the end', (
    tester,
  ) async {
    await tester.pumpWidget(
      page(
        add(),
        theme: const StyledThemeData(
          motion: StyleMotion.spring(
            duration: Duration(milliseconds: 300),
            bounce: 0.5,
          ),
        ),
      ),
    );
    final button = buttonOf(tester);
    await tester.tap(find.byType(StyledMenuButton));
    final opening = await way(tester), open = boxOf(tester);
    for (final rect in opening) {
      expect(
        rect.bottomRight,
        offsetMoreOrLessEquals(button.bottomRight, epsilon: 0.5),
      );
    }
    final most = opening
        .map((rect) => rect.height)
        .reduce((a, b) => a > b ? a : b);
    // It goes a little too far, but not by a sixth, as the spring does.
    final height = open.height - button.height;
    expect(most, greaterThan(open.height + 0.02 * height));
    expect(most, lessThan(open.height + 0.1 * height));
    await tester.tapAt(const Offset(20, 20));
    // From there, it does not come out again.
    var isTooFar = false;
    while (popup.evaluate().isNotEmpty) {
      isTooFar |= tester.widget<GrowingPopup>(popup).open.value < 0;
      if (isTooFar) expect(boxOf(tester), isAt(button));
      expect(boxOf(tester).width, greaterThan(button.width - 0.5));
      expect(boxOf(tester).height, greaterThan(button.height - 0.5));
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(isTooFar, isTrue);
  });

  testWidgets('All of the button bounces at the end', (tester) async {
    await tester.pumpWidget(
      pictured(
        page(
          add(
            style: const Style(color: blue, shape: LinearBorder(), shadows: []),
          ),
          theme: const StyledThemeData(
            motion: StyleMotion.spring(
              duration: Duration(milliseconds: 300),
              bounce: 0.5,
            ),
          ),
        ),
      ),
    );
    final button = buttonOf(tester);
    await tester.tap(find.byType(StyledMenuButton));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    // How much of the button is white in each frame, since it is smaller.
    final edge = button.centerLeft + const Offset(1, 0);
    var isSmaller = false;
    while (popup.evaluate().isNotEmpty) {
      if (boxOf(tester).width < button.width + 0.5) {
        final color = (await exactPicture(tester)).at(edge);
        isSmaller |= HSVColor.fromColor(color).saturation < 0.5;
      }
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(isSmaller, isTrue);
    expect((await exactPicture(tester)).at(edge), blue);
  });

  group('A popup grows', () {
    const screen = Rect.fromLTWH(0, 0, 800, 600);
    final corners = {
      for (final x in [-1.0, 0.0, 1.0])
        for (final y in [-1.0, 0.0, 1.0]) Alignment(x, y),
    };
    for (final direction in TextDirection.values) {
      for (final side in RawPopoverSide.values) {
        testWidgets('to the side ${side.name}, ${direction.name}', (
          tester,
        ) async {
          for (final align in RawPopoverAlign.values) {
            final placement = RawPopoverPlacement(side: side, align: align);
            for (final corner in switch (direction) {
              TextDirection.ltr => corners,
              TextDirection.rtl => {Alignment.center, Alignment.topLeft},
            }) {
              await tester.pumpWidget(
                page(
                  add(placement: placement),
                  alignment: corner,
                  direction: direction,
                ),
              );
              await tester.pumpAndSettle();
              final button = buttonOf(tester);
              await tester.tap(find.byType(StyledMenuButton));
              await tester.pumpAndSettle();
              final open = boxOf(tester);
              final why = '$align at $corner: $open around $button';
              expect(open.expandToInclude(button), isAt(open), reason: why);
              expect(screen.intersect(open), isAt(open), reason: why);
              // It keeps a corner of the button, or the middle of a side.
              if (align != RawPopoverAlign.center) {
                expect(
                  [
                    for (final Alignment(:x, :y) in corners)
                      if (x != 0 && y != 0)
                        (Alignment(x, y).withinRect(open) -
                                Alignment(x, y).withinRect(button))
                            .distance,
                  ].reduce(min),
                  lessThan(0.5),
                  reason: why,
                );
              }
              // In the middle, there is enough space on all sides.
              if (corner == Alignment.center) {
                final isLeft = direction == TextDirection.ltr;
                final (left, right) = isLeft
                    ? (RawPopoverAlign.start, RawPopoverAlign.end)
                    : (RawPopoverAlign.end, RawPopoverAlign.start);
                final (start, end) = isLeft
                    ? (RawPopoverSide.start, RawPopoverSide.end)
                    : (RawPopoverSide.end, RawPopoverSide.start);
                final (x, y) = switch (side) {
                  RawPopoverSide.below || RawPopoverSide.above => (
                    align == left
                        ? -1
                        : align == right
                        ? 1
                        : 0,
                    side == RawPopoverSide.below ? -1 : 1,
                  ),
                  RawPopoverSide.start || RawPopoverSide.end => (
                    side == start ? 1 : -1,
                    align.index - 1,
                  ),
                };
                expect(side == start || side == end || y != 0, isTrue);
                final kept = Alignment(x.toDouble(), y.toDouble());
                expect(
                  kept.withinRect(open),
                  offsetMoreOrLessEquals(kept.withinRect(button)),
                  reason: why,
                );
              }
              await tester.pressKey(LogicalKeyboardKey.escape);
              expect(popup, findsNothing);
            }
          }
        });
      }
    }

    testWidgets('to the other side only if the app allows it', (tester) async {
      final tops = <double>[];
      for (final flip in [true, false]) {
        await tester.pumpWidget(
          page(
            alignment: const Alignment(0, 0.4),
            add(
              placement: RawPopoverPlacement(flip: flip),
              menuStyle: const Style(height: 260),
            ),
          ),
        );
        final button = buttonOf(tester);
        await tester.tap(find.byType(StyledMenuButton));
        await tester.pumpAndSettle();
        final open = boxOf(tester);
        expect(open.expandToInclude(button), isAt(open));
        expect(open.bottom, lessThanOrEqualTo(600));
        if (flip) expect(open.bottom, moreOrLessEquals(button.bottom));
        tops.add(open.top);
        await tester.pressKey(LogicalKeyboardKey.escape);
      }
      expect(tops.last, greaterThan(tops.first + 50));
    });

    testWidgets('as far as the screen, and scrolls', (tester) async {
      tester.resize(const Size(300, 400));
      await tester.pumpWidget(page(add(count: 30)));
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      final open = boxOf(tester);
      expect(open.top, greaterThanOrEqualTo(0));
      expect(open.bottom, inInclusiveRange(buttonOf(tester).bottom, 400));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Item 29'),
        100,
        scrollable: find
            .descendant(of: popup, matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      expect(boxOf(tester), open);
      await tester.tap(find.text('Item 29'));
      await tester.pumpAndSettle();
      expect(log, ['29']);
    });

    testWidgets('to a size of its own', (tester) async {
      await tester.pumpWidget(
        page(add(count: 9, menuStyle: const Style(width: 300, maxHeight: 150))),
      );
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      expect(boxOf(tester).size, const Size(300, 150));
      expect(tester.getSize(popup), const Size(300, 150));
    });

    testWidgets('along with what is in it', (tester) async {
      final lines = ValueNotifier(1);
      addTearDown(lines.dispose);
      await tester.pumpWidget(
        page(
          StyledPopover.floating(
            icon: plus,
            semanticLabel: 'Add',
            builder: (context, close) => ValueListenableBuilder(
              valueListenable: lines,
              builder: (context, count, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [for (var i = 0; i < count; i++) Text('Line $i')],
              ),
            ),
          ),
        ),
      );
      final button = buttonOf(tester);
      await tester.tap(find.byType(StyledPopover));
      for (final time in [0, 40, 80, 400]) {
        await tester.pump(Duration(milliseconds: time));
        lines.value += 3;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 8));
        expect(
          boxOf(tester).bottomRight,
          offsetMoreOrLessEquals(button.bottomRight, epsilon: 0.5),
        );
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Line 12'), findsOne);
      expect(boxOf(tester).size, tester.getSize(popup));
      lines.value = 1;
      await tester.pumpAndSettle();
      expect(boxOf(tester).size, tester.getSize(popup));
    });

    testWidgets('and keeps its corner, even if it gets too large', (
      tester,
    ) async {
      final height = ValueNotifier(100.0);
      addTearDown(height.dispose);
      await tester.pumpWidget(
        page(
          alignment: const Alignment(0, 0.2),
          StyledPopover.floating(
            icon: plus,
            semanticLabel: 'Add',
            placement: const RawPopoverPlacement(align: RawPopoverAlign.start),
            builder: (context, close) => ValueListenableBuilder(
              valueListenable: height,
              builder: (context, height, _) =>
                  SizedBox(width: 90, height: height),
            ),
          ),
        ),
      );
      final button = buttonOf(tester);
      await tester.tap(find.byType(StyledPopover));
      await tester.pumpAndSettle();
      expect(boxOf(tester).top, moreOrLessEquals(button.top));
      // Now there is not enough space below. Above, there would be.
      height.value = 300;
      await tester.pumpAndSettle();
      final open = boxOf(tester);
      expect(open.height, inInclusiveRange(301, button.bottom - 8));
      expect(open.top, lessThan(button.top));
      expect(open.bottom, inInclusiveRange(button.bottom + 100, 600));
    });

    testWidgets('from a button at the edge of the screen', (tester) async {
      await tester.pumpWidget(
        app(
          isCentered: false,
          Align(alignment: Alignment.bottomRight, child: add()),
        ),
      );
      final button = buttonOf(tester);
      expect(button.bottomRight, const Offset(800, 600));
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      expect(boxOf(tester).bottomRight, const Offset(800, 600));
    });

    testWidgets('from a small button with more space for a finger', (
      tester,
    ) async {
      for (final alignment in [Alignment.topLeft, Alignment.bottomRight]) {
        await tester.pumpWidget(
          page(
            add(
              style: const Style(
                width: 24,
                height: 20,
                minWidth: 0,
                minHeight: 0,
                padding: EdgeInsets.zero,
              ),
            ),
            alignment: alignment,
          ),
        );
        final button = buttonOf(tester);
        expect(button.size, const Size(24, 20));
        final space = tester.getRect(find.byType(ButtonSpace));
        expect(space.width, greaterThan(30));
        expect(space.center, button.center);
        await tester.tap(find.byType(StyledMenuButton));
        await tester.pump();
        expect(boxOf(tester), isAt(button));
        await tester.pumpAndSettle();
        expect(
          alignment.withinRect(boxOf(tester)),
          offsetMoreOrLessEquals(alignment.withinRect(button)),
        );
        await tester.pressKey(LogicalKeyboardKey.escape);
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('into the space that is left', (tester) async {
      tester.resize(const Size(500, 500));
      await tester.pumpWidget(
        page(add(count: 5), alignment: Alignment.topRight),
      );
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      expect(boxOf(tester).height, greaterThan(300));
      // Now there is a keyboard.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      final open = boxOf(tester);
      expect(open.height, inInclusiveRange(100, 200));
      expect(open.bottom, lessThanOrEqualTo(200));
      expect(open, isAt(tester.getRect(popup)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('as large as one beside the button', (tester) async {
      for (final style in const [
        Style(),
        Style(width: double.infinity),
        Style(width: 300, height: 90),
        Style(minWidth: 280, minHeight: 200),
        Style(maxWidth: 60, maxHeight: 50),
        Style(padding: EdgeInsets.all(40), side: BorderSide(width: 5)),
      ]) {
        final sizes = <Size>[];
        for (final morphs in [false, true]) {
          await tester.pumpWidget(
            page(
              alignment: Alignment.topLeft,
              StyledPopover.icon(
                morphs: morphs,
                icon: plus,
                semanticLabel: 'Add',
                popoverStyle: style,
                builder: (context, close) =>
                    const Text('New note', key: ValueKey('text')),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byType(StyledPopover));
          await tester.pump();
          if (morphs) expect(boxOf(tester), isAt(buttonOf(tester)));
          await tester.pumpAndSettle();
          final all = find.ancestor(
            of: find.byKey(const ValueKey('text')),
            matching: find.byType(StyledContainer),
          );
          sizes.add(tester.getSize(all.last));
          await tester.pressKey(LogicalKeyboardKey.escape);
        }
        expect(sizes.last, sizes.first, reason: '$style');
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('in a part of the page with another scale', (tester) async {
      await tester.pumpWidget(
        page(SizedBox.square(dimension: 112, child: FittedBox(child: add()))),
      );
      final button = buttonOf(tester);
      expect(button.size, const Size(112, 112));
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      expect(
        boxOf(tester).bottomRight,
        offsetMoreOrLessEquals(button.bottomRight, epsilon: 0.5),
      );
    });

    testWidgets('in an app with another scale', (tester) async {
      await tester.pumpWidget(
        FittedBox(child: SizedBox(width: 400, height: 300, child: page(add()))),
      );
      final button = buttonOf(tester);
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pump();
      expect(boxOf(tester), isAt(button));
      await tester.pumpAndSettle();
      expect(
        boxOf(tester).bottomRight,
        offsetMoreOrLessEquals(button.bottomRight, epsilon: 0.5),
      );
    });
  });

  for (final motion in ['usual motion', 'less motion', 'no motion']) {
    testWidgets(
      'A second tap does not choose what has come up there: $motion',
      (tester) async {
        if (motion == 'less motion') tester.wantLessMotion();
        if (motion == 'no motion') {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }
        const clear = Color(0x00000000);
        for (final (wait, style) in const [
          (80, Style()),
          (80, Style(color: clear, side: BorderSide.none, shadows: [])),
          (256, Style()),
        ]) {
          await tester.pumpWidget(page(add(menuStyle: style)));
          await tester.pumpAndSettle();
          final place = tester.getCenter(find.byType(StyledMenuButton));
          await tester.tapAt(place);
          for (var time = 0; time < wait; time += 16) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          await tester.tapAt(place);
          await tester.pumpAndSettle();
          expect(log, isEmpty, reason: 'After $wait ms');
          expect(popup, findsOne);
          // Now it is not new any more.
          await tester.pump(const Duration(milliseconds: 300));
          await tester.tapAt(place);
          await tester.pumpAndSettle();
          expect(log, ['list']);
          expect(popup, findsNothing);
          log.clear();
        }
      },
    );
  }

  testWidgets('A second tap can choose something else', (tester) async {
    await tester.pumpWidget(page(add(count: 5)));
    await tester.tap(find.byType(StyledMenuButton));
    for (var time = 0; time < 240; time += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(note);
    await tester.pumpAndSettle();
    expect(log, ['note']);
  });

  testWidgets('The page does not draw anything while a popup moves', (
    tester,
  ) async {
    final painter = Counting();
    await tester.pumpWidget(
      page(
        CustomPaint(
          painter: painter,
          child: add(style: const Style(motion: StyleMotion.none)),
        ),
        isApart: true,
      ),
    );
    painter.count = 0;
    await tester.tap(find.byType(StyledMenuButton));
    final opening = await way(tester);
    expect(opening.length, greaterThan(20));
    expect(painter.count, lessThan(6));
    painter.count = 0;
    await tester.tapAt(const Offset(20, 20));
    final closing = await way(tester);
    expect(closing.length, greaterThan(20));
    await tester.pumpAndSettle();
    expect(painter.count, lessThan(6));
  });

  testWidgets('The keys work as in any other menu', (tester) async {
    await tester.pumpWidget(page(add()));
    await tester.pressKey(LogicalKeyboardKey.tab);
    final button = FocusManager.instance.primaryFocus;
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['photo']);
    expect(popup, findsNothing);
    expect(FocusManager.instance.primaryFocus, button);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.escape);
    expect(popup, findsNothing);
    expect(FocusManager.instance.primaryFocus, button);
  });

  group('A screen reader hears the same as with any other', () {
    for (final (name, build) in [
      ('menu', add),
      (
        'popover',
        ({required bool morphs, Key? key}) => StyledPopover(
          key: key,
          morphs: morphs,
          semanticLabel: 'Add',
          builder: (_, _) => const Text('New photo'),
          child: const Text('Add'),
        ),
      ),
    ]) {
      testWidgets(name, (tester) async {
        Future<List<String>> heard({required bool morphs}) async {
          await tester.pumpWidget(
            page(build(morphs: morphs, key: ValueKey(morphs))),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byType(ButtonFrame));
          await tester.pumpAndSettle();
          final all = <String>[];
          void visit(SemanticsNode node, int depth) {
            final SemanticsData(:label, :flagsCollection, :role, :actions) =
                node.getSemanticsData();
            // In a browser, a box that has moved can leave an empty one behind.
            if (label.isEmpty && actions == 0 && !node.hasChildren) return;
            all.add('${' ' * depth}$label $role ${flagsCollection.isExpanded}');
            node.visitChildren((child) {
              visit(child, depth + 1);
              return true;
            });
          }

          visit(tester.binding.renderViews.single.debugSemantics!, 0);
          await tester.tapAt(const Offset(20, 20));
          await tester.pumpAndSettle();
          return all;
        }

        final beside = await heard(morphs: false);
        expect(beside.join(), contains('New photo'));
        expect(await heard(morphs: true), beside);
      });
    }
  });

  testWidgets('Without motion, one of them fades into the other', (
    tester,
  ) async {
    tester.wantLessMotion();
    await tester.pumpWidget(
      pictured(page(add(style: const Style(color: blue)))),
    );
    final before = await exactPicture(tester), button = buttonOf(tester);
    await tester.tap(find.byType(StyledMenuButton));
    await tester.pump();
    final first = boxOf(tester);
    expect(first.bottomRight, offsetMoreOrLessEquals(button.bottomRight));
    // Here, the button is behind the menu.
    final shades = <double>[];
    while (isMoving(tester)) {
      final now = await exactPicture(tester);
      final color = now.at(button.centerLeft + const Offset(4, 0));
      shades.add(HSVColor.fromColor(color).saturation);
      await tester.pump(const Duration(milliseconds: 16));
      expect(boxOf(tester), isAt(first));
    }
    expect(shades.first, greaterThan(0.8));
    expect(shades.last, lessThan(0.2));
    for (var i = 1; i < shades.length; i++) {
      expect(shades[i - 1] - shades[i], inInclusiveRange(-0.03, 0.3));
    }
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect((await exactPicture(tester)).differencesTo(before), 0);
  });

  testWidgets('A button of an app fades into the popup', (tester) async {
    await tester.pumpWidget(
      pictured(
        page(
          StyledMenuButton.custom(
            morphs: true,
            semanticLabel: 'Account',
            items: items(),
            buttonBuilder: (context, toggle, isOpen) => GestureDetector(
              onTap: toggle,
              child: const SizedBox.square(
                dimension: 40,
                child: ColoredBox(color: blue),
              ),
            ),
          ),
          // As in a list, only what changes is painted again.
          isApart: true,
        ),
      ),
    );
    final button = buttonOf(tester);
    expect(button.size, const Size(40, 40));
    final before = await exactPicture(tester);
    await tester.tap(find.byType(StyledMenuButton));
    await tester.pump();
    expect((await exactPicture(tester)).differencesTo(before), 0);
    expect(boxOf(tester), isAt(button));
    final blues = <double>[];
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 8));
      final color = (await exactPicture(tester)).at(button.center);
      blues.add(HSVColor.fromColor(color).saturation);
    }
    for (var i = 1; i < blues.length; i++) {
      expect(blues[i], lessThanOrEqualTo(blues[i - 1] + 0.01));
      expect(blues[i], greaterThan(blues[i - 1] - 0.4), reason: '$blues');
    }
    await tester.pumpAndSettle();
    expect((await exactPicture(tester)).at(button.center), isNot(blue));
    await tester.tapAt(const Offset(20, 20));
    // On the way back, it doesn't only come at the end.
    var last = 0.0;
    while (popup.evaluate().isNotEmpty) {
      final color = (await exactPicture(tester)).at(button.center);
      final now = HSVColor.fromColor(color).saturation;
      expect(now, inInclusiveRange(last - 0.01, last + 0.4));
      last = now;
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(last, greaterThan(0.6));
    await tester.pumpAndSettle();
    expect((await exactPicture(tester)).differencesTo(before), 0);
  });

  testWidgets('A button of an app goes away below the popup', (tester) async {
    Widget popover(Color color) => pictured(
      page(
        StyledPopover.custom(
          morphs: true,
          popoverStyle: Style(
            color: color,
            width: 200,
            height: 200,
            shape: const RoundedRectangleBorder(),
            side: BorderSide.none,
            shadows: const [],
          ),
          buttonBuilder: (context, toggle, isOpen) => GestureDetector(
            onTap: toggle,
            child: const SizedBox.square(
              dimension: 40,
              child: ColoredBox(color: blue),
            ),
          ),
          builder: (context, close) => const SizedBox(),
        ),
        // As in a list, only what changes is painted again.
        isApart: true,
      ),
    );
    Future<List<Color>> film() async => [
      for (var i = 0; isMoving(tester); i++)
        await () async {
          await tester.pump(const Duration(milliseconds: 8));
          return (await exactPicture(tester)).at(buttonOf(tester).center);
        }(),
    ];
    // Nobody ever sees the page through both.
    await tester.pumpWidget(popover(blue));
    await tester.tap(find.byType(GestureDetector).first);
    await tester.pump();
    expect((await film()).toSet(), {blue});
    await tester.pressKey(LogicalKeyboardKey.escape);
    await tester.pumpWidget(const SizedBox());
    // The popup is like a window, so this is only the button.
    await tester.pumpWidget(popover(const Color(0x00000000)));
    final before = buttonOf(tester);
    await tester.tapAt(before.center);
    await tester.pump();
    final opening = [
      for (final color in [blue, ...await film()])
        HSVColor.fromColor(color).saturation,
    ];
    expect(opening[1], opening.first);
    expect(opening.last, lessThan(0.05));
    for (var i = 1; i < opening.length; i++) {
      expect(
        opening[i],
        inInclusiveRange(opening[i - 1] - 0.4, opening[i - 1]),
      );
    }
  });

  testWidgets('What goes on in the button waits while the popup is open', (
    tester,
  ) async {
    const turning = Style(width: 20, height: 20, color: red);
    await tester.pumpWidget(
      page(
        StyledMenuButton(
          morphs: true,
          items: items(),
          child: const StyledContainer(
            style: turning,
            animations: [
              Keyframes([
                Style(),
                Style(turns: 1),
              ], timeline: StyleTimeline.repeat(Duration(seconds: 1))),
            ],
          ),
        ),
      ),
    );
    Future<bool> isMoving() async {
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      return tester.binding.hasScheduledFrame;
    }

    expect(await isMoving(), isTrue);
    await tester.tap(find.byType(StyledMenuButton));
    expect(await isMoving(), isFalse);
    await tester.tap(find.text('New photo'));
    expect(await isMoving(), isTrue);
    expect(log, ['photo']);
  });

  testWidgets('What is in the button only is there once', (tester) async {
    final key = GlobalKey();
    var states = 0;
    await tester.pumpWidget(
      page(
        StyledMenuButton.secondary(
          morphs: true,
          items: items(),
          child: Keeper(
            key: key,
            0,
            builder: (_, _) {
              states++;
              return const Text('More');
            },
          ),
        ),
      ),
    );
    final state = key.currentState;
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('More'), findsOne);
    await tester.tap(note);
    await tester.pumpAndSettle();
    expect(key.currentState, state);
    expect(states, 1);
  });

  testWidgets('A popup goes back to what the button looks like now', (
    tester,
  ) async {
    Future<void> show(Color color, {double size = 56}) => tester.pumpWidget(
      pictured(
        page(
          add(
            style: Style(color: color, width: size, height: size),
          ),
        ),
      ),
    );
    await show(blue);
    await tester.tap(find.byType(StyledMenuButton));
    await tester.pumpAndSettle();
    await show(green, size: 80);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    var last = boxOf(tester);
    while (popup.evaluate().isNotEmpty) {
      last = boxOf(tester);
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(last.size, within(distance: 1, from: const Size(80, 80)));
    final color = (await exactPicture(tester))
        .at(buttonOf(tester).centerLeft + const Offset(12, 0));
    expect(color, green);
  });

  group('A popup that closes', () {
    Future<ValueNotifier<String>> start(WidgetTester tester) async {
      final label = ValueNotifier('All');
      addTearDown(label.dispose);
      await tester.pumpWidget(
        page(
          StyledPopover(
            morphs: true,
            style: const Style(
              color: blue,
              hovered: Style(color: green),
              motion: StyleMotion.none,
            ),
            builder: (context, close) => const Text('Filter'),
            child: ValueListenableBuilder(
              valueListenable: label,
              builder: (context, label, _) => Text(label),
            ),
          ),
        ),
      );
      return label;
    }

    Future<void> openAndClose(WidgetTester tester) async {
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 8));
      }
    }

    testWidgets('follows a button that gets larger', (tester) async {
      final label = await start(tester);
      final small = buttonOf(tester);
      await openAndClose(tester);
      label.value = 'Only the newest ones';
      var last = Rect.zero;
      while (popup.evaluate().isNotEmpty) {
        last = boxOf(tester);
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(buttonOf(tester).width, greaterThan(small.width + 50));
      expect(last, isAt(buttonOf(tester)));
    });

    testWidgets('follows a button that a mouse gets to', (tester) async {
      await start(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await openAndClose(tester);
      Color target() => [
        for (final way in tester.widget<StyledContainer>(box.first).animations)
          ?way.frames.first.color,
      ].single;
      expect(target(), blue);
      await mouse.moveTo(buttonOf(tester).center);
      await tester.pump(const Duration(milliseconds: 8));
      await tester.pump(const Duration(milliseconds: 8));
      expect(target(), green);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('A popup that closes knows about the focus of its button', (
    tester,
  ) async {
    await tester.pumpWidget(
      pictured(
        page(
          add(
            style: const Style(
              focused: Style(outline: BorderSide(color: red, width: 6)),
            ),
          ),
        ),
      ),
    );
    // As soon as it closes, the button has the focus again, and a line.
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    final button = buttonOf(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    final pictures = <Pixels>[];
    while (popup.evaluate().isNotEmpty) {
      pictures.add((await exactPicture(tester)).cut(button.inflate(8)));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await tester.pumpAndSettle();
    final end = (await exactPicture(tester)).cut(button.inflate(8));
    // The line alone would be more than 1,400 of them.
    expect(pictures.last.differencesTo(end), lessThan(600));
  });

  testWidgets('A tap between the items does nothing', (tester) async {
    for (final morphs in [false, true]) {
      await tester.pumpWidget(
        page(
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => log.add('below'),
                child: const SizedBox.expand(),
              ),
              add(
                morphs: morphs,
                menuStyle: const Style(
                  padding: EdgeInsets.all(30),
                  color: Color(0x00000000),
                  shadows: [],
                  side: BorderSide.none,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getTopLeft(note) - const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      expect(note, findsOne, reason: 'Morphs: $morphs');
      await tester.pressKey(LogicalKeyboardKey.escape);
    }
  });

  testWidgets('A tap where the button was only closes a smaller popup', (
    tester,
  ) async {
    for (final morphs in [false, true]) {
      await tester.pumpWidget(
        page(
          alignment: Alignment.topLeft,
          StyledCard(
            onPressed: () => log.add('below'),
            child: StyledPopover(
              morphs: morphs,
              style: const Style(height: 300),
              builder: (_, _) => const Text('Inside'),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = tester.getRect(find.byType(ButtonFrame).at(1));
      expect(button.height, 300);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final popup = find.text('Inside');
      // The popup is shorter, and is above or below all of that otherwise.
      final place = button.center;
      expect(tester.getRect(popup).inflate(30).contains(place), false);
      await tester.tapAt(place);
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(log, isEmpty, reason: 'Morphs: $morphs');
    }
  });

  testWidgets('If the button goes away, so does the popup', (tester) async {
    await tester.pumpWidget(page(add()));
    await tester.tap(find.byType(StyledMenuButton));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpWidget(page(const Text('Nothing')));
    await tester.pumpAndSettle();
    expect(popup, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A popup can be in another one', (tester) async {
    await tester.pumpWidget(
      page(
        StyledPopover.floating(
          icon: plus,
          semanticLabel: 'Add',
          popoverStyle: const Style(width: 260, height: 200),
          builder: (context, close) => Align(
            alignment: Alignment.topLeft,
            child: StyledMenuButton.secondary(
              morphs: true,
              items: items(),
              child: const Text('Kind'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(StyledPopover));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kind'));
    await tester.pumpAndSettle();
    expect(popup, findsNWidgets(2));
    await tester.tap(note);
    await tester.pumpAndSettle();
    expect(log, ['note']);
    expect(popup, findsOne);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(popup, findsNothing);
  });

  group('Whether the button turns into the popup', () {
    Widget all({bool? morphs}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StyledMenuButton(
          morphs: morphs,
          items: items(),
          child: const Text('Menu'),
        ),
        StyledPopover.icon(
          morphs: morphs,
          semanticLabel: 'Popover',
          icon: plus,
          builder: (context, close) => const Text('New note'),
        ),
        StyledMenuButton.custom(
          morphs: morphs,
          items: items(),
          buttonBuilder: (context, toggle, isOpen) =>
              GestureDetector(onTap: toggle, child: const Text('Own')),
        ),
      ],
    );
    Future<void> expectAll(WidgetTester tester, Matcher matcher) async {
      for (final button in [
        find.text('Menu'),
        find.byType(StyledPopover),
        find.text('Own'),
      ]) {
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(note, findsOne);
        expect(popup, matcher);
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        expect(note, findsNothing);
      }
    }

    testWidgets('is up to the app', (tester) async {
      await tester.pumpWidget(page(all()));
      await expectAll(tester, findsNothing);
      await tester.pumpWidget(page(all(morphs: true)));
      await expectAll(tester, findsOne);
    });

    testWidgets('can be in a theme', (tester) async {
      const theme = StyledThemeData(popupsMorph: true);
      await tester.pumpWidget(page(all(), theme: theme));
      await expectAll(tester, findsOne);
      await tester.pumpWidget(page(all(morphs: false), theme: theme));
      await expectAll(tester, findsNothing);
      await tester.pumpWidget(
        page(
          StyledTheme(
            data: const StyledThemeData(popupsMorph: false),
            child: all(),
          ),
          theme: theme,
        ),
      );
      await expectAll(tester, findsNothing);
    });

    testWidgets('is usual for a floating button', (tester) async {
      await tester.pumpWidget(page(add(morphs: false)));
      await tester.tap(find.byType(StyledMenuButton));
      await tester.pumpAndSettle();
      expect(note, findsOne);
      expect(popup, findsNothing);
    });

    testWidgets('has nothing to do with a select', (tester) async {
      await tester.pumpWidget(
        page(
          theme: const StyledThemeData(popupsMorph: true),
          StyledSelect(
            options: const {1: 'Rome', 2: 'Oslo'},
            value: 1,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.tap(find.text('Rome'));
      await tester.pumpAndSettle();
      expect(find.text('Oslo'), findsOne);
      expect(popup, findsNothing);
    });
  });
}

/// Counts how often it is drawn.
class Counting extends CustomPainter {
  int count = 0;

  @override
  void paint(Canvas canvas, Size size) => count++;

  @override
  bool shouldRepaint(Counting oldDelegate) => false;
}
