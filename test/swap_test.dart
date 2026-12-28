import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/seen.dart';

/// One frame.
const _frame = Duration(milliseconds: 16);

void main() {
  // Slow, and always as fast, so that a test knows where everything is.
  const slow = StyleMotion.curve(Duration(milliseconds: 100));

  Widget words(
    String value, {
    AlignmentGeometry? alignment,
    Style? style,
    void Function(String value)? onBuild,
  }) => StyledSwap(
    value: value,
    alignment: alignment,
    style: style,
    builder: (context, value) {
      onBuild?.call(value);
      return Text(value);
    },
  );

  /// How far the box around a text is from where it stands by itself.
  Offset movedOf(WidgetTester tester, String text) {
    final box = find.ancestor(
      of: find.text(text),
      matching: find.byType(StyledContainer),
    );
    return tester.getTopLeft(find.text(text)) - tester.getTopLeft(box.first);
  }

  testWidgets('There is only a text while nothing changes', (tester) async {
    await tester.pumpWidget(app(words('Copy')));
    expect(find.byType(StyledContainer), findsNothing);
    expect(
      tester.getSize(find.byType(StyledSwap<String>)),
      tester.getSize(find.text('Copy')),
    );

    await tester.pumpWidget(app(words('Copied')));
    await tester.pump(_frame);
    expect(find.text('Copy'), findsOne);
    expect(find.text('Copied'), findsOne);
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsNothing);
    expect(
      tester.getSize(find.byType(StyledSwap<String>)),
      tester.getSize(find.text('Copied')),
    );
  });

  testWidgets('The old one goes on where the new one came from', (
    tester,
  ) async {
    const style = Style(
      motion: slow,
      hidden: Style(offset: Offset(20, 10), opacity: 1),
    );
    await tester.pumpWidget(app(words('One', style: style)));
    final place = tester.getTopLeft(find.text('One'));
    await tester.pumpWidget(app(words('Two', style: style)));
    final first = tester.getTopLeft(find.text('Two'));
    expect(first, offsetMoreOrLessEquals(place + const Offset(20, 10)));
    expect(tester.getTopLeft(find.text('One')), offsetMoreOrLessEquals(place));

    await tester.pump(_frame);
    for (var i = 0; i < 5; i++) {
      await tester.pump(_frame);
      // They go the same way, always as far from each other.
      expect(
        tester.getTopLeft(find.text('Two')) -
            tester.getTopLeft(find.text('One')),
        offsetMoreOrLessEquals(const Offset(20, 10), epsilon: 0.01),
      );
      final gone = tester.getTopLeft(find.text('One')) - place;
      expect(gone.dx, inExclusiveRange(-20, 0));
    }
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Two')), offsetMoreOrLessEquals(place));
  });

  testWidgets('A part of its size is also the other way round', (tester) async {
    const style = Style(
      motion: slow,
      hidden: Style(offsetFraction: Offset(0, 1), opacity: 1),
    );
    await tester.pumpWidget(app(words('One', style: style)));
    final Rect(:top, :height) = tester.getRect(find.text('One'));
    await tester.pumpWidget(app(words('Two', style: style)));
    await tester.pump(_frame);
    await tester.pump(_frame * 3);
    final one = tester.getTopLeft(find.text('One')).dy;
    final two = tester.getTopLeft(find.text('Two')).dy;
    expect(one, inExclusiveRange(top - height, top));
    expect(two - one, moreOrLessEquals(height, epsilon: 0.01));
    await tester.pumpAndSettle();
  });

  testWidgets('So are its turns', (tester) async {
    const style = Style(
      motion: slow,
      width: 40,
      height: 40,
      hidden: Style(turns: 0.25, opacity: 1),
    );
    Widget box(int value) => app(
      StyledSwap(
        value: value,
        style: style,
        builder: (context, value) => SizedBox.square(key: ValueKey(value)),
      ),
    );
    await tester.pumpWidget(box(1));
    await tester.pumpWidget(box(2));
    await tester.pump(_frame);
    await tester.pump(_frame * 2);
    // The middle of the upper edge of each one, seen from the middle of both.
    double sideOf(int value) {
      final box = find.byKey(ValueKey(value));
      final middle = tester.getCenter(find.byType(StyledSwap<int>));
      final edge = (tester.getTopLeft(box) + tester.getTopRight(box)) / 2;
      return edge.dx - middle.dx;
    }

    expect(sideOf(2), greaterThan(1));
    expect(sideOf(1), lessThan(-1));
    await tester.pumpAndSettle();
    expect(sideOf(2), moreOrLessEquals(0, epsilon: 0.01));
  });

  testWidgets('Everything else in the hidden look is the same for both', (
    tester,
  ) async {
    const style = Style(
      color: blue,
      motion: slow,
      hidden: Style(color: red, scale: 0.5, opacity: 0.2),
    );
    await tester.pumpWidget(app(words('One', style: style)));
    await tester.pumpWidget(app(words('Two', style: style)));
    await tester.pump(_frame);
    await tester.pump(_frame * 2);
    // As much as there is of the new one is gone of the old one.
    final (one, two) = (find.text('One'), find.text('Two'));
    expect(tester.visibilityOf(two), inExclusiveRange(0.2, 1));
    expect(
      tester.visibilityOf(one) + tester.visibilityOf(two),
      moreOrLessEquals(1.2, epsilon: 0.01),
    );
    final usual = tester.getSize(one).height;
    final heights = [
      for (final text in [one, two]) tester.paintedRectOf(text).height / usual,
    ];
    expect(heights.last, inExclusiveRange(0.5, 1));
    expect(heights.first + heights.last, moreOrLessEquals(1.5, epsilon: 0.01));
    await tester.pumpAndSettle();
  });

  testWidgets('Whoever says how it comes only gets that', (tester) async {
    for (final (hidden, isUsual) in const [
      (Style(), true),
      (Style(opacity: 0.5), true),
      (Style(offsetFraction: Offset(1, 0)), false),
      (Style(offset: Offset(9, 0)), false),
      (Style(scale: 0), false),
      (Style(turns: 1), false),
    ]) {
      final style = Style(motion: slow, hidden: hidden);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(words('One', style: style)));
      final middle = tester.getCenter(find.text('One')).dy;
      await tester.pumpWidget(app(words('Two', style: style)));
      expect(
        tester.paintedRectOf(find.text('Two')).center.dy,
        moreOrLessEquals(isUsual ? middle + 6 : middle, epsilon: 0.01),
        reason: '$hidden',
      );
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Its place grows with the motion of the style', (tester) async {
    const style = Style(motion: slow);
    double width() => tester.getSize(find.byType(StyledSwap<String>)).width;
    await tester.pumpWidget(app(words('One', style: style)));
    final before = width();
    await tester.pumpWidget(app(words('One and all of the others')));
    expect(width(), before);
    final widths = <double>[];
    await tester.everyFrame(() => widths.add(width()));
    final after = tester.getSize(find.text('One and all of the others')).width;
    expect(widths.last, after);
    for (var i = 1; i < widths.length; i++) {
      expect(widths[i] - widths[i - 1], inInclusiveRange(0, after / 3));
    }

    await tester.pumpWidget(
      app(words('One', style: const Style(motion: StyleMotion.none))),
    );
    await tester.pump(_frame);
    expect(width(), before);
  });

  testWidgets('Changed back on the way, the first one comes back', (
    tester,
  ) async {
    const style = Style(
      motion: slow,
      hidden: Style(offset: Offset(0, 20)),
    );
    await tester.pumpWidget(app(words('One', style: style)));
    final place = tester.getTopLeft(find.text('One')).dy;
    await tester.pumpWidget(app(words('Two', style: style)));
    await tester.pump(_frame);
    await tester.pump(_frame * 3);
    final way = tester.getTopLeft(find.text('One')).dy;
    expect(way, lessThan(place));
    final other = tester.getTopLeft(find.text('Two')).dy;

    await tester.pumpWidget(app(words('One', style: style)));
    await tester.pump();
    // Nothing jumps, and both turn around on their side.
    expect(
      tester.getTopLeft(find.text('One')).dy,
      moreOrLessEquals(way, epsilon: 0.5),
    );
    expect(
      tester.getTopLeft(find.text('Two')).dy,
      moreOrLessEquals(other, epsilon: 0.5),
    );
    await tester.pump(_frame);
    expect(
      tester.getTopLeft(find.text('One')).dy,
      inExclusiveRange(way, place),
    );
    expect(tester.getTopLeft(find.text('Two')).dy, greaterThan(other));
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsNothing);
    expect(tester.getTopLeft(find.text('One')).dy, place);
  });

  testWidgets('With an alignment, they stay there', (tester) async {
    const long = 'Everything is saved', style = Style(motion: slow);
    const end = AlignmentDirectional.centerEnd;
    await tester.pumpWidget(app(words('Save', alignment: end, style: style)));
    await tester.pumpWidget(app(words(long, alignment: end, style: style)));
    for (var i = 0; i < 5; i++) {
      await tester.pump(_frame);
      final place = tester.getRect(find.byType(StyledSwap<String>));
      expect(
        tester.getRect(find.text('Save')).right,
        moreOrLessEquals(place.right, epsilon: 0.1),
      );
      expect(
        tester.getRect(find.text(long)).right,
        moreOrLessEquals(place.right, epsilon: 0.1),
      );
    }
    await tester.pumpAndSettle();
  });

  testWidgets('With a clip, nobody sees anything beside its place', (
    tester,
  ) async {
    // They come from far away.
    const style = Style(
      motion: slow,
      hidden: Style(opacity: 1, offset: Offset(100, 0)),
    );
    Future<Color> beside(Clip? clip) async {
      Widget page(int value) => filmed(
        app(
          StyledSwap(
            value: value,
            style: style.merge(Style(clipBehavior: clip)),
            builder: (context, _) => const SizedBox.square(
              dimension: 40,
              child: ColoredBox(color: red),
            ),
          ),
        ),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(page(1));
      await tester.pumpWidget(page(2));
      await tester.pump();
      return colorAt(tester, const Offset(500, 300));
    }

    expect(await beside(null), red);
    expect(await beside(Clip.none), red);
    expect(await beside(Clip.hardEdge), paper);
  });

  testWidgets(
    'What is too wide for its place is cut off, except without a clip',
    (tester) async {
      Future<Color> beside(Clip? clip) async {
        Widget page(double width) => filmed(
          app(
            StyledSwap(
              value: width,
              alignment: Alignment.centerLeft,
              style: const Style(
                motion: slow,
                hidden: Style(opacity: 1),
              ).merge(Style(clipBehavior: clip)),
              builder: (context, width) => SizedBox(
                width: width,
                height: 40,
                child: const ColoredBox(color: red),
              ),
            ),
          ),
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(page(200));
        await tester.pumpWidget(page(40));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        // The old one is still as wide as before.
        final place = tester.getRect(find.byType(StyledSwap<double>));
        expect(place.width, inExclusiveRange(40, 190));
        return colorAt(tester, place.centerRight + const Offset(5, 0));
      }

      expect(await beside(null), paper);
      expect(await beside(Clip.antiAlias), paper);
      expect(await beside(Clip.none), red);
    },
  );

  testWidgets('Each one is in a box with the whole look', (tester) async {
    const style = Style(
      color: blue,
      padding: EdgeInsets.all(10),
      margin: EdgeInsets.all(30),
    );
    await tester.pumpWidget(app(words('One', style: style)));
    final box = find.ancestor(
      of: find.text('One'),
      matching: find.byType(StyledContainer),
    );
    expect(
      tester.getSize(box.first),
      tester.getSize(find.text('One')) + const Offset(20, 20),
    );
    expect(
      tester.getSize(find.byType(StyledSwap<String>)),
      tester.getSize(find.text('One')) + const Offset(80, 80),
    );
    // Nobody could read dark texts on this.
    expect(tester.textStyleOf('One').color, paper);

    await tester.pumpWidget(app(words('Two', style: style)));
    await tester.pump(_frame);
    expect(tester.textStyleOf('One').color, paper);
    expect(tester.textStyleOf('Two').color, paper);
    await tester.pumpAndSettle();
  });

  testWidgets('A theme says what all of them are like', (tester) async {
    const theme = StyledThemeData(
      swap: Style(padding: EdgeInsets.all(8), motion: StyleMotion.none),
    );
    await tester.pumpWidget(app(theme: theme, words('One')));
    expect(
      tester.getSize(find.byType(StyledSwap<String>)),
      tester.getSize(find.text('One')) + const Offset(16, 16),
    );
    await tester.pumpWidget(app(theme: theme, words('Two')));
    await tester.pump(_frame);
    expect(find.text('One'), findsNothing);
  });

  testWidgets('A new look moves there, also on the way', (tester) async {
    Widget page(String value, double space) => app(
      words(
        value,
        style: Style(color: blue, padding: EdgeInsets.all(space), motion: slow),
      ),
    );
    double left() => movedOf(tester, 'Two').dx;
    await tester.pumpWidget(page('One', 4));
    await tester.pumpWidget(page('Two', 4));
    await tester.pump(_frame);
    await tester.pumpWidget(page('Two', 24));
    expect(left(), moreOrLessEquals(4, epsilon: 0.01));
    await tester.pump(_frame);
    await tester.pump(_frame);
    expect(left(), inExclusiveRange(4, 24));
    await tester.pumpAndSettle();
    expect(left(), 24);

    // And while nothing else happens.
    await tester.pumpWidget(page('Two', 4));
    expect(left(), 24);
    await tester.pump(_frame);
    await tester.pump(_frame);
    expect(left(), inExclusiveRange(4, 24));
    await tester.pumpAndSettle();
    expect(left(), 4);
  });

  testWidgets('A word in a sentence stays on the line', (tester) async {
    double baselineOf(String text) => tester.baselineOf(find.text(text));
    Widget sentence(String value) => app(
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          const Text('It is'),
          words(
            value,
            style: const Style(motion: slow, hidden: Style()),
          ),
          const Text('now'),
        ],
      ),
    );
    await tester.pumpWidget(sentence('open'));
    final line = baselineOf('now');
    expect(baselineOf('open'), line);
    await tester.pumpWidget(sentence('closed'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(_frame);
      expect(baselineOf('now'), line);
      // It comes from 6 pixels below that.
      expect(baselineOf('closed'), inInclusiveRange(line, line + 6));
    }
    await tester.pumpAndSettle();
    expect(baselineOf('closed'), line);
  });

  testWidgets('In the middle of a text, a word looks like those around it', (
    tester,
  ) async {
    const red = Color(0xFF7C2D12);
    Widget page(String value, {double textScale = 1}) => app(
      textScale: textScale,
      Text.rich(
        TextSpan(
          text: 'It is ',
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: words(value),
            ),
            const TextSpan(text: ' now'),
          ],
        ),
        style: const TextStyle(color: red, fontSize: 23, fontWeight: .w700),
      ),
    );
    for (final scale in [1.0, 2.0]) {
      for (final word in ['open', 'closed']) {
        await tester.pumpWidget(page(word, textScale: scale));
        await tester.pumpAndSettle();
        final style = tester.textStyleOf(word);
        expect(
          (style.color, style.fontSize, style.fontWeight),
          (red, 23, FontWeight.w700),
        );
        // The text has already made it as large as its words.
        expect(
          tester.getRect(find.text(word)).height,
          tester.getRect(find.byType(RichText).first).height,
        );
      }
    }
  });

  testWidgets('An icon in a button has its size and its color', (tester) async {
    var isPlaying = false;
    late StateSetter change;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder: (context, setState) {
            change = setState;
            return StyledButton(
              onPressed: () => setState(() => isPlaying = !isPlaying),
              icon: StyledSwap(
                value: isPlaying,
                builder: (context, isPlaying) =>
                    StyledGlyph(isPlaying ? RawGlyph.remove : RawGlyph.add),
              ),
              child: const Text('Play'),
            );
          },
        ),
      ),
    );
    final button = tester.getRect(find.byType(StyledButton));
    final label = tester.getRect(find.text('Play'));
    IconThemeData iconOf(RawGlyph glyph) => IconTheme.of(
      tester.element(
        find.byWidgetPredicate((w) => w is StyledGlyph && w.role == glyph),
      ),
    );
    final before = iconOf(RawGlyph.add);
    await tester.tap(find.byType(StyledButton));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(_frame);
      final during = iconOf(RawGlyph.remove);
      expect(during.size, before.size);
      expect(during.color, before.color);
      expect(tester.getSize(find.byType(StyledButton)), button.size);
      expect(
        tester.getRect(find.text('Play')).center,
        offsetMoreOrLessEquals(label.center, epsilon: 0.5),
      );
    }
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is StyledGlyph),
      findsOne,
      reason: 'The old one is gone.',
    );
    change(() {});
    await tester.pump();
    expect(isPlaying, isTrue);
  });

  testWidgets('Only the new one can be used and heard', (tester) async {
    final semantics = tester.ensureSemantics();
    final pressed = <int>[];
    Widget cards(int value) => app(
      StyledSwap(
        value: value,
        builder: (context, value) => StyledCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Card $value'),
              StyledButton(
                onPressed: () => pressed.add(value),
                child: Text('Press $value'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(cards(1));
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(pressed, [1]);
    pressed.clear();
    await tester.pumpWidget(cards(2));
    await tester.pump(_frame);
    await tester.pump(_frame);
    expect(find.text('Card 1'), findsOne);
    expect(find.semantics.byLabel('Card 1'), findsNothing);
    expect(find.semantics.byLabel('Press 1'), findsNothing);
    expect(find.semantics.byLabel('Card 2'), findsOne);
    // The new button takes the focus of the old one.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, [2]);
    await tester.tapAt(tester.getCenter(find.text('Press 2')));
    expect(pressed, [2, 2]);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('It keeps what is in it when it comes and when it is there', (
    tester,
  ) async {
    Widget page(int value) => app(
      StyledSwap(
        value: value,
        builder: (context, value) => Keeper(
          0,
          builder: (count, onChanged) => GestureDetector(
            onTap: () => onChanged(count + 1),
            child: Text('$value: $count'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(page(1));
    await tester.tap(find.text('1: 0'));
    await tester.pump();
    await tester.pumpWidget(page(2));
    await tester.pump(_frame);
    await tester.pump(_frame);
    await tester.tap(find.text('2: 0'));
    await tester.pump();
    expect(find.text('1: 1'), findsOne, reason: 'It is still there.');
    await tester.pumpAndSettle();
    expect(find.text('2: 1'), findsOne);

    // One that has come back also has a box, and then none again.
    await tester.pumpWidget(page(1));
    await tester.pump(_frame);
    await tester.pumpWidget(page(2));
    await tester.pumpAndSettle();
    expect(find.text('2: 1'), findsOne);
  });

  testWidgets('With less motion, it only fades', (tester) async {
    tester.wantLessMotion();
    const style = Style(
      hidden: Style(offset: Offset(0, 40), scale: 0.1, turns: 0.5),
    );
    await tester.pumpWidget(app(words('One', style: style)));
    final center = tester.getCenter(find.text('One'));
    await tester.pumpWidget(app(words('Something much longer', style: style)));
    final box = find.byType(StyledSwap<String>);
    final after = tester.getSize(find.text('Something much longer'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(_frame);
      expect(tester.getSize(box), after);
      expect(
        tester.getRect(find.text('Something much longer')),
        tester.getRect(box),
      );
      if (tester.any(find.text('One'))) {
        expect(
          tester.getCenter(find.text('One')).dy,
          moreOrLessEquals(center.dy, epsilon: 0.5),
        );
      }
    }
    await tester.pumpAndSettle();
  });

  testWidgets('It grows from the right side in Arabic', (tester) async {
    Widget row(String value) => app(
      direction: TextDirection.rtl,
      isCentered: false,
      Row(
        children: [
          words(value, style: const Style(motion: slow)),
          const Text('!'),
        ],
      ),
    );
    await tester.pumpWidget(row('One'));
    final right = tester.getRect(find.text('One')).right;
    expect(right, 800);
    await tester.pumpWidget(row('Something longer'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(_frame);
      expect(
        tester.getRect(find.text('Something longer')).right,
        moreOrLessEquals(right, epsilon: 0.1),
      );
    }
    await tester.pumpAndSettle();
  });

  testWidgets('Nothing is built again while it moves', (tester) async {
    var count = 0;
    Widget page(String value) => app(words(value, onBuild: (_) => count++));
    await tester.pumpWidget(page('One'));
    await tester.pumpWidget(page('Two'));
    await tester.pump(_frame);
    count = 0;
    for (var i = 0; i < 8; i++) {
      await tester.pump(_frame);
    }
    expect(count, 0);
    await tester.pumpAndSettle();
  });

  testWidgets('It can go away on the way', (tester) async {
    await tester.pumpWidget(app(words('One')));
    await tester.pumpWidget(app(words('Two')));
    await tester.pump(_frame);
    await tester.pumpWidget(app(const Text('Nothing')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Many changes in a row end with the last one', (tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pumpWidget(app(words('Word $i')));
      await tester.pump(_frame);
    }
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsOne);
    expect(find.text('Word 11'), findsOne);
    expect(tester.visibilityOf(find.text('Word 11')), 1);
  });
}
