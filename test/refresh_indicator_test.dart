import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawHaptics, RawHapticsScope;

import 'support/app.dart';

void main() {
  /// All that is loaded at the moment.
  final running = <Completer<void>>[];
  var count = 0;
  setUp(() {
    running.clear();
    count = 0;
  });

  Future<void> load() {
    count++;
    final done = Completer<void>();
    running.add(done);
    return done.future;
  }

  /// A list that is 400 wide and 300 high.
  Widget list({
    Key? key,
    Future<void> Function()? onRefresh,
    bool canRefresh = true,
    int rows = 3,
    Style? style,
    bool isReversed = false,
    Widget? child,
  }) => SizedBox(
    width: 400,
    height: 300,
    child: StyledRefreshIndicator(
      key: key,
      style: style,
      onRefresh: canRefresh ? onRefresh ?? load : null,
      child:
          child ??
          ListView(
            reverse: isReversed,
            children: [
              for (var row = 0; row < rows; row++)
                SizedBox(height: 50, child: Text('Row $row')),
            ],
          ),
    ),
  );

  final all = find.byType(StyledRefreshIndicator);
  final ring = find.byType(StyledProgressRing);

  /// Where the ring is, from the top of the list.
  double place(WidgetTester tester) =>
      tester.getCenter(ring).dy - tester.getTopLeft(all).dy;

  double? value(WidgetTester tester) =>
      tester.widget<StyledProgressRing>(ring).value;

  /// Where the ring stays while something is loaded.
  const rest = 28.0;

  /// A finger that is already on its way down. These first 20 pixels count on
  /// Android, but nearly not on an iPhone.
  Future<TestGesture> touch(WidgetTester tester) async {
    final finger = await tester.startGesture(tester.getCenter(all));
    await finger.moveBy(const Offset(0, 20));
    await tester.pump();
    return finger;
  }

  /// The ring turns all the time, so this can't wait until all is quiet.
  Future<void> wait(WidgetTester tester, {int frames = 60}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> pull(WidgetTester tester, double way) async {
    final finger = await touch(tester);
    await finger.moveBy(Offset(0, way));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await wait(tester, frames: 3);
  }

  final platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  testWidgets('A finger pulls the ring down and fills it', (tester) async {
    await tester.pumpWidget(app(list()));
    expect(ring, findsNothing);
    final finger = await touch(tester);
    var last = value(tester)!;
    for (var step = 0; step < 3; step++) {
      final before = place(tester);
      await finger.moveBy(const Offset(0, 25));
      await tester.pump();
      expect(value(tester), moreOrLessEquals(last + 0.25));
      expect(place(tester), inExclusiveRange(before, rest));
      last = value(tester)!;
    }
    await finger.moveBy(const Offset(0, 25));
    await tester.pump();
    expect(value(tester), 1);
    expect(place(tester), greaterThanOrEqualTo(rest));
    // It also goes back along with the finger.
    await finger.moveBy(const Offset(0, -50));
    await tester.pump();
    expect(value(tester), moreOrLessEquals(last - 0.25));
    await finger.up();
    await wait(tester, frames: 4);
    expect(value(tester), inExclusiveRange(0, last - 0.25));
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
    expect(count, 0);
  }, variant: platforms);

  testWidgets('It turns until everything is loaded', (tester) async {
    await tester.pumpWidget(app(list()));
    await pull(tester, 130);
    expect(count, 1);
    expect(value(tester), null);
    await wait(tester);
    expect(place(tester), rest);
    expect(tester.state<StyledRefreshIndicatorState>(all).isRefreshing, true);
    // Somebody can use the list, but can't load it once more.
    await pull(tester, 130);
    expect(count, 1);
    await wait(tester);
    expect(place(tester), rest);
    running.single.complete();
    await tester.pump();
    await tester.pump();
    // All of it is there now.
    expect(value(tester), 1);
    await tester.pump(const Duration(milliseconds: 60));
    expect(place(tester), lessThan(rest));
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
    expect(tester.state<StyledRefreshIndicatorState>(all).isRefreshing, false);
    await pull(tester, 130);
    expect(count, 2);
    running.last.complete();
    await tester.pumpAndSettle();
  }, variant: platforms);

  testWidgets('A finger feels when it can let go', (tester) async {
    final buzzes = <String>[];
    await tester.pumpWidget(
      app(
        RawHapticsScope(
          haptics: RawHaptics(thresholdCrossed: () => buzzes.add('threshold')),
          child: list(),
        ),
      ),
    );
    Style look() => tester.lookIn(all);
    final finger = await touch(tester);
    await finger.moveBy(const Offset(0, 75));
    await tester.pump();
    expect(buzzes, isEmpty);
    expect(look().overlayColor, null);
    await finger.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(buzzes, hasLength(1));
    expect(look().overlayColor, isNotNull);
    // From there, it gets harder to pull.
    final before = place(tester);
    expect(before, inExclusiveRange(rest, rest + 14));
    await finger.moveBy(const Offset(0, 300));
    await tester.pump();
    expect(place(tester), inExclusiveRange(before, rest + 14));
    await finger.moveBy(const Offset(0, -380));
    await tester.pump();
    expect(look().overlayColor, null);
    await finger.up();
    await tester.pumpAndSettle();
    expect(count, 0);
  });

  testWidgets('A finger can take the ring on its way back', (tester) async {
    await tester.pumpWidget(app(list()));
    await pull(tester, 60);
    await wait(tester, frames: 2);
    final before = value(tester)!;
    expect(before, inExclusiveRange(0.1, 0.7));
    final finger = await touch(tester);
    // It has gone on until the finger was there.
    expect(value(tester), inExclusiveRange(before / 2, before + 0.21));
    final caught = value(tester)!;
    await finger.moveBy(const Offset(0, 10));
    await tester.pump();
    expect(value(tester), moreOrLessEquals(caught + 0.1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
  }, variant: platforms);

  testWidgets('Only a pull at the top counts', (tester) async {
    await tester.pumpWidget(app(list(rows: 20)));
    final finger = await touch(tester);
    // This scrolls up a little first.
    await finger.moveBy(const Offset(0, -100));
    await tester.pump();
    await finger.moveBy(const Offset(0, 130));
    await tester.pump();
    expect(value(tester), inInclusiveRange(0.2, 0.5));
    await finger.moveBy(const Offset(0, -130));
    await tester.pump();
    expect(ring, findsNothing);
    await finger.up();
    await tester.pumpAndSettle();
    // A fling to the top is no pull.
    await tester.fling(all, const Offset(0, -200), 1000);
    await tester.pumpAndSettle();
    await tester.fling(all, const Offset(0, 100), 5000);
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(ring, findsNothing);
    }
    // Neither is one at the bottom.
    await tester.drag(all, const Offset(0, -2000));
    await tester.pump();
    expect(ring, findsNothing);
    await tester.pumpAndSettle();
    expect(count, 0);
  }, variant: platforms);

  testWidgets('A list can also start at the bottom', (tester) async {
    await tester.pumpWidget(app(list(rows: 20, isReversed: true)));
    await tester.drag(all, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(count, 0);
    // The top is at its other end.
    await tester.drag(all, const Offset(0, 2000));
    await wait(tester);
    expect(count, 1);
    expect(place(tester), rest);
    running.single.complete();
    await tester.pumpAndSettle();
  }, variant: platforms);

  testWidgets('Only the outer scroll view can be pulled if all of it fits', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        list(
          child: ListView(
            children: const [
              StyledTextField(minLines: 3, maxLines: 3),
              Text('Below'),
            ],
          ),
        ),
      ),
    );
    // The finger is on the text field, which could scroll, too.
    await tester.dragFrom(
      tester.getCenter(find.byType(StyledTextField)),
      const Offset(0, 150),
    );
    await wait(tester);
    expect(count, 1);
    running.single.complete();
    await tester.pumpAndSettle();
    // The app has the last word.
    await tester.pumpWidget(
      app(
        list(
          child: ListView(
            physics: const NeverScrollableScrollPhysics(),
            children: const [Text('Below')],
          ),
        ),
      ),
    );
    await tester.drag(all, const Offset(0, 150));
    await tester.pumpAndSettle();
    expect(count, 1);
  });

  testWidgets('It works below a large title', (tester) async {
    await tester.pumpWidget(
      app(
        StyledScaffold(
          appBar: const StyledAppBar(title: 'Messages', isLarge: true),
          body: StyledRefreshIndicator(
            onRefresh: load,
            child: ListView(
              children: [
                for (var row = 0; row < 30; row++)
                  SizedBox(height: 50, child: Text('Row $row')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.drag(all, const Offset(0, 150));
    await wait(tester);
    expect(count, 1);
    expect(place(tester), rest);
    running.single.complete();
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
  }, variant: platforms);

  testWidgets('A scroll area can be pulled, too', (tester) async {
    await tester.pumpWidget(
      app(list(child: const StyledScrollArea(child: Text('Nothing new')))),
    );
    await tester.drag(all, const Offset(0, 150));
    await wait(tester);
    expect(count, 1);
    running.single.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('Nobody can pull it without a callback', (tester) async {
    await tester.pumpWidget(app(list(canRefresh: false)));
    await tester.drag(all, const Offset(0, 150));
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
    final state = tester.state<StyledRefreshIndicatorState>(all);
    await state.refresh();
    expect(state.isRefreshing, false);
    // It can come later, and go away while something is loaded.
    final scroll = tester.state(find.byType(Scrollable));
    await tester.pumpWidget(app(list()));
    expect(tester.state(find.byType(Scrollable)), scroll);
    await pull(tester, 120);
    expect(count, 1);
    await tester.pumpWidget(app(list(canRefresh: false)));
    await wait(tester);
    expect(place(tester), rest);
    running.single.complete();
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
  });

  testWidgets('An app can load everything by itself', (tester) async {
    final key = GlobalKey<StyledRefreshIndicatorState>();
    await tester.pumpWidget(app(list(key: key)));
    var isDone = false;
    unawaited(key.currentState!.refresh().then((_) => isDone = true));
    // The second one does nothing.
    await key.currentState!.refresh();
    expect(count, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(place(tester), lessThan(rest));
    await wait(tester);
    expect(place(tester), rest);
    expect(isDone, false);
    running.single.complete();
    await tester.pumpAndSettle();
    expect(isDone, true);
  });

  testWidgets('An error is one of the app, and the ring goes away', (
    tester,
  ) async {
    final key = GlobalKey<StyledRefreshIndicatorState>();
    await tester.pumpWidget(app(list(key: key)));
    Object? error;
    key.currentState!.refresh().catchError((Object it) => error = it).ignore();
    await wait(tester);
    running.single.completeError('offline');
    await tester.pumpAndSettle();
    expect(error, 'offline');
    expect(ring, findsNothing);
    expect(key.currentState!.isRefreshing, false);
  });

  testWidgets('A screen reader has an action for it', (tester) async {
    await tester.pumpWidget(app(list()));
    SemanticsNode node() =>
        tester.semantics.find(find.byType(StyledRefreshIndicator));
    const action = CustomSemanticsAction(label: 'Refresh');
    expect(node(), isSemantics(customActions: [action]));
    node().owner!.performAction(
      node().id,
      SemanticsAction.customAction,
      CustomSemanticsAction.getIdentifier(action),
    );
    await wait(tester);
    expect(count, 1);
    expect(tester.takeAnnouncements().single.message, 'Refreshing');
    // It is of no use now, and nobody has to hear of the ring.
    expect(node().getSemanticsData().customSemanticsActionIds, isEmpty);
    expect(
      [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.getSemanticsData().label,
      ].where((label) => label.isNotEmpty),
      ['Row 0', 'Row 1', 'Row 2'],
    );
    running.single.complete();
    await tester.pumpAndSettle();
    expect(tester.takeAnnouncements().single.message, 'Refreshed');
    expect(node(), isSemantics(customActions: [action]));
  });

  testWidgets('With less motion, the ring only fades', (tester) async {
    tester.wantLessMotion();
    final key = GlobalKey<StyledRefreshIndicatorState>();
    await tester.pumpWidget(app(list(key: key)));
    final seen = <double>{};
    Future<void> watch() async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (ring.evaluate().isNotEmpty) seen.add(place(tester));
      }
    }

    unawaited(key.currentState!.refresh());
    await watch();
    expect(value(tester), null);
    running.last.complete();
    await watch();
    expect(seen, {rest});
    expect(ring, findsNothing);
    // A finger still moves it, but not too far.
    seen.clear();
    final finger = await touch(tester);
    await finger.moveBy(const Offset(0, 50));
    await tester.pump();
    expect(place(tester), lessThan(rest));
    await finger.moveBy(const Offset(0, 250));
    await tester.pump();
    expect(place(tester), rest);
    await finger.up();
    await watch();
    expect(count, 2);
    running.last.complete();
    await watch();
    expect(seen, {rest});
  });

  testWidgets('Without any motion, it is there at once', (tester) async {
    await tester.pumpWidget(app(list(), disableAnimations: true));
    await pull(tester, 120);
    expect(place(tester), rest);
    running.single.complete();
    await tester.pump();
    await tester.pump();
    expect(ring, findsNothing);
  });

  testWidgets('The box has the style of the theme and its own', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          refreshIndicator: Style(
            color: yellow,
            margin: EdgeInsets.all(20),
            pressed: Style(color: green),
          ),
        ),
        list(style: const Style(width: 60, height: 60)),
      ),
    );
    final finger = await touch(tester);
    await finger.moveBy(const Offset(0, 79));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.lookIn(all).color, yellow);
    await finger.moveBy(const Offset(0, 1));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.lookIn(all).color, green);
    // All of it has a place below the edge.
    expect(place(tester), 50);
    // The ring is larger along with its box.
    expect(tester.getRect(ring).width, moreOrLessEquals(40));
    await finger.moveBy(const Offset(0, -100));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('The ring stays round in a narrow list', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 28,
          height: 300,
          child: StyledRefreshIndicator(
            onRefresh: load,
            child: ListView(children: const [Text('Row')]),
          ),
        ),
      ),
    );
    await pull(tester, 130);
    await wait(tester);
    final Size(:width, :height) = tester.getRect(ring).size;
    expect(width, moreOrLessEquals(10));
    expect(height, moreOrLessEquals(10));
    running.single.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('It can go away while somebody pulls or waits', (tester) async {
    await tester.pumpWidget(app(list()));
    final finger = await touch(tester);
    await finger.moveBy(const Offset(0, 130));
    await tester.pump();
    await tester.pumpWidget(app(const SizedBox()));
    await finger.up();
    await tester.pumpAndSettle();
    expect(count, 0);
    await tester.pumpWidget(app(list()));
    await pull(tester, 130);
    await tester.pumpWidget(app(const SizedBox()));
    running.single.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('An app can stop the list below a finger', (tester) async {
    Widget show([ScrollPhysics? physics]) => app(
      list(
        child: ListView(
          physics: physics,
          children: const [SizedBox(height: 50, child: Text('Row'))],
        ),
      ),
    );
    await tester.pumpWidget(show());
    final finger = await touch(tester);
    await finger.moveBy(const Offset(0, 130));
    await tester.pump();
    expect(value(tester), 1);
    await tester.pumpWidget(show(const NeverScrollableScrollPhysics()));
    await wait(tester, frames: 3);
    expect(count, 1);
    expect(value(tester), null);
    await finger.up();
    running.single.complete();
    await tester.pumpAndSettle();
    expect(ring, findsNothing);
  }, variant: platforms);

  testWidgets('A list keeps its place while something is loaded', (
    tester,
  ) async {
    await tester.pumpWidget(app(list(rows: 20)));
    await pull(tester, 130);
    await wait(tester);
    await tester.drag(all, const Offset(0, -220));
    await wait(tester);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final before = position.pixels;
    expect(before, greaterThan(100));
    // The app builds everything again with the new rows.
    await tester.pumpWidget(app(list(rows: 21)));
    running.single.complete();
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position,
      position,
    );
    expect(position.pixels, before);
  });
}
