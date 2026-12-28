import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/spotlight.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/rendering.dart' show OpacityLayer;
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

import 'support/app.dart';
import 'support/seen.dart';

void main() {
  final log = <Object?>[];
  setUp(log.clear);

  final search = GlobalKey(debugLabel: 'search');
  final add = GlobalKey(debugLabel: 'add');

  final some = [
    StyledTourStep(
      target: search,
      title: 'Search',
      message: 'Finds any note by its words.',
    ),
    StyledTourStep(target: add, title: 'A new note'),
    const StyledTourStep(title: 'All set', message: 'Have fun.'),
  ];

  /// A button at the top on the left, and another one at the bottom on the
  /// right.
  final buttons = Stack(
    children: [
      Positioned(
        left: 20,
        top: 20,
        child: StyledButton(
          key: search,
          onPressed: () => log.add('search'),
          child: const Text('Find'),
        ),
      ),
      Positioned(
        right: 20,
        bottom: 20,
        child: StyledButton(
          key: add,
          onPressed: () => log.add('add'),
          style: const Style(shape: StadiumBorder()),
          child: const Text('Add'),
        ),
      ),
    ],
  );

  Widget tour({
    List<StyledTourStep>? steps,
    int? step = 0,
    Style? style,
    Style? titleStyle,
    Color barrierColor = const Color(0x66000000),
    Widget? child,
  }) => Keeper<int?>(
    step,
    builder: (step, onChanged) => StyledTour(
      steps: steps ?? some,
      step: step,
      onStepChanged: (step) {
        log.add(step);
        onChanged(step);
      },
      style: style,
      titleStyle: titleStyle,
      barrierColor: barrierColor,
      child: child ?? buttons,
    ),
  );

  Widget page(
    Widget tour, {
    bool isDark = false,
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    bool disableAnimations = false,
  }) => app(
    tour,
    isDark: isDark,
    theme: theme,
    direction: direction,
    textScale: textScale,
    disableAnimations: disableAnimations,
    isCentered: false,
  );

  final card = find.byType(Surface);

  Future<void> show(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(page);
    await tester.pumpAndSettle();
  }

  Future<void> goTo(WidgetTester tester, int? step) async {
    tester.state<KeeperState<int?>>(find.byType(Keeper<int?>)).set(step);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tapAt(tester.getCenter(find.text(text).last));
    await tester.pumpAndSettle();
  }

  /// What the spotlight paints before the card: how dark the page is, and the
  /// hole with how open that is.
  (double, Path?, double) light(WidgetTester tester) {
    final calls = <(Symbol, List<dynamic>)>[];
    expect(
      find.byType(Spotlight),
      paints..everything((method, arguments) {
        calls.add((method, arguments));
        return true;
      }),
    );
    double opacityOf((Symbol, List<dynamic>) call) =>
        (call.$2[1] as Paint).color.a;
    expect(calls[0].$1, #saveLayer);
    expect(calls[1].$1, #drawRect);
    if (calls[2].$1 != #saveLayer) return (opacityOf(calls[0]), null, 0);
    return (
      opacityOf(calls[0]),
      calls[3].$2.first as Path,
      opacityOf(calls[2]),
    );
  }

  Path holeIn(WidgetTester tester) => light(tester).$2!;

  group('From one step to the next', () {
    testWidgets('Each step has a card, and then there is only the page', (
      tester,
    ) async {
      await show(tester, page(tour(step: null)));
      expect(card, findsNothing);

      await goTo(tester, 0);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Finds any note by its words.'), findsOneWidget);
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      await tap(tester, 'Next');
      expect(find.text('Search'), findsNothing);
      expect(find.text('Finds any note by its words.'), findsNothing);
      expect(find.text('A new note'), findsOneWidget);
      expect(find.text('Step 2 of 3'), findsOneWidget);

      await tap(tester, 'Back');
      expect(find.text('Search'), findsOneWidget);

      await tap(tester, 'Next');
      await tap(tester, 'Next');
      expect(find.text('All set'), findsOneWidget);
      expect(find.text('Next'), findsNothing);

      await tap(tester, 'Done');
      expect(log, [1, 0, 1, 2, null]);
      expect(card, findsNothing);
      expect(find.byType(Spotlight), findsNothing);
    });

    testWidgets('It can be over before the last step', (tester) async {
      await show(tester, page(tour()));
      await tester.tap(find.bySemanticsLabel('Skip'));
      await tester.pumpAndSettle();
      expect(log, [null]);
      expect(card, findsNothing);

      await goTo(tester, 1);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(log, [null, null]);
      expect(card, findsNothing);

      await goTo(tester, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(log, [null, null, null]);
      expect(card, findsNothing);
    });

    testWidgets('There is no way back from the first step', (tester) async {
      await show(tester, page(tour()));
      expect(find.semantics.byLabel('Back'), findsNothing);
      await tap(tester, 'Back');
      expect(log, isEmpty);
      expect(find.text('Search'), findsOneWidget);
    });

    testWidgets('A single step has no number', (tester) async {
      await show(
        tester,
        page(tour(steps: const [StyledTourStep(title: 'New here?')])),
      );
      expect(find.text('Step 1 of 1'), findsNothing);
      await tap(tester, 'Done');
      expect(log, [null]);
    });

    testWidgets('An app can go to any step, and there may be none', (
      tester,
    ) async {
      await show(tester, page(tour(step: 2)));
      expect(find.text('All set'), findsOneWidget);
      await goTo(tester, 0);
      expect(find.text('Search'), findsOneWidget);
      await goTo(tester, 3);
      expect(card, findsNothing);
      await goTo(tester, -1);
      expect(card, findsNothing);
      await goTo(tester, 1);
      expect(find.text('A new note'), findsOneWidget);
      expect(log, isEmpty);
    });

    testWidgets('The steps can change in the meantime', (tester) async {
      await show(tester, page(tour(step: 2)));
      await show(
        tester,
        page(
          tour(
            steps: [
              ...some.take(2),
              const StyledTourStep(title: 'X'),
            ],
          ),
        ),
      );
      expect(find.text('X'), findsOneWidget);
      expect(find.text('Have fun.'), findsNothing);
      await show(tester, page(tour(steps: const [])));
      expect(card, findsNothing);
      await show(tester, page(tour()));
      expect(find.text('All set'), findsOneWidget);
    });

    testWidgets('Nobody can use the page until it is over', (tester) async {
      await show(tester, page(tour()));
      await tap(tester, 'Find');
      await tap(tester, 'Add');
      expect(log, isEmpty);
      await goTo(tester, null);
      await tap(tester, 'Find');
      expect(log, ['search']);
    });

    testWidgets('It goes away smoothly, and nothing in it works any more', (
      tester,
    ) async {
      await show(tester, page(tour()));
      expect(light(tester).$1, 1);
      await tester.tapAt(tester.getCenter(find.text('Next')));
      await goTo(tester, 2);
      log.clear();

      await tester.tapAt(tester.getCenter(find.text('Done')));
      var before = 1.0;
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        final (opacity, _, _) = light(tester);
        expect(opacity, inExclusiveRange(0.2, i == 0 ? 1.0001 : before));
        before = opacity;
      }
      await tester.tapAt(tester.getCenter(find.text('Done')));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(log, [null]);
      expect(card, findsNothing);
    });

    testWidgets('It can come back while it goes away', (tester) async {
      await show(tester, page(tour()));
      final kept = tester.state<KeeperState<int?>>(find.byType(Keeper<int?>));
      kept.set(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final (before, _, _) = light(tester);
      expect(before, lessThan(0.95));
      kept.set(1);
      await tester.pump();
      expect(light(tester).$1, closeTo(before, 0.01));
      await tester.pumpAndSettle();
      expect(light(tester).$1, 1);
      expect(find.text('A new note'), findsOneWidget);
    });

    testWidgets('The page keeps its state', (tester) async {
      await show(
        tester,
        page(tour(step: null, child: const StyledTextField(labelText: 'Name'))),
      );
      await tester.enterText(find.byType(EditableText), 'Ada');
      await goTo(tester, 2);
      await goTo(tester, null);
      expect(find.text('Ada'), findsOneWidget);
    });
  });
  group('The hole', () {
    /// The box of a button, without the space that a finger needs.
    Rect boxOf(WidgetTester tester, String text) => tester.getRect(
      find
          .ancestor(of: find.text(text), matching: find.byType(StyledContainer))
          .first,
    );

    testWidgets('It has the shape of what is there', (tester) async {
      await show(tester, page(tour()));
      final box = boxOf(tester, 'Find');
      var hole = holeIn(tester);
      expect(hole.getBounds(), rectMoreOrLessEquals(box));
      // Its corners are a little round.
      expect(hole.contains(box.topLeft + const Offset(1, 1)), isFalse);
      expect(hole.contains(box.topLeft + const Offset(4, 4)), isTrue);

      await goTo(tester, 1);
      final other = boxOf(tester, 'Add');
      hole = holeIn(tester);
      expect(hole.getBounds(), rectMoreOrLessEquals(other));
      // This one has the shape of a pill.
      expect(hole.contains(other.topLeft + const Offset(4, 4)), isFalse);
    });

    testWidgets('It knows the shape of anything', (tester) async {
      final key = GlobalKey();
      Future<(bool, bool)> cornersOf(Widget child, {ShapeBorder? shape}) async {
        await show(
          tester,
          page(
            tour(
              steps: [StyledTourStep(target: key, title: 'A', shape: shape)],
              child: Center(
                child: SizedBox.square(key: key, dimension: 100, child: child),
              ),
            ),
          ),
        );
        final hole = holeIn(tester), box = tester.getRect(find.byKey(key));
        expect(hole.getBounds(), rectMoreOrLessEquals(box));
        return (
          hole.contains(box.topLeft + const Offset(1, 1)),
          hole.contains(box.topLeft + const Offset(12, 12)),
        );
      }

      const child = SizedBox.expand();
      const square = (true, true);
      const slightlyRound = (false, true);
      const circle = (false, false);
      expect(await cornersOf(child), slightlyRound);
      expect(
        await cornersOf(child, shape: const RoundedRectangleBorder()),
        square,
      );
      expect(await cornersOf(child, shape: const CircleBorder()), circle);
      expect(await cornersOf(const ClipOval(child: child)), circle);
      expect(
        await cornersOf(
          const ColoredBox(
            color: green,
            child: ClipOval(child: child),
          ),
        ),
        square,
      );
      expect(
        await cornersOf(
          const DecoratedBox(
            decoration: BoxDecoration(color: green),
            child: ClipOval(child: child),
          ),
        ),
        square,
      );
      expect(
        await cornersOf(
          const StyledContainer(
            style: Style(color: green),
            child: ClipOval(child: child),
          ),
        ),
        square,
      );
      expect(await cornersOf(const ClipRRect(child: child)), square);
      expect(
        await cornersOf(
          const Padding(
            padding: EdgeInsets.zero,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle),
              child: Text('A'),
            ),
          ),
        ),
        circle,
      );
      expect(
        await cornersOf(
          const DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            child: child,
          ),
        ),
        slightlyRound,
      );
      expect(
        await cornersOf(
          const DecoratedBox(
            decoration: ShapeDecoration(shape: StadiumBorder()),
            child: child,
          ),
        ),
        circle,
      );
      expect(
        await cornersOf(
          const PhysicalShape(
            clipper: ShapeBorderClipper(shape: CircleBorder()),
            color: green,
            child: child,
          ),
        ),
        circle,
      );
      // It is that of the state that something is in.
      expect(
        await cornersOf(
          const StyledContainer(
            states: {WidgetState.selected},
            style: Style(
              shape: RoundedRectangleBorder(),
              selected: Style(shape: CircleBorder()),
            ),
            child: child,
          ),
        ),
        circle,
      );
      // Several things in there have a shape, but not all of it.
      expect(
        await cornersOf(
          const Row(
            children: [
              ClipOval(child: SizedBox.square(dimension: 20)),
              ClipOval(child: SizedBox.square(dimension: 20)),
            ],
          ),
        ),
        slightlyRound,
      );
    });

    testWidgets('It leaves out a margin', (tester) async {
      final key = GlobalKey();
      await show(
        tester,
        page(
          tour(
            steps: [StyledTourStep(target: key, title: 'A')],
            child: Align(
              alignment: Alignment.topLeft,
              child: StyledContainer(
                key: key,
                style: const Style(
                  margin: EdgeInsetsDirectional.only(start: 40, top: 30),
                  width: 50,
                  height: 20,
                  shape: StadiumBorder(),
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        holeIn(tester).getBounds(),
        rectMoreOrLessEquals(const Rect.fromLTWH(40, 30, 50, 20)),
      );
    });

    testWidgets('It is at the right place in an app that is scaled', (
      tester,
    ) async {
      await tester.pumpWidget(
        Transform.scale(
          scale: 0.5,
          alignment: Alignment.topLeft,
          child: page(tour(step: 1)),
        ),
      );
      await tester.pumpAndSettle();
      final all = tester.getRect(find.byType(Spotlight));
      final box = boxOf(tester, 'Add');
      expect(all.size, const Size(400, 300));
      expect(
        holeIn(tester).getBounds(),
        rectMoreOrLessEquals(
          Rect.fromLTRB(
            box.left * 2,
            box.top * 2,
            box.right * 2,
            box.bottom * 2,
          ),
          epsilon: 0.01,
        ),
      );
    });

    testWidgets('It moves to the next target and gets its shape', (
      tester,
    ) async {
      await show(tester, page(tour()));
      final from = holeIn(tester).getBounds();
      await tester.tapAt(tester.getCenter(find.text('Next')));
      await tester.pump();
      var before = from;
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final (_, hole, opacity) = light(tester);
        final now = hole!.getBounds();
        expect(opacity, 1);
        expect(now.left, greaterThan(before.left - 0.01));
        expect(now.top, greaterThan(before.top - 0.01));
        // It doesn't jump.
        expect(now.top - before.top, lessThan(200));
        before = now;
      }
      expect(before.top, greaterThan(from.top + 50));
      await tester.pumpAndSettle();
      expect(
        holeIn(tester).getBounds(),
        rectMoreOrLessEquals(boxOf(tester, 'Add')),
      );
    });

    testWidgets('It closes at its place if there is no other target', (
      tester,
    ) async {
      await show(tester, page(tour(step: 1)));
      final place = holeIn(tester).getBounds();
      await tester.tapAt(tester.getCenter(find.text('Next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final (_, hole, opacity) = light(tester);
      expect(hole!.getBounds(), rectMoreOrLessEquals(place));
      expect(opacity, inExclusiveRange(0.05, 0.95));
      await tester.pumpAndSettle();
      expect(light(tester).$2, isNull);

      // On the way back, it opens there.
      await tester.tapAt(tester.getCenter(find.text('Back')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final (_, again, back) = light(tester);
      expect(again!.getBounds(), rectMoreOrLessEquals(place));
      expect(back, inExclusiveRange(0.05, 0.95));
    });

    testWidgets('It stays with a target that moves by itself', (tester) async {
      final key = GlobalKey();
      Widget at(double left) => page(
        tour(
          steps: [StyledTourStep(target: key, title: 'A')],
          child: Stack(
            children: [
              AnimatedPositioned(
                left: left,
                top: 100,
                duration: const Duration(milliseconds: 100),
                child: SizedBox(key: key, width: 80, height: 40),
              ),
            ],
          ),
        ),
      );
      await show(tester, at(200));
      final beside = tester.getRect(card).left;
      await tester.pumpWidget(at(300));
      await tester.pump(const Duration(milliseconds: 50));
      // One frame later than the first one that it moves in.
      await tester.pump(const Duration(milliseconds: 10));
      final place = tester.getRect(find.byKey(key));
      expect(place.left, inExclusiveRange(210, 290));
      expect(holeIn(tester).getBounds(), rectMoreOrLessEquals(place));
      expect(
        tester.getRect(card).left - beside,
        moreOrLessEquals(place.left - 200),
      );
      await tester.pumpAndSettle();
      expect(holeIn(tester).getBounds().left, 300);
    });

    testWidgets('The target may be there later, or never', (tester) async {
      final key = GlobalKey();
      Widget withTarget(bool isThere) => page(
        tour(
          steps: [StyledTourStep(target: key, title: 'A')],
          child: Align(
            alignment: Alignment.topLeft,
            child: isThere ? SizedBox(key: key, width: 90, height: 40) : null,
          ),
        ),
      );
      await show(tester, withTarget(false));
      final middle = tester.getRect(card);
      expect(middle.center, const Offset(400, 300));
      expect(light(tester).$2, isNull);

      await tester.pumpWidget(withTarget(true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(light(tester).$3, inExclusiveRange(0.05, 0.95));
      expect(tester.getRect(card).top, inExclusiveRange(54, middle.top));
      await tester.pumpAndSettle();
      expect(tester.getRect(card).topLeft, const Offset(16, 54));

      await show(tester, withTarget(false));
      expect(tester.getRect(card), middle);
    });
  });
  group('The card', () {
    /// A page with one target at this [place].
    Widget around(
      Rect place, {
      required RawPopoverPlacement placement,
      TextDirection direction = TextDirection.ltr,
      Style? style,
    }) {
      final key = GlobalKey();
      return page(
        direction: direction,
        tour(
          style: style,
          steps: [
            StyledTourStep(target: key, title: 'A', placement: placement),
          ],
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: place,
                child: SizedBox(key: key),
              ),
            ],
          ),
        ),
      );
    }

    const middle = Rect.fromLTWH(350, 280, 100, 40);

    testWidgets('It is on any side of the target', (tester) async {
      Future<Rect> at(
        RawPopoverSide side, {
        RawPopoverAlign align = RawPopoverAlign.center,
        TextDirection direction = TextDirection.ltr,
      }) async {
        await tester.pumpWidget(const SizedBox());
        await show(
          tester,
          around(
            middle,
            direction: direction,
            placement: RawPopoverPlacement(side: side, align: align, gap: 10),
            style: const Style(width: 200),
          ),
        );
        return tester.getRect(card);
      }

      // The hole has a space of 6 around the target.
      final below = await at(RawPopoverSide.below);
      expect(below.topCenter, const Offset(400, 336));
      final above = await at(RawPopoverSide.above);
      expect(above.bottomCenter, const Offset(400, 264));
      final start = await at(RawPopoverSide.start);
      expect(start.centerRight, const Offset(334, 300));
      final end = await at(RawPopoverSide.end);
      expect(end.centerLeft, const Offset(466, 300));

      const rtl = TextDirection.rtl;
      expect(await at(RawPopoverSide.start, direction: rtl), end);
      expect(await at(RawPopoverSide.end, direction: rtl), start);

      final atStart = await at(
        RawPopoverSide.below,
        align: RawPopoverAlign.start,
      );
      expect(atStart.topLeft, const Offset(344, 336));
      final atEnd = await at(RawPopoverSide.below, align: RawPopoverAlign.end);
      expect(atEnd.topRight, const Offset(456, 336));
      expect(
        await at(
          RawPopoverSide.below,
          align: RawPopoverAlign.start,
          direction: rtl,
        ),
        atEnd,
      );
      final beside = await at(RawPopoverSide.end, align: RawPopoverAlign.start);
      expect(beside.topLeft, const Offset(466, 274));
    });

    testWidgets('It goes to a side with enough space', (tester) async {
      Future<Rect> of(Rect place, {bool flip = true}) async {
        await tester.pumpWidget(const SizedBox());
        await show(
          tester,
          around(
            place,
            placement: RawPopoverPlacement(gap: 10, margin: 20, flip: flip),
            style: const Style(width: 200),
          ),
        );
        return tester.getRect(card);
      }

      // Above it.
      final low = await of(const Rect.fromLTWH(300, 500, 100, 40));
      expect(low.bottomLeft, const Offset(294, 484));
      // Beside it, where the letters go to.
      final high = await of(const Rect.fromLTWH(300, 50, 100, 500));
      expect(high.topLeft, const Offset(416, 44));
      final right = await of(const Rect.fromLTWH(600, 50, 100, 500));
      expect(right.topRight, const Offset(584, 44));
      // There is no space at all, so it covers a part of it, and it is always
      // inside of the window.
      const window = Rect.fromLTRB(20, 20, 780, 580);
      final large = await of(const Rect.fromLTWH(50, 30, 700, 500));
      expect(large.bottom, 580);
      expect(window.expandToInclude(large), window);
      // It only goes somewhere else if it may.
      final fixed = await of(
        const Rect.fromLTWH(700, 500, 100, 40),
        flip: false,
      );
      expect(fixed.bottomRight, const Offset(780, 580));
    });

    testWidgets('It moves to its next place without a jump', (tester) async {
      await show(tester, page(tour()));
      final kept = tester.state<KeeperState<int?>>(find.byType(Keeper<int?>));
      final first = tester.getRect(card).topLeft;
      var before = first;
      Future<void> follow(int frames) async {
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 8));
          final now = tester.getRect(card).topLeft;
          expect((now - before).distance, lessThan(80));
          before = now;
        }
      }

      kept.set(1);
      await follow(8);
      expect(before.dy, greaterThan(first.dy + 50));
      // On the way to one step comes another one.
      kept.set(2);
      await follow(6);
      kept.set(0);
      await follow(100);
      expect(before, first);
    });

    testWidgets('With less motion, it fades out and in again', (tester) async {
      tester.wantLessMotion();
      await show(tester, page(tour()));
      final first = tester.getRect(card);
      double opacity() {
        final all = tester.renderObject(find.byType(Spotlight)).debugLayer!;
        final last = all.lastChild;
        return last is OpacityLayer ? last.alpha! / 255 : 1;
      }

      await tester.tapAt(tester.getCenter(find.text('Next')));
      await tester.pump();
      final places = <double>{};
      var lowest = 1.0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 8));
        final now = opacity();
        if (now < lowest) lowest = now;
        places.add(tester.getRect(card).left);
        final hole = light(tester).$2!.getBounds();
        expect(hole.left == 20 || hole.right == 780, isTrue);
      }
      await tester.pumpAndSettle();
      expect(lowest, lessThan(0.35));
      // It was only at its old place, and then at its new one.
      expect(places.length, 2);
      expect(places.first, first.left);
      expect(places.last, greaterThan(first.left));
      expect(opacity(), 1);
    });

    testWidgets('Without any motion, it is there at once', (tester) async {
      await show(tester, page(tour(), disableAnimations: true));
      await tester.tapAt(tester.getCenter(find.text('Next')));
      await tester.pump();
      await tester.pump();
      expect(find.text('A new note'), findsOneWidget);
      expect(find.text('Search'), findsNothing);
      expect(tester.getRect(card).right, 784);
      expect(tester.hasRunningAnimations, isFalse);
      tester.state<KeeperState<int?>>(find.byType(Keeper<int?>)).set(null);
      await tester.pump();
      await tester.pump();
      expect(tester.visibilityOf(find.text('A new note')), 0);
      expect(light(tester).$1, 0);
      await tester.pump();
      expect(card, findsNothing);
    });

    testWidgets('It fits on a small phone with large letters', (tester) async {
      tester.resize(const Size(320, 480));
      final long = 'Finds any note by its words. ' * 12;
      await show(
        tester,
        page(
          textScale: 2,
          tour(
            steps: [
              StyledTourStep(target: search, title: 'Search', message: long),
              const StyledTourStep(title: 'All set'),
            ],
          ),
        ),
      );
      const window = Rect.fromLTRB(16, 16, 304, 464);
      final place = tester.getRect(card);
      expect(window.expandToInclude(place), window);
      final next = tester.getRect(find.text('Next'));
      expect(place.expandToInclude(next), place);

      // The rest of the message can be reached with a finger, and with keys.
      final text = find.text(long);
      final top = tester.getRect(text).top;
      await tester.dragFrom(const Offset(160, 160), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(tester.getRect(text).top, lessThan(top - 50));
      expect(tester.getRect(find.text('Next')), next);
      final now = tester.getRect(text).top;
      await tester.pressKey(LogicalKeyboardKey.pageDown);
      expect(tester.getRect(text).top, lessThan(now - 50));
      await tap(tester, 'Next');
      expect(log, [1]);
    });

    testWidgets('It leaves out a notch and a keyboard', (tester) async {
      tester.resize(const Size(400, 600));
      await show(tester, page(tour(step: 2)));
      expect(tester.getRect(card).center, const Offset(200, 300));

      tester.view
        ..padding = const FakeViewPadding(top: 40, left: 60)
        ..viewInsets = const FakeViewPadding(bottom: 200);
      await tester.pumpAndSettle();
      expect(tester.getRect(card).center, const Offset(230, 220));
      // The space for the notch isn't in the card, too.
      final title = tester.getRect(find.text('All set'));
      expect(title.top - tester.getRect(card).top, lessThan(30));

      // The phone has been turned the other way.
      tester.view
        ..padding = const FakeViewPadding(right: 60)
        ..viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      final place = tester.getRect(card);
      expect(place.center, const Offset(170, 300));
      expect(
        tester.getRect(find.byType(StyledIconButton)).right,
        greaterThan(place.right - 30),
      );
    });

    testWidgets('A list scrolls to its target', (tester) async {
      final far = GlobalKey();
      Widget list(double top) => page(
        tour(
          step: null,
          steps: [StyledTourStep(target: far, title: 'A')],
          child: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(height: top),
                SizedBox(key: far, width: 80, height: 40),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      double offset() => tester
          .state<ScrollableState>(
            find.ancestor(
              of: find.byKey(far),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;

      await tester.pumpWidget(list(1000));
      await goTo(tester, 0);
      final place = tester.getRect(find.byKey(far));
      expect(place.top, inInclusiveRange(20, 300));
      expect(holeIn(tester).getBounds(), rectMoreOrLessEquals(place));
      expect(
        tester.getRect(card).top,
        moreOrLessEquals(place.bottom + 14, epsilon: 0.01),
      );
      await goTo(tester, null);

      // It stays where it is if there is enough space.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(list(100));
      await goTo(tester, 0);
      expect(offset(), 0);
    });

    testWidgets('It goes straight to where a list will show its target', (
      tester,
    ) async {
      tester.resize(const Size(400, 600));
      final keys = [GlobalKey(), GlobalKey(), GlobalKey()];
      await show(
        tester,
        page(
          tour(
            steps: [
              for (final key in keys) StyledTourStep(target: key, title: 'A'),
            ],
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final key in keys) ...[
                    SizedBox(key: key, width: 80, height: 40),
                    const SizedBox(height: 1200),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
      Rect placeOf(int step) => tester.getRect(find.byKey(keys[step]));
      final kept = tester.state<KeeperState<int?>>(find.byType(Keeper<int?>));

      kept.set(1);
      await tester.pump();
      var before = holeIn(tester).getBounds().top;
      expect(before, 0);
      var frames = 0;
      while (tester.hasRunningAnimations && frames < 200) {
        await tester.pump(const Duration(milliseconds: 8));
        final now = holeIn(tester).getBounds().top;
        // It neither turns around, nor does it jump.
        expect(now - before, inInclusiveRange(-0.5, 25));
        // It gets there together with the target.
        if (now > 100) expect(placeOf(1).top - now, lessThan(400));
        before = now;
        frames++;
      }
      final end = placeOf(1);
      expect(end.top, inInclusiveRange(100, 150));
      expect(before, moreOrLessEquals(end.top, epsilon: 0.01));
      expect(
        tester.getRect(card).top,
        moreOrLessEquals(end.bottom + 14, epsilon: 0.01),
      );

      // Somebody can be faster than the list.
      kept.set(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      kept.set(0);
      await tester.pumpAndSettle();
      expect(placeOf(0).top, 0);
      expect(holeIn(tester).getBounds(), placeOf(0));
      expect(tester.getRect(card).top, moreOrLessEquals(54, epsilon: 0.01));
    });

    testWidgets('Only a list that has to scroll does that', (tester) async {
      final key = GlobalKey();
      final across = ScrollController(), along = ScrollController();
      addTearDown(across.dispose);
      addTearDown(along.dispose);
      Widget inLists({required double left, required double top}) => page(
        tour(
          steps: [StyledTourStep(target: key, title: 'A')],
          child: SingleChildScrollView(
            controller: along,
            child: Column(
              children: [
                SizedBox(height: top),
                SingleChildScrollView(
                  controller: across,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      SizedBox(width: left),
                      SizedBox(key: key, width: 80, height: 40),
                      const SizedBox(width: 2000),
                    ],
                  ),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      await show(tester, inLists(left: 600, top: 1500));
      expect((across.offset, along.offset > 1000), (0, true));
      await tester.pumpWidget(const SizedBox());
      await show(tester, inLists(left: 1500, top: 50));
      expect((across.offset > 700, along.offset), (true, 0));
      expect(
        holeIn(tester).getBounds(),
        rectMoreOrLessEquals(tester.getRect(find.byKey(key))),
      );
    });

    testWidgets('A hole stays inside of a list', (tester) async {
      final key = GlobalKey();
      await show(
        tester,
        page(
          tour(
            steps: [StyledTourStep(target: key, title: 'A')],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 100),
              child: ListView(
                children: [
                  const SizedBox(height: 50),
                  SizedBox(key: key, height: 1000),
                ],
              ),
            ),
          ),
        ),
      );
      final hole = holeIn(tester).getBounds();
      expect((hole.top, hole.bottom), (100, 500));
    });

    testWidgets('A list also scrolls to make space for it', (tester) async {
      tester.resize(const Size(400, 400));
      final large = GlobalKey();
      await show(
        tester,
        page(
          tour(
            steps: [StyledTourStep(target: large, title: 'A')],
            child: ListView(
              children: [
                const SizedBox(height: 120),
                SizedBox(key: large, height: 160),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      final place = tester.getRect(find.byKey(large));
      expect(place.top, lessThan(120));
      expect(tester.getRect(card).top, greaterThan(place.bottom));
    });
  });

  group('Keys and screen readers', () {
    String? focused() {
      final context = primaryFocus?.context;
      if (context == null) return null;
      String? found;
      void visit(Element element) {
        if (found != null) return;
        if (element.widget case Text(:final data?)) found = data;
        element.visitChildren(visit);
      }

      visit(context as Element);
      return found;
    }

    testWidgets('The focus is always on what comes next', (tester) async {
      await show(tester, page(tour(step: null)));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(), 'Add');

      await goTo(tester, 0);
      expect(focused(), 'Next');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, [1]);
      expect(focused(), 'Next');

      // It stays in the card.
      final seen = <String?>{};
      for (var i = 0; i < 7; i++) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        seen.add(focused());
      }
      // The cross has no text.
      expect(seen, {'Next', 'Back', null});

      while (focused() != 'Back') {
        await tester.pressKey(LogicalKeyboardKey.tab);
      }
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, [1, 0]);
      // There is no way back any more.
      expect(focused(), 'Next');

      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(focused(), 'Done');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(card, findsNothing);
      expect(focused(), 'Add');
    });

    testWidgets('A screen reader hears a step, and not the page', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.resize(const Size(800, 600));
      await show(tester, page(tour(step: null)));
      expect(find.semantics.byLabel('Find'), findsOne);
      tester.takeAnnouncements();

      await goTo(tester, 0);
      expect(find.semantics.byLabel('Find'), findsNothing);
      expect(
        [for (final said in tester.takeAnnouncements()) said.message],
        ['Search, Step 1 of 3'],
      );
      expect(
        tester.heard('Search, Step 1 of 3'),
        isSemantics(namesRoute: true, scopesRoute: true),
      );
      expect(tester.heard('Search'), isSemantics(isHeader: true));
      for (final button in ['Next', 'Skip']) {
        expect(
          tester.heard(button),
          isSemantics(isButton: true, hasTapAction: true),
        );
      }
      expect(find.semantics.byLabel('Back'), findsNothing);

      final node = tester.heard('Next'), before = _placeOf(node);
      tester.semantics.tap(find.semantics.byLabel('Next'));
      await tester.pumpAndSettle();
      expect(
        [for (final said in tester.takeAnnouncements()) said.message],
        ['A new note, Step 2 of 3'],
      );
      expect(find.semantics.byLabel('Search'), findsNothing);
      // It knows where everything is now.
      final now = _placeOf(tester.heard('Next'));
      expect(now.top, greaterThan(before.top + 100));
      expect(now.contains(tester.getCenter(find.text('Next'))), isTrue);

      await goTo(tester, null);
      expect(find.semantics.byLabel('Find'), findsOne);
      semantics.dispose();
    });
  });

  group('Styles', () {
    testWidgets('Every part has a style, also in the theme', (tester) async {
      await show(
        tester,
        page(
          theme: const StyledThemeData(
            tour: Style(color: green, padding: EdgeInsets.all(30)),
            tourTitle: Style(textStyle: TextStyle(fontSize: 20)),
          ),
          tour(
            step: 2,
            style: const Style(color: yellow),
            titleStyle: const Style(textStyle: TextStyle(color: red)),
            barrierColor: const Color(0x80102030),
          ),
        ),
      );
      final look = tester.widget<Surface>(card).look;
      expect(look.color, yellow);
      expect(look.padding, const EdgeInsets.all(30));
      final title = tester.textStyleOf('All set');
      expect((title.fontSize, title.color), (20, red));
      expect(
        find.byType(Spotlight),
        paints..rect(color: const Color(0x80102030)),
      );
    });

    testWidgets('A style also says where the card is', (tester) async {
      await show(
        tester,
        page(
          tour(
            step: 2,
            style: const Style(
              width: 300,
              margin: EdgeInsets.all(40),
              selfAlignment: AlignmentDirectional.bottomEnd,
            ),
          ),
        ),
      );
      expect(tester.getRect(card).bottomRight, const Offset(760, 560));
      expect(tester.getRect(card).width, 300);
      // Beside a target, the margin counts, too.
      await goTo(tester, 0);
      expect(tester.getRect(card).left, 40);
    });

    testWidgets('It has the texts of a page that is in it', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: tour(child: Scaffold(body: buttons)),
        ),
      );
      await tester.pumpAndSettle();
      final text = tester.textStyleOf('Finds any note by its words.');
      expect(text.decoration, isNot(TextDecoration.underline));
      expect(text.color, isNot(const Color(0xD0FF0000)));
      expect(contrast(text.color!, const Color(0xFFFFFFFF)), greaterThan(7));
    });
  });
}

/// Where something is in the window for a screen reader.
Rect _placeOf(SemanticsNode node) {
  var place = node.rect;
  for (SemanticsNode? part = node; part != null; part = part.parent) {
    if (part.transform case final transform?) {
      place = MatrixUtils.transformRect(transform, place);
    }
  }
  return place;
}
