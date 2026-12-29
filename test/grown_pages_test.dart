// Pages that grow out of a card, along with everything that an app can do with
// its pages. And fingers that pull at a page or a sheet.

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/grown.dart';
import 'support/pixels.dart';
import 'support/seen.dart';

void main() {
  const window = Size(400, 700), screen = Rect.fromLTWH(0, 0, 400, 700);
  final next = find.text('Next');
  final openPage = growing['A page']!;

  /// Moves a finger in some frames, and looks at each of them.
  Future<void> move(
    WidgetTester tester,
    TestGesture finger,
    Offset far, {
    int frames = 12,
    required Duration from,
    void Function()? look,
  }) async {
    for (var i = 1; i <= frames; i++) {
      await finger.moveBy(
        far / frames.toDouble(),
        timeStamp: from + Duration(milliseconds: 16 * i),
      );
      await tester.pump(const Duration(milliseconds: 16));
      look?.call();
    }
  }

  /// It goes back into the card from where it is, and maybe [straight] there.
  /// Nothing jumps on the way.
  void expectGoesBack(List<Rect> way, Rect start, {bool straight = false}) {
    expect(way.length, greaterThan(5));
    expect((way.last.center - start.center).distance, lessThan(8));
    expect(way.last.width, closeTo(start.width, 8));
    final all = start.center - way.first.center;
    for (var i = 1; i < way.length; i++) {
      final step = (way[i].center - way[i - 1].center).distance;
      expect(step, lessThan(120), reason: '$i of $way');
      if (!straight) continue;
      final part = way[i].center - way.first.center;
      final beside = (part.dx * all.dy - part.dy * all.dx) / all.distance;
      expect(beside, closeTo(0, 2), reason: '$i of $way');
    }
  }

  group('A finger that goes back on an iPhone', () {
    final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

    Future<(Pixels, Rect)> open(WidgetTester tester) async {
      tester.resize(window);
      await tester.pumpWidget(
        pageWith((context) => cardThat(() => openPage(context, morphs: true))),
      );
      final before = await exactPicture(tester);
      final start = tester.openerOf(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(tester.grownRect, screen);
      return (before, start);
    }

    testWidgets('puts the page into its card', (tester) async {
      final (before, start) = await open(tester);
      final finger = await tester.startGesture(const Offset(4, 350));
      var last = screen;
      await move(
        tester,
        finger,
        const Offset(220, 0),
        from: Duration.zero,
        look: () {
          final box = tester.grownRect;
          expect(box.width, lessThanOrEqualTo(last.width));
          expect(box.width, greaterThan(last.width - 60));
          last = box;
        },
      );
      // As long as the finger is there, it is somewhere on its way.
      expect(last.width, lessThan(360));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.grownRect, last);

      await finger.up(timeStamp: const Duration(milliseconds: 192));
      expectGoesBack(
        [last, ...await tester.followBox()],
        start,
        straight: true,
      );
      expect(inside, findsNothing);
      expect((await exactPicture(tester)).differencesTo(before), 0);
    }, variant: iPhone);

    testWidgets('can let go of it anywhere', (tester) async {
      final (before, start) = await open(tester);
      for (final far in [230.0, 320.0, 390.0]) {
        final finger = await tester.startGesture(const Offset(4, 350));
        await move(
          tester,
          finger,
          Offset(far, 0),
          frames: 20,
          from: Duration.zero,
        );
        final last = tester.grownRect;
        await finger.up(timeStamp: const Duration(milliseconds: 320));
        final way = [last, ...await tester.followBox()];
        expect(way.length, greaterThan(15), reason: '$far');
        expectGoesBack(way, start, straight: true);
        expect(inside, findsNothing);
        expect((await exactPicture(tester)).differencesTo(before), 0);
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(tester.grownRect, screen);
      }
    }, variant: iPhone);

    testWidgets('can also let go of it too early', (tester) async {
      final (before, start) = await open(tester);
      final finger = await tester.startGesture(const Offset(4, 350));
      await move(tester, finger, const Offset(90, 0), from: Duration.zero);
      final far = tester.grownRect;
      expect(far.width, lessThan(400));
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up(timeStamp: const Duration(milliseconds: 500));
      final way = await tester.followBox();
      for (final box in way) {
        expect(box.width, greaterThanOrEqualTo(far.width - 0.1));
      }
      expect(tester.grownRect, screen);
      expect(inside, findsOne);

      // After that, all is as before.
      tester.close();
      await tester.pump();
      expectGoesBack(await tester.followBox(), start);
      expect((await exactPicture(tester)).differencesTo(before), 0);
    }, variant: iPhone);

    testWidgets('pushes the page away if there is no card any more', (
      tester,
    ) async {
      tester.resize(window);
      final isThere = ValueNotifier(true);
      addTearDown(isThere.dispose);
      await tester.pumpWidget(
        pageWith(
          (context) => ValueListenableBuilder(
            valueListenable: isThere,
            builder: (_, isThere, _) => isThere
                ? cardThat(() => openPage(context, morphs: true))
                : const SizedBox(width: 150, height: 100),
          ),
        ),
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      isThere.value = false;
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(const Offset(4, 350));
      await move(tester, finger, const Offset(220, 0), from: Duration.zero);
      expect(tester.grownRect.width, 400);
      expect(tester.grownRect.left, greaterThan(150));
      await finger.up(timeStamp: const Duration(milliseconds: 192));
      for (final box in await tester.followBox()) {
        expect(box.width, 400);
      }
      expect(inside, findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: iPhone);
  });

  group('A finger can pull at', () {
    for (final (name, far) in [
      ('A bottom sheet', const Offset(0, 120)),
      ('A sheet with heights', const Offset(0, 120)),
      ('A side sheet', const Offset(120, 0)),
    ]) {
      final open = growing[name]!, what = name.toLowerCase();

      testWidgets('$what, and it goes back into its card from there', (
        tester,
      ) async {
        tester.resize(window);
        await tester.pumpWidget(
          pageWith((context) => cardThat(() => open(context, morphs: true))),
        );
        final before = await exactPicture(tester);
        final start = tester.openerOf(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        final end = tester.grownRect;

        final finger = await tester.startGesture(
          tester.getCenter(find.text('Title')),
        );
        await move(tester, finger, far, from: Duration.zero);
        // It is as large as before, and has gone along with the finger.
        final there = tester.grownRect;
        expect(there.width, closeTo(end.width, 0.1));
        expect(
          (there.topLeft - end.topLeft).distance,
          inInclusiveRange(60, 121),
        );
        // It lets go of it with some speed.
        await finger.moveBy(
          far / 4,
          timeStamp: const Duration(milliseconds: 208),
        );
        await finger.up(timeStamp: const Duration(milliseconds: 208));
        expectGoesBack([there, ...await tester.followBox()], start);
        expect(inside, findsNothing);
        expect((await exactPicture(tester)).differencesTo(before), 0);
      });

      testWidgets('$what, and let go of it too early', (tester) async {
        tester.resize(window);
        await tester.pumpWidget(
          pageWith((context) => cardThat(() => open(context, morphs: true))),
        );
        await tester.tap(card);
        await tester.pumpAndSettle();
        final end = tester.grownRect;
        final finger = await tester.startGesture(
          tester.getCenter(find.text('Title')),
        );
        await move(tester, finger, far / 3, from: Duration.zero);
        expect(tester.grownRect, isNot(isAt(end)));
        await tester.pump(const Duration(milliseconds: 300));
        await finger.up(timeStamp: const Duration(milliseconds: 500));
        for (final box in await tester.followBox()) {
          expect(box.size, within(distance: 0.1, from: end.size));
        }
        expect(tester.grownRect, isAt(end));
        expect(inside, findsOne);
      });

      testWidgets('$what that is still on its way', (tester) async {
        tester.resize(window);
        await tester.pumpWidget(
          pageWith((context) => cardThat(() => open(context, morphs: true))),
        );
        final start = tester.openerOf(card);
        await tester.tap(card);
        await tester.pump();
        for (var i = 0; i < 9; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        final box = tester.grownRect;
        final finger = await tester.startGesture(box.topCenter + far / 6);
        await move(tester, finger, far, from: Duration.zero);
        await finger.moveBy(
          far / 2,
          timeStamp: const Duration(milliseconds: 208),
        );
        await finger.up(timeStamp: const Duration(milliseconds: 208));
        final there = tester.grownRect;
        final way = [there, ...await tester.followBox()];
        if (inside.evaluate().isEmpty) expectGoesBack(way, start);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('A page can also grow', () {
    /// A second page with something else to open.
    Widget second(void Function(BuildContext context) open) => Builder(
      builder: (context) => Align(
        alignment: const Alignment(0, 0.6),
        child: StyledButton(
          onPressed: () => open(context),
          child: const Text('Next'),
        ),
      ),
    );

    Future<void> openSecond(
      BuildContext context,
      void Function(BuildContext context) open,
    ) => Navigator.push(
      context,
      StyledPageRoute(morphs: true, builder: (_) => second(open)),
    );

    testWidgets('out of something on a page that has done so', (tester) async {
      tester.resize(window);
      await tester.pumpWidget(
        pageWith(
          (context) => cardThat(
            () => openSecond(
              context,
              (context) => openPage(context, morphs: true),
            ),
          ),
        ),
      );
      final before = await exactPicture(tester);
      await tester.tap(card);
      await tester.pumpAndSettle();
      final button = tester.openerOf(next), middle = await exactPicture(tester);
      await tester.tap(next);
      await tester.pump();
      expect(tester.newRect, isAt(button));
      await tester.pumpAndSettle();
      tester.close();
      await tester.pumpAndSettle();
      expect((await exactPicture(tester)).differencesTo(middle), 0);

      // Now both of them go at once.
      await tester.tap(next);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(inside)).popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
      expect(inside, findsNothing);
      expect(next, findsNothing);
      expect((await exactPicture(tester)).differencesTo(before), 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('instead of another one, and goes back to the start', (
      tester,
    ) async {
      tester.resize(window);
      await tester.pumpWidget(
        pageWith(
          (context) => cardThat(
            () => openSecond(
              context,
              (context) => Navigator.pushReplacement(
                context,
                StyledPageRoute<void>(
                  morphs: true,
                  builder: (_) => const Center(child: Text('Inside')),
                ),
              ),
            ),
          ),
        ),
      );
      final before = await exactPicture(tester);
      final start = tester.openerOf(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      final button = tester.openerOf(next);
      await tester.tap(next);
      await tester.pump();
      expect(tester.newRect, isAt(button));
      await tester.pumpAndSettle();
      expect(next, findsNothing);
      tester.close();
      await tester.pump();
      expectWay([...await tester.followBox(), start], screen, start);
      expect((await exactPicture(tester)).differencesTo(before), 0);
    });

    testWidgets('and be gone at once', (tester) async {
      tester.resize(window);
      late Route<void> route;
      await tester.pumpWidget(
        pageWith(
          (context) => cardThat(
            () => Navigator.push(
              context,
              route = StyledPageRoute(
                morphs: true,
                builder: (_) => const Center(child: Text('Inside')),
              ),
            ),
          ),
        ),
      );
      final before = await exactPicture(tester);
      // Also while it is still on its way.
      for (final frames in [100, 6]) {
        await tester.tap(card);
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        route.navigator!.removeRoute(route);
        await tester.pumpAndSettle();
        expect(inside, findsNothing);
        expect(grown, findsNothing);
        expect((await exactPicture(tester)).differencesTo(before), 0);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('in front of one that does not keep its state', (tester) async {
      tester.resize(window);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        pictured(app(navigator: navigator, const Text('First'))),
      );
      navigator.currentState!
          .push(
            StyledPageRoute<void>(
              maintainState: false,
              builder: (context) => Align(
                alignment: const Alignment(-0.6, -0.5),
                child: cardThat(() => openPage(context, morphs: true)),
              ),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      final before = await exactPicture(tester);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('Card', skipOffstage: false), findsNothing);
      // There is another card now, so this has nothing to go back to.
      tester.close();
      await tester.pumpAndSettle();
      expect((await exactPicture(tester)).differencesTo(before), 0);
      await tester.tap(card);
      await tester.pump();
      expect(tester.grownRect, isAt(tester.openerOf(card)));
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('if a router opens it', (tester) async {
      tester.resize(window);
      final isOpen = ValueNotifier(false);
      addTearDown(isOpen.dispose);
      await tester.pumpWidget(
        pictured(
          app(
            isCentered: false,
            ValueListenableBuilder(
              valueListenable: isOpen,
              builder: (_, hasSecond, _) => Navigator(
                pages: [
                  StyledPage<void>(
                    key: const ValueKey(1),
                    child: Align(
                      alignment: const Alignment(-0.6, -0.5),
                      child: cardThat(() => isOpen.value = true),
                    ),
                  ),
                  if (hasSecond)
                    const StyledPage<void>(
                      key: ValueKey(2),
                      morphs: true,
                      child: Center(child: Text('Inside')),
                    ),
                ],
                onDidRemovePage: (page) {
                  if (page.key == const ValueKey(2)) isOpen.value = false;
                },
              ),
            ),
          ),
        ),
      );
      final before = await exactPicture(tester);
      final start = tester.openerOf(card);
      for (final close in [tester.close, () => isOpen.value = false]) {
        await tester.tap(card);
        await tester.pump();
        expectWay(await tester.followBox(), start, screen);
        close();
        await tester.pump();
        expectWay([...await tester.followBox(), start], screen, start);
        expect((await exactPicture(tester)).differencesTo(before), 0);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('while something flies there', (tester) async {
      tester.resize(window);
      final flights = HeroController();
      addTearDown(flights.dispose);
      Widget picture(double size) => Hero(
        tag: 'picture',
        child: SizedBox.square(
          dimension: size,
          child: const ColoredBox(color: green),
        ),
      );
      await tester.pumpWidget(
        HeroControllerScope(
          controller: flights,
          child: pageWith(
            (context) => StyledCard(
              onPressed: () => Navigator.push(
                context,
                StyledPageRoute<void>(
                  morphs: true,
                  builder: (_) =>
                      Column(children: [picture(200), const Text('Inside')]),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [picture(50), const Text('Card')],
              ),
            ),
          ),
        ),
      );
      bool isGreen(Color color) => color.g > color.r + 0.2;
      final film = [await exactPicture(tester)];
      final small = film.last.placeOf(isGreen)!;
      expect(small.size, within(distance: 1, from: const Size.square(50)));
      Future<List<Rect>> follow() async {
        final start = film.length;
        await tester.everyFrame(
          () async => film.add(await exactPicture(tester)),
        );
        return [for (final frame in film.skip(start)) frame.placeOf(isGreen)!];
      }

      // It is always all there, on its way between both of them.
      const large = Rect.fromLTWH(100, 0, 200, 200);
      await tester.tap(card);
      expectWay(await follow(), small, large);
      tester.close();
      expectWay(await follow(), large, small);
      expect(film.last.differencesTo(film.first), 0);
      expectNoJumps(film);
      expect(tester.takeException(), isNull);
    });
  });

  group('With a motion that goes too far,', () {
    const theme = StyledThemeData(
      motion: StyleMotion.spring(
        duration: Duration(milliseconds: 300),
        bounce: 0.4,
      ),
    );

    /// The sides of the window where something ends.
    const edges = {
      'A page': AxisDirection.values,
      'A bottom sheet': [
        AxisDirection.left,
        AxisDirection.right,
        AxisDirection.down,
      ],
      'A side sheet': [
        AxisDirection.up,
        AxisDirection.right,
        AxisDirection.down,
      ],
    };
    for (final MapEntry(key: name, value: sides) in edges.entries) {
      testWidgets(
        '${name.toLowerCase()} never uncovers the edge that it is at',
        (tester) async {
          tester.resize(window);
          await tester.pumpWidget(
            pageWith(
              theme: theme,
              (context) =>
                  cardThat(() => growing[name]!(context, morphs: true)),
            ),
          );
          await tester.tap(card);
          await tester.pump();
          final way = await tester.followBox();
          for (final side in sides) {
            double gapOf(Rect box) => switch (side) {
              AxisDirection.up => box.top,
              AxisDirection.left => box.left,
              AxisDirection.right => screen.right - box.right,
              AxisDirection.down => screen.bottom - box.bottom,
            };
            final gaps = way.map(gapOf).skipWhile((gap) => gap > 0.01).toList();
            expect(gaps.length, greaterThan(5), reason: '$side of $way');
            expect(gaps, everyElement(lessThan(0.01)), reason: '$side of $way');
          }
        },
      );
    }
  });

  testWidgets('A page makes the one behind it darker on its way', (
    tester,
  ) async {
    tester.resize(window);
    await tester.pumpWidget(
      pageWith((context) => cardThat(() => openPage(context, morphs: true))),
    );
    Future<double> brightness() async =>
        (await exactPicture(tester)).at(const Offset(395, 695)).r;
    final before = await brightness();
    Future<List<double>> follow() async {
      final shades = <double>[];
      await tester.everyFrame(() async {
        // As long as it isn't there itself.
        if (tester.any(grown) &&
            !tester.grownRect.contains(const Offset(395, 695))) {
          shades.add(await brightness());
        }
      });
      return shades;
    }

    await tester.tap(card);
    final opening = await follow();
    expect(opening.last, lessThan(before - 0.08));
    tester.close();
    final closing = await follow();
    expect(closing.first, lessThan(before - 0.08));
    for (final (way, sign) in [(opening, -1), (closing, 1)]) {
      for (var i = 1; i < way.length; i++) {
        final change = (way[i] - way[i - 1]) * sign;
        expect(change, inInclusiveRange(-0.001, 0.08), reason: '$way');
      }
    }
    expect(closing.last, closeTo(before, 0.02));
    await tester.pumpAndSettle();
    expect(await brightness(), before);
  });

  // Android and iOS only read out the name of a page that is new. If it has none
  // yet, they don't say anything.
  testWidgets('A page has its name for a screen reader from the start', (
    tester,
  ) async {
    tester.resize(window);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      pageWith(
        (context) => cardThat(
          () => Navigator.push(
            context,
            StyledPageRoute<void>(
              morphs: true,
              builder: (_) => const Column(
                children: [
                  // The box doesn't get to the title before some frames.
                  SizedBox(height: 260, child: ColoredBox(color: blue)),
                  StyledAppBar(title: 'Settings'),
                  Text('Inside'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(card);
    Iterable<SemanticsNode> nodesWith(bool Function(SemanticsFlags) has) => find
        .semantics
        .byPredicate((node) => has(node.getSemanticsData().flagsCollection))
        .evaluate();
    for (var i = 0; nodesWith((has) => has.scopesRoute).isEmpty; i++) {
      expect(i, lessThan(5));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.grownRect.bottom, lessThan(400));
    expect(nodesWith((has) => has.namesRoute).single.label, 'Settings');
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('What a page keeps stays there while it opens and closes', (
    tester,
  ) async {
    tester.resize(window);
    await tester.pumpWidget(
      pageWith(
        (context) => cardThat(
          () => Navigator.push(
            context,
            StyledPageRoute<void>(
              morphs: true,
              builder: (_) => const Column(
                children: [
                  Text('Inside'),
                  StyledTextField(semanticLabel: 'Name', autofocus: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final field = find.byType(EditableText);
    final state = tester.state(field);
    await tester.enterText(field, 'Hello');
    await tester.pumpAndSettle();
    expect(tester.state(field), state);
    // In a wider window, all of it is still there.
    tester.resize(const Size(700, 500));
    await tester.pumpAndSettle();
    expect(tester.grownRect, const Rect.fromLTWH(0, 0, 700, 500));
    expect(tester.state(field), state);
    expect(find.text('Hello'), findsOne);
    tester.close();
    await tester.pump();
    final start = tester.openerOf(card);
    final way = await tester.followBox();
    expect((way.last.center - start.center).distance, lessThan(8));
    expect(tester.takeException(), isNull);
  });
}
