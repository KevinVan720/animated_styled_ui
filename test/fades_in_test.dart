import 'dart:ui' as ui;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

/// What happens to the main parts of an app when somebody goes to another one.
void main() {
  const places = [
    StyledDestination(label: 'Home', icon: Icon(IconData(0x2302))),
    StyledDestination(label: 'Find', icon: Icon(IconData(0x2315))),
  ];

  /// Two parts of an app, without the navigation.
  Widget shell(
    Widget Function(int place) body, {
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
  }) => pictured(
    app(
      isCentered: false,
      direction: direction,
      disableAnimations: disableAnimations,
      Keeper(
        0,
        builder: (place, _) => StyledAppShell(
          destinations: places,
          selectedIndex: place,
          onDestinationSelected: (_) {},
          showNavigation: false,
          body: body(place),
        ),
      ),
    ),
  );

  void goTo(WidgetTester tester, int place) =>
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(place);

  /// Everything that is there until nothing moves any more.
  Future<List<Pixels>> watch(WidgetTester tester) async {
    final seen = <Pixels>[];
    await tester.pump();
    seen.add(await exactPicture(tester));
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      seen.add(await exactPicture(tester));
      if (seen.length > 100) fail('It never stops.');
    }
    return seen;
  }

  /// Something that isn't the same everywhere.
  Widget mark(Color color) => Align(
    alignment: AlignmentDirectional.topStart,
    child: Container(width: 100, height: 60, color: color),
  );

  for (final direction in TextDirection.values) {
    testWidgets('What was there stays behind the next part of an app, '
        '${direction.name}', (tester) async {
      tester.resize(const Size(400, 300));
      await tester.pumpWidget(
        shell(
          (place) => mark(place == 0 ? yellow : blue),
          direction: direction,
        ),
      );
      final place = direction == TextDirection.ltr
          ? const Offset(50, 30)
          : const Offset(350, 30);
      final before = await exactPicture(tester);
      expect(before.at(place), yellow);
      goTo(tester, 1);
      final seen = await watch(tester);
      expect(seen.first.changeTo(before), lessThan(1));
      expect(seen.last.at(place), blue);
      expect(seen.length, greaterThan(8));
      for (final picture in seen) {
        // It is on its way from one color to the other. Nobody sees the page
        // behind both of them, which is white.
        final color = picture.at(place);
        final way = (yellow.r - color.r) / (yellow.r - blue.r);
        expect(
          color,
          isSameColorAs(Color.lerp(yellow, blue, way)!, threshold: 0.06),
        );
        expect(picture.at(const Offset(200, 200)), paper);
      }
    });
  }

  testWidgets('What was there stays there while it goes away again', (
    tester,
  ) async {
    tester.resize(const Size(400, 300));
    await tester.pumpWidget(shell((place) => mark(place == 0 ? yellow : blue)));
    goTo(tester, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    final half = await exactPicture(tester);
    goTo(tester, 0);
    final seen = await watch(tester);
    expect(seen.first.changeTo(half), lessThan(60));
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i].changeTo(seen[i - 1]), lessThan(3000), reason: '$i');
    }
    expect(seen.last.at(const Offset(50, 30)), yellow);
  });

  testWidgets('Something that is in both parts never changes', (tester) async {
    tester.resize(const Size(400, 300));
    final same = GlobalKey();
    Widget content() => KeyedSubtree(
      key: same,
      child: Stack(
        children: [
          mark(blue),
          const Center(child: Text('Still here')),
        ],
      ),
    );
    await tester.pumpWidget(
      shell(
        (place) => place == 0
            ? content()
            : Padding(padding: EdgeInsets.zero, child: content()),
      ),
    );
    final before = await exactPicture(tester);
    goTo(tester, 1);
    final seen = await watch(tester);
    expect(seen.length, greaterThan(8));
    for (final picture in seen) {
      // Only the soft edges of letters get a little harder, because they are
      // there twice. With the page behind them, this would be thousands.
      expect(picture.changeTo(before), lessThan(60));
    }
  });

  testWidgets('The next part is there at once without animations', (
    tester,
  ) async {
    tester.resize(const Size(400, 300));
    await tester.pumpWidget(
      shell(
        (place) => mark(place == 0 ? yellow : blue),
        disableAnimations: true,
      ),
    );
    goTo(tester, 1);
    final seen = await watch(tester);
    expect(seen.first.at(const Offset(50, 30)), blue);
  });

  group('A page of another part of the app', () {
    /// Like the navigator of a router, in which all pages are.
    late GlobalKey<NavigatorState> navigator;

    /// How much there is to see of what is in the app, in each frame.
    Future<List<double>> watchPart(WidgetTester tester) async {
      final fade = find
          .descendant(
            of: find.byType(StyledAppShell),
            matching: find.byType(FadeTransition),
          )
          .first;
      final seen = <double>[];
      await tester.pump();
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(tester.widget<FadeTransition>(fade).opacity.value);
        if (seen.length > 100) fail('It never stops.');
      }
      return seen;
    }

    Future<void> open(WidgetTester tester) async {
      navigator = GlobalKey();
      tester.resize(const Size(400, 300));
      await tester.pumpWidget(
        shell(
          (_) => Navigator(
            key: navigator,
            onGenerateRoute: (_) => StyledPageRoute<void>(
              builder: (_) => Stack(
                children: [
                  mark(yellow),
                  const Center(child: Text('Home')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    void push() => navigator.currentState!
        .push(StyledPageRoute<void>(builder: (_) => const Text('Found')))
        .ignore();

    for (final when in ['before', 'at the same time', 'after']) {
      testWidgets('opens in front of the one that was there, $when', (
        tester,
      ) async {
        await open(tester);
        final before = await exactPicture(tester);
        Future<void> goTogether(int place, VoidCallback move) async {
          if (when == 'before') move();
          goTo(tester, place);
          if (when == 'after') {
            await tester.pump();
            final now = await exactPicture(tester);
            if (place == 1) expect(now.changeTo(before), lessThan(1));
          }
          if (when != 'before') move();
          final parts = await watchPart(tester);
          expect(parts.length, greaterThan(8));
          expect(parts, everyElement(1.0));
        }

        await goTogether(1, push);
        expect(find.text('Found'), findsOne);
        await goTogether(0, () => navigator.currentState!.pop());
        expect((await exactPicture(tester)).changeTo(before), lessThan(1));
      });
    }

    testWidgets('fades in if it has a navigator of its own', (tester) async {
      navigator = GlobalKey();
      tester.resize(const Size(400, 300));
      await tester.pumpWidget(
        shell(
          (place) => place == 0
              ? Navigator(
                  key: navigator,
                  onGenerateRoute: (_) =>
                      StyledPageRoute<void>(builder: (_) => mark(yellow)),
                )
              : mark(blue),
        ),
      );
      push();
      await tester.pumpAndSettle();
      navigator.currentState!.pop();
      goTo(tester, 1);
      final parts = await watchPart(tester);
      expect(parts.length, greaterThan(8));
      expect(parts.first, lessThan(0.3));
    });

    testWidgets('does not make the app jump if it opens later', (tester) async {
      await open(tester);
      goTo(tester, 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 48));
      push();
      final parts = await watchPart(tester);
      expect(parts.first, lessThan(0.9));
      for (var i = 1; i < parts.length; i++) {
        expect(parts[i] - parts[i - 1], inInclusiveRange(0, 0.3));
      }
      expect(parts.last, 1);
    });
  });

  testWidgets('A part with a map in it only fades in', (tester) async {
    tester.resize(const Size(400, 300));
    await tester.pumpWidget(
      shell(
        (place) => place == 0
            ? const _Map()
            : const ColoredBox(color: blue, child: SizedBox.expand()),
      ),
    );
    goTo(tester, 1);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect((await exactPicture(tester)).at(const Offset(200, 200)), blue);
  });

  testWidgets('No picture is kept for longer than somebody sees it', (
    tester,
  ) async {
    tester.resize(const Size(400, 300));
    var kept = 0;
    // The tests look for leaks with these as well.
    final onCreate = ui.Image.onCreate, onDispose = ui.Image.onDispose;
    ui.Image.onCreate = (image) {
      kept++;
      onCreate?.call(image);
    };
    ui.Image.onDispose = (image) {
      kept--;
      onDispose?.call(image);
    };
    addTearDown(() {
      ui.Image.onCreate = onCreate;
      ui.Image.onDispose = onDispose;
    });
    await tester.pumpWidget(shell((place) => mark(place == 0 ? yellow : blue)));
    goTo(tester, 1);
    await tester.pump();
    expect(kept, 1);
    await tester.pump(const Duration(milliseconds: 48));
    goTo(tester, 0);
    await tester.pump();
    expect(kept, 1);
    await tester.pumpAndSettle();
    expect(kept, 0);
    goTo(tester, 1);
    await tester.pump(const Duration(milliseconds: 48));
    await tester.pumpWidget(const SizedBox());
    expect(kept, 0);
  });
}

/// Like something that the phone draws, and not Flutter.
class _Map extends LeafRenderObjectWidget {
  const _Map();

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMap();
}

class _RenderMap extends RenderBox {
  @override
  bool get alwaysNeedsCompositing => true;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) =>
      context.addLayer(PlatformViewLayer(rect: offset & size, viewId: 1));
}
