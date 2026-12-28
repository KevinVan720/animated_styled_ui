@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawWorkMark;

import 'support/app.dart';
import 'support/film.dart';
import 'support/pixels.dart';

/// A mark for how something stands that somebody works on.
void main() {
  final mark = find.byType(StyledWorkMark);

  /// Shows a mark that is 40 pixels wide in the middle of a window with 100 by
  /// 100 pixels.
  Future<void> show(
    WidgetTester tester,
    RawWorkState state, {
    Style style = const Style(),
    StyledThemeData? theme,
    String? semanticLabel,
    bool isDark = false,
    double textScale = 1,
    bool disableAnimations = false,
    Locale locale = const Locale('en'),
    Widget Function(Widget mark)? around,
  }) {
    tester.resize(const Size.square(100));
    final child = StyledWorkMark(
      state: state,
      semanticLabel: semanticLabel,
      style: const Style(width: 40, height: 40).merge(style),
    );
    return tester.pumpWidget(
      filmed(
        pictured(
          app(
            isDark: isDark,
            theme: theme,
            textScale: textScale,
            disableAnimations: disableAnimations,
            Builder(
              builder: (context) => Localizations.override(
                context: context,
                locale: locale,
                delegates: const [RawWidgetsLocalizations.delegate],
                child: around?.call(child) ?? child,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The place on the line of a round mark after this share of the way around
  /// it.
  Offset onLine(double share) =>
      const Offset(50, 50) +
      Offset(sin(share * 2 * pi), -cos(share * 2 * pi)) * 19;

  /// Whether the part of the line that runs around is at this place.
  Future<bool> isAt(WidgetTester tester, double share) async =>
      (await colorAt(tester, onLine(share))).computeLuminance() < 0.1;

  testWidgets('Each state has a look of its own, without any color', (
    tester,
  ) async {
    double greyOf(Color color) =>
        pow(color.computeLuminance(), 1 / 2.2).toDouble();
    final looks = [
      for (final isDark in [false, true])
        for (final style in [
          const Style(),
          const Style(color: blue),
          Style(side: BorderSide(color: isDark ? yellow : red, width: 3)),
        ])
          (isDark, style),
    ];
    for (final (isDark, style) in looks) {
      final seen = <RawWorkState, List<double>>{};
      for (final state in RawWorkState.values) {
        await show(
          tester,
          state,
          style: style,
          isDark: isDark,
          disableAnimations: true,
        );
        await tester.pumpAndSettle();
        final pixels = await picture(tester);
        seen[state] = [
          for (var y = 30; y < 70; y++)
            for (var x = 30; x < 70; x++)
              greyOf(pixels.at(Offset(x + 0.5, y + 0.5))),
        ];
      }
      for (final MapEntry(key: a, value: one) in seen.entries) {
        for (final MapEntry(key: b, value: other) in seen.entries) {
          if (a == b) continue;
          final count = [
            for (final (index, light) in one.indexed)
              if ((light - other[index]).abs() > 0.1) index,
          ].length;
          expect(
            count / one.length,
            greaterThan(0.04),
            reason: '$a and $b, dark: $isDark, $style',
          );
        }
      }
    }
  });

  testWidgets('While somebody works, a part of the line runs around', (
    tester,
  ) async {
    await show(tester, RawWorkState.working);
    expect(await isAt(tester, 0.14), isTrue);
    expect(await isAt(tester, 0.64), isFalse);
    await tester.pump(const Duration(milliseconds: 500));
    expect(await isAt(tester, 0.14), isFalse);
    expect(await isAt(tester, 0.64), isTrue);

    // It goes on where it was.
    await show(tester, RawWorkState.paused);
    await tester.pumpAndSettle();
    for (var share = 0.0; share < 1; share += 0.1) {
      expect(await isAt(tester, share), isFalse);
    }
    await show(tester, RawWorkState.working);
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(await isAt(tester, 0.64), isFalse);
    expect(await isAt(tester, 0.89), isTrue);
  });

  testWidgets('Otherwise, nothing moves', (tester) async {
    for (final state in RawWorkState.values) {
      await show(tester, RawWorkState.working);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await show(tester, state);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.binding.hasScheduledFrame,
        state == RawWorkState.working,
        reason: '$state',
      );
    }
  });

  testWidgets('With less motion, it stands still and only fades', (
    tester,
  ) async {
    for (final isOnPhone in [false, true]) {
      if (isOnPhone) tester.wantLessMotion();
      await show(tester, RawWorkState.working, disableAnimations: !isOnPhone);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(await isAt(tester, 0.14), isTrue);
      await show(tester, RawWorkState.done, disableAnimations: !isOnPhone);
      // The sign has its size from the start.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final early = await picture(tester);
      await tester.pumpAndSettle();
      final late = await picture(tester);
      const end = Offset(56, 46), beside = Offset(50, 40);
      expect(late.at(end), BaseLook.white);
      expect(
        early.at(end).computeLuminance(),
        greaterThan(early.at(beside).computeLuminance() + 0.02),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('It stands still as long as nobody can see it', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var visible = 1.0;
    late StateSetter change;
    await show(
      tester,
      RawWorkState.working,
      around: (mark) => StatefulBuilder(
        builder: (context, setState) {
          change = setState;
          return Opacity(
            opacity: visible,
            child: ListView(
              controller: scroll,
              children: [mark, const SizedBox(height: 1000)],
            ),
          );
        },
      ),
    );
    Future<void> expectMoving(bool isMoving) async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.binding.hasScheduledFrame, isMoving);
      // It is only out of sight.
      expect(find.byType(RawWorkMark, skipOffstage: false), findsOne);
    }

    await expectMoving(true);
    // One pixel is enough.
    scroll.jumpTo(39);
    await expectMoving(true);
    scroll.jumpTo(41);
    await expectMoving(false);
    scroll.jumpTo(39);
    await expectMoving(true);
    change(() => visible = 0);
    await expectMoving(false);
    change(() => visible = 1);
    await expectMoving(true);

    // It can also go away in the meantime.
    scroll.jumpTo(100);
    await expectMoving(false);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Nothing around it is painted again', (tester) async {
    var paints = 0;
    Widget beside(Widget mark) => CustomPaint(
      painter: _Counter(() => paints++),
      child: Column(mainAxisSize: MainAxisSize.min, children: [mark]),
    );
    await show(tester, RawWorkState.working, around: beside);
    await tester.pump(const Duration(milliseconds: 100));
    paints = 0;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(paints, 0);
    final layers = tester.layers.length;
    await show(tester, RawWorkState.done, around: beside);
    await tester.pumpAndSettle();
    // It doesn't need a layer any more.
    expect(tester.layers.length, lessThan(layers));
  });

  testWidgets('It can stop before anybody has seen it', (tester) async {
    await show(
      tester,
      RawWorkState.working,
      around: (mark) => Opacity(opacity: 0, child: mark),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await show(
      tester,
      RawWorkState.done,
      around: (mark) => Opacity(opacity: 1, child: mark),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(mark, findsOne);
  });

  testWidgets('It turns from each state into each other one', (tester) async {
    for (final from in RawWorkState.values) {
      for (final to in RawWorkState.values) {
        if (to == from) continue;
        await show(tester, from);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        final change = await film(tester, () => show(tester, to), frames: 20);
        expectSmooth(change, 'From $from to $to');
      }
    }
  });

  testWidgets('It can change again on the way', (tester) async {
    await show(tester, RawWorkState.waiting);
    await tester.pumpAndSettle();
    final change = await film(
      tester,
      () => show(tester, RawWorkState.done),
      next: () => show(tester, RawWorkState.failed),
    );
    expectSmooth(change, 'A mark that changes twice');
    expect(change.jump, lessThan(2), reason: '${change.changes}');
  });

  testWidgets('Each state can have another shape', (tester) async {
    const square = RoundedRectangleBorder();
    const style = Style(
      motion: StyleMotion.curve(Duration(seconds: 1), Curves.linear),
      selected: Style(shape: square),
      error: Style(shape: StadiumBorder(), width: 80),
    );
    const corner = Offset(31.5, 31.5);
    await show(tester, RawWorkState.waiting, style: style);
    expect(await colorAt(tester, corner), paper);
    await show(tester, RawWorkState.done, style: style);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Its corners are still round.
    expect(await colorAt(tester, corner), paper);
    expect(await colorAt(tester, const Offset(36, 36)), isNot(paper));
    await tester.pumpAndSettle();
    final done = await colorAt(tester, corner);
    expect(done, isNot(paper));

    await show(tester, RawWorkState.failed, style: style);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.getSize(mark), const Size(60, 40));
    await tester.pumpAndSettle();
    expect(tester.getSize(mark), const Size(80, 40));
    expect(await colorAt(tester, const Offset(15, 50)), isNot(paper));
  });

  testWidgets('The line runs around any shape', (tester) async {
    const triangle = PolygonShapeBorder(sides: 3);
    await show(
      tester,
      RawWorkState.working,
      style: const Style(shape: triangle),
    );
    final outline = triangle.getOuterPath(const Rect.fromLTWH(30, 30, 40, 40));
    final seen = <Offset>{};
    for (var i = 0; i < 10; i++) {
      final pixels = await picture(tester);
      var count = 0;
      for (var y = 0.5; y < 100; y++) {
        for (var x = 0.5; x < 100; x++) {
          final place = Offset(x, y);
          if (pixels.at(place).computeLuminance() > 0.1) continue;
          count++;
          seen.add(place);
          expect(outline.contains(place), isTrue, reason: '$place');
        }
      }
      expect(count, inInclusiveRange(20, 90));
      await tester.pump(const Duration(milliseconds: 100));
    }
    // It has been everywhere.
    final metric = outline.computeMetrics().single;
    for (var way = 0.0; way < metric.length; way += 5) {
      final place = metric.getTangentForOffset(way)!.position;
      expect(
        seen.any((other) => (other - place).distance < 3),
        isTrue,
        reason: '$place',
      );
    }
  });

  testWidgets('A theme and a style can change all of it', (tester) async {
    const inside = Offset(50, 36), line = Offset(31, 50), sign = Offset(48, 50);
    Future<List<Color>> colors(
      RawWorkState state,
      Style style, [
      StyledThemeData? theme,
    ]) async {
      await show(tester, state, style: style, theme: theme);
      await tester.pumpAndSettle();
      final pixels = await picture(tester);
      return [pixels.at(inside), pixels.at(line), pixels.at(sign)];
    }

    // A pause has two bars. The left one is 4 pixels left of the middle.
    const paused = RawWorkState.paused;
    const thick = Style(
      color: yellow,
      side: BorderSide(color: red, width: 4),
      textStyle: TextStyle(color: blue),
    );
    expect(sign.dx - 46, 2);
    expect((await colors(paused, thick)).take(2), [yellow, red]);
    expect((await picture(tester)).at(const Offset(46, 50)), blue);
    expect(
      (await colors(
        paused,
        const Style(),
        const StyledThemeData(workMark: thick),
      )).take(2),
      [yellow, red],
    );
    // With one color, it still says how it has ended.
    const one = Style(color: blue);
    expect(await colors(RawWorkState.needsYou, one), contains(blue));
    expect((await colors(RawWorkState.done, one)).first, isNot(blue));
    expect((await colors(RawWorkState.failed, one)).first, isNot(blue));
    expect((await colors(RawWorkState.waiting, one)).first, paper);
    // Each of these can have another one, too.
    const each = Style(
      selected: Style(color: blue),
      error: Style(color: yellow),
      disabled: Style(color: green),
    );
    expect((await colors(RawWorkState.done, each)).first, blue);
    expect((await colors(RawWorkState.failed, each)).first, yellow);
    expect((await colors(RawWorkState.waiting, each)).first, green);
    // Its sign can still be seen on that.
    final fail = await picture(tester);
    expect(fail.at(inside), green);
    await show(tester, RawWorkState.failed, style: each);
    await tester.pumpAndSettle();
    expect(
      contrast((await picture(tester)).at(const Offset(50, 50)), yellow),
      greaterThan(3),
    );
  });

  testWidgets('What a style draws is behind the sign', (tester) async {
    await show(
      tester,
      RawWorkState.failed,
      style: const Style(painter: _Filled(yellow)),
    );
    await tester.pumpAndSettle();
    final pixels = await picture(tester);
    expect(pixels.at(const Offset(50, 36)), yellow);
    expect(pixels.at(const Offset(50, 50)), isNot(yellow));
    final change = await film(
      tester,
      () => show(
        tester,
        RawWorkState.failed,
        style: const Style(painter: _Filled(blue)),
      ),
    );
    expectSmooth(change, 'Another painter');
  });

  testWidgets('It grows with the letters', (tester) async {
    Widget inText(Widget mark) => Text.rich(
      TextSpan(
        children: [
          WidgetSpan(alignment: PlaceholderAlignment.middle, child: mark),
        ],
      ),
    );
    Size sizeOf() => tester.getRect(find.byType(StyledContainer).last).size;
    for (final around in [null, inText]) {
      await show(tester, RawWorkState.done, textScale: 2, around: around);
      await tester.pumpAndSettle();
      expect(sizeOf(), const Size(80, 80));
      final pixels = await picture(tester);
      expect(pixels.at(const Offset(12, 50)), isNot(paper));
      expect(pixels.at(const Offset(8, 50)), paper);
    }
    // It gets smaller if there is less space.
    await show(
      tester,
      RawWorkState.done,
      textScale: 2,
      around: (mark) => SizedBox.square(dimension: 20, child: mark),
    );
    await tester.pumpAndSettle();
    expect(sizeOf(), const Size(20, 20));
    // It looks the same, only smaller.
    final pixels = await picture(tester);
    expect(pixels.at(const Offset(41, 50)), isNot(paper));
    expect(pixels.at(const Offset(41.5, 41.5)), paper);
  });

  testWidgets('A screen reader says how it stands', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final (language, words) in const [
      ('en', ['Waiting', 'Working', 'Needs you', 'Paused', 'Done', 'Failed']),
      ('de', ['Wartet', 'In Arbeit', 'Braucht dich', 'Pausiert', 'Fertig']),
    ]) {
      for (final (index, state) in RawWorkState.values.indexed) {
        await show(tester, state, locale: Locale(language));
        final said = [
          for (final node in tester.semantics.simulatedAccessibilityTraversal())
            node.label,
        ];
        expect(said, hasLength(1));
        if (language == 'en') {
          expect(said.single.toLowerCase(), words[index].toLowerCase());
        } else {
          expect(said.single, isNot(isIn(const ['', 'Done', 'Waiting'])));
        }
      }
    }
    await show(tester, RawWorkState.done, semanticLabel: 'Sent');
    expect(tester.heard('Sent').label, 'Sent');
    await show(tester, RawWorkState.done, semanticLabel: '');
    expect(tester.semantics.simulatedAccessibilityTraversal(), isEmpty);
    semantics.dispose();
  });

  testWidgets('In Arabic, the question mark is the other way round', (
    tester,
  ) async {
    Future<Pixels> look(RawWorkState state, String language) async {
      await show(tester, state, locale: Locale(language));
      await tester.pumpAndSettle();
      return picture(tester);
    }

    for (final state in RawWorkState.values) {
      if (state == RawWorkState.working) continue;
      final one = await look(state, 'en'), other = await look(state, 'ar');
      final isMirrored = state == RawWorkState.needsYou;
      expect(one.differencesTo(other), isMirrored ? greaterThan(20) : 0);
      if (!isMirrored) continue;
      var differences = 0;
      for (var y = 0.5; y < 100; y++) {
        for (var x = 0.5; x < 100; x++) {
          final a = one.at(Offset(x, y)), b = other.at(Offset(100 - x, y));
          if ((a.computeLuminance() - b.computeLuminance()).abs() > 0.1) {
            differences++;
          }
        }
      }
      expect(differences, 0);
    }
  });

  testWidgets('It is the mark of an entry in a timeline', (tester) async {
    final semantics = tester.ensureSemantics();
    Future<void> showEntry(RawWorkState state, {double textScale = 1}) {
      tester.resize(const Size(400, 300));
      return tester.pumpWidget(
        app(
          textScale: textScale,
          StyledTimeline(
            entries: [
              StyledTimelineEntry(
                title: const Text('Send it'),
                icon: StyledWorkMark(state: state),
              ),
              const StyledTimelineEntry(title: Text('Read it')),
            ],
          ),
        ),
      );
    }

    for (final textScale in [1.0, 2.0]) {
      await showEntry(RawWorkState.waiting, textScale: textScale);
      await tester.pumpAndSettle();
      expect(tester.getSize(mark), Size.square(20 * textScale));
      final title = tester.getRect(find.text('Send it'));
      expect(title.left - tester.getRect(mark).right, 12);
      expect(
        title.center.dy,
        moreOrLessEquals(tester.getCenter(mark).dy, epsilon: 2 * textScale),
      );
      expect(tester.heard(RegExp('Send it')).label, 'Waiting\nSend it');
    }
    // It turns into the next one, and doesn't start again.
    final before = tester.state(find.byType(RawWorkMark));
    await showEntry(RawWorkState.done, textScale: 2);
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.state(find.byType(RawWorkMark)), before);
    await tester.pumpAndSettle();
    expect(tester.heard(RegExp('Send it')).label, 'Done\nSend it');
    semantics.dispose();
  });

  testWidgets('It keeps its own look in a timeline', (tester) async {
    Future<Color> colorIn(Style? markStyle) async {
      tester.resize(const Size(200, 100));
      await tester.pumpWidget(
        filmed(
          app(
            theme: const StyledThemeData(timelineMark: Style(color: red)),
            StyledTimeline(
              markStyle: const Style(color: green),
              entries: [
                StyledTimelineEntry(
                  title: const Text('Send it'),
                  // There is nothing to see of a key.
                  icon: const KeyedSubtree(
                    child: StyledWorkMark(state: RawWorkState.waiting),
                  ),
                  markStyle: markStyle,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return colorAt(tester, tester.getCenter(mark));
    }

    expect(await colorIn(null), paper);
    // This is only for that mark, so it is behind it.
    expect(await colorIn(const Style(color: yellow)), yellow);
  });
}

class _Counter extends CustomPainter {
  _Counter(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_Counter oldDelegate) => false;
}

/// Fills a box with a color, whatever its style says.
class _Filled extends StylePainter {
  const _Filled(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, StyledBox box) =>
      canvas.drawPath(box.path, Paint()..color = color);

  @override
  StylePainter? lerpTo(StylePainter next, double t) =>
      next is _Filled ? _Filled(Color.lerp(color, next.color, t)!) : null;

  @override
  bool operator ==(Object other) => other is _Filled && other.color == color;

  @override
  int get hashCode => color.hashCode;
}
