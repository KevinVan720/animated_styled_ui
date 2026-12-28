import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_marks.dart' show between;
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart' show Gliding;
import 'package:animated_styled_ui/src/moving_rows.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const spring = StyleMotion.spring();
  late double now;

  /// How often the content was built, and not only told that something moves.
  late int builds;

  Future<void> show(
    WidgetTester tester,
    double value, {
    double? from,
    StyleMotion motion = spring,
  }) => tester.pumpWidget(
    app(
      Morphing(
        value: value,
        from: from,
        between: between,
        motion: motion,
        builder: (context, value) {
          builds++;
          return ListenableBuilder(
            listenable: value,
            builder: (context, _) {
              now = value.value;
              return const SizedBox();
            },
          );
        },
      ),
    ),
  );

  setUp(() => builds = 0);

  /// Where it is in each frame until it stops.
  Future<List<double>> way(WidgetTester tester) async {
    final all = [now];
    while (tester.hasRunningAnimations) {
      await tester.pump(const Duration(milliseconds: 8));
      all.add(now);
    }
    return all;
  }

  test('What is between several values has something of each of them', () {
    double digits(String text) => text.length.toDouble();
    final a = Mix('a'), b = Mix('bbb'), c = Mix('ccccc');
    expect(a.shares, {'a': 1});
    expect(a.sum(digits), 1);
    expect(Mix.between(a, b, 0), a);
    expect(Mix.between(a, b, 1), b);
    expect(Mix.between(a, Mix('a'), 0.3), a);
    final half = Mix.between(a, b, 0.5);
    expect(half.shares, {'a': 0.5, 'bbb': 0.5});
    expect(half.sum(digits), 2);
    final last = Mix.between(half, c, 0.5);
    expect(last.shares, {'a': 0.25, 'bbb': 0.25, 'ccccc': 0.5});
    expect(last.sum(digits), 3.5);
    // It goes back to one that it still has something of.
    expect(Mix.between(half, a, 0.5).shares, {'a': 0.75, 'bbb': 0.25});
    // Nothing is left of what is long gone.
    var now = a;
    for (var i = 0; i < 10; i++) {
      now = Mix.between(now, Mix('$i'), 0.9);
    }
    expect(now.shares.keys, isNot(contains('a')));
    expect(now.shares.length, lessThanOrEqualTo(7));
    expect(now.sum((_) => 1), closeTo(1, 1e-4));
  });

  testWidgets('Something is simply there at first', (tester) async {
    await show(tester, 3);
    expect(now, 3);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('It is there at once where nobody sees it', (tester) async {
    late double now, place;
    Future<void> show(double value) => tester.pumpWidget(
      app(
        // As on a page that is behind another one.
        TickerMode(
          enabled: false,
          child: Morphing(
            value: value,
            between: between,
            motion: spring,
            builder: (context, value) => Gliding(
              places: [value.value],
              motion: spring,
              builder: (context, places) {
                now = value.value;
                place = places.values.single;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    await show(3);
    await show(5);
    expect((now, place), (5, 5));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('It can come from something else', (tester) async {
    await show(tester, 3, from: 1);
    expect(now, 1);
    final all = await way(tester);
    expect(all[8], inExclusiveRange(1, 3));
    expect(all.last, 3);
    // Only the first time.
    await show(tester, 3, from: 2);
    expect(now, 3);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('It turns into something new', (tester) async {
    await show(tester, 0);
    await show(tester, 10);
    expect(now, 0);
    final all = await way(tester);
    expect(all, [...all]..sort());
    expect(all.last, 10);
    expect(all.length, inInclusiveRange(40, 80));
    // Nobody has built it again for that.
    expect(builds, 2);
  });

  testWidgets('It never goes too far, and never comes back', (tester) async {
    for (final motion in const [
      StyleMotion.spring(bounce: 0.6),
      StyleMotion.curve(Duration(milliseconds: 300), Curves.easeInOutBack),
      StyleMotion.curve(Duration(milliseconds: 300), Curves.linear),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await show(tester, 0, motion: motion);
      await show(tester, 10, motion: motion);
      final all = await way(tester);
      expect(all, [...all]..sort(), reason: '$motion');
      expect(all[all.length ~/ 3], inExclusiveRange(0, 10), reason: '$motion');
      expect(all.last, 10, reason: '$motion');
    }
  });

  testWidgets('It goes on while it turns around', (tester) async {
    await show(tester, 0);
    await show(tester, 10);
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    final before = now;
    await show(tester, 0);
    expect(now, before);
    final all = await way(tester);
    expect(all[2], greaterThan(before));
    expect(all.last, 0);
    for (var i = 1; i < all.length; i++) {
      expect((all[i] - all[i - 1]).abs(), lessThan(0.6));
    }
  });

  testWidgets('It can change all the time', (tester) async {
    await show(tester, 0);
    final all = <double>[];
    for (var i = 1; i <= 200; i++) {
      await show(tester, i.toDouble());
      await tester.pump(const Duration(milliseconds: 16));
      all.add(now);
    }
    // After a while, it is always as far behind.
    for (var i = 60; i < 200; i++) {
      expect(all[i] - all[i - 1], closeTo(1, 0.01));
      expect(i + 1 - all[i], inExclusiveRange(2, 10));
    }
    await tester.pumpAndSettle();
    expect(now, 200);
  });

  testWidgets('It is there at once without a motion', (tester) async {
    await show(tester, 0, from: 5, motion: StyleMotion.none);
    expect(now, 0);
    for (final motion in const [
      StyleMotion.none,
      StyleMotion.spring(duration: Duration.zero),
    ]) {
      await show(tester, 0, motion: spring);
      await show(tester, 10, motion: spring);
      await tester.pump(const Duration(milliseconds: 60));
      // Also if it was on its way.
      await show(tester, 20, motion: motion);
      expect(now, 20);
      expect(tester.hasRunningAnimations, isFalse);
      await show(tester, 0, motion: motion);
      expect(now, 0);
    }
  });

  testWidgets('Nothing goes back if the clock of the device does', (
    tester,
  ) async {
    late double turned, moved;
    Widget follow(Listenable something, VoidCallback look) => ListenableBuilder(
      listenable: something,
      builder: (context, _) {
        look();
        return const SizedBox();
      },
    );
    Future<void> show(double value, List<int> rows) => tester.pumpWidget(
      app(
        Column(
          children: [
            Morphing(
              value: value,
              between: between,
              motion: spring,
              builder: (context, now) => follow(now, () => turned = now.value),
            ),
            Gliding(
              places: [value],
              motion: spring,
              builder: (context, places) =>
                  follow(places, () => moved = places.values.first),
            ),
            MovingRows(
              motion: spring,
              children: [
                for (final row in rows) Text('$row', key: ValueKey(row)),
              ],
            ),
          ],
        ),
      ),
    );
    (double, double, double) look() =>
        (turned, moved, tester.getTopLeft(find.text('2')).dy);
    await show(0, [1, 2]);
    final start = look();
    await show(100, [2, 1]);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 80));
    final before = look();
    expect(before.$1, inExclusiveRange(1, 99));
    expect(before.$2, inExclusiveRange(1, 99));
    expect(before.$3, lessThan(start.$3 - 1));
    final now = tester.binding.currentSystemFrameTimeStamp;
    tester.binding
      ..handleBeginFrame(now - const Duration(seconds: 3))
      ..handleDrawFrame();
    expect(look(), before);
    await tester.pumpAndSettle();
    expect((turned, moved), (100, 100));
  });

  testWidgets('It can go away on its way', (tester) async {
    await show(tester, 0);
    await show(tester, 10);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpWidget(const SizedBox());
    expect(tester.hasRunningAnimations, isFalse);
  });
}
