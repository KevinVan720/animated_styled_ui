import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

const _red = Color(0xFFFF0000), _blue = Color(0xFF0000FF);

/// A container that is only there once it has something to do. Nobody may see
/// the difference.
void main() {
  const motion = StyleMotion.curve(Duration(milliseconds: 100));
  final box = find.byType(StyledContainer);

  Widget lazy(
    Style style, {
    bool hidden = false,
    VoidCallback? onEnd,
    Widget child = const _Words(),
  }) => app(
    LazyContainer(
      style: style.merge(const Style(motion: motion)),
      hidden: hidden,
      startsHidden: false,
      onEnd: onEnd,
      child: child,
    ),
  );

  Color? colorOf(WidgetTester tester) =>
      DefaultTextStyle.of(tester.element(find.byType(Text))).style.color;

  testWidgets('A text has no box until something changes', (tester) async {
    await tester.pumpWidget(lazy(const Style()));
    expect(box, findsNothing);
    await tester.pumpWidget(
      lazy(const Style(textStyle: TextStyle(color: _red))),
    );
    expect(box, findsOne);
  });

  testWidgets('Another child is not a change', (tester) async {
    const style = Style(textStyle: TextStyle(color: _red));
    await tester.pumpWidget(lazy(style));
    await tester.pumpWidget(lazy(style, child: const Text('others')));
    expect(box, findsNothing);
    expect(find.text('others'), findsOne);
  });

  testWidgets('The first change is as smooth as any other', (tester) async {
    await tester.pumpWidget(
      lazy(const Style(textStyle: TextStyle(color: _red))),
    );
    expect(box, findsNothing);
    await tester.pumpWidget(
      lazy(const Style(textStyle: TextStyle(color: _blue))),
    );
    expect(colorOf(tester), _red);
    await tester.pump(const Duration(milliseconds: 50));
    expect(colorOf(tester)!.r, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(colorOf(tester), _blue);
  });

  testWidgets('Space comes smoothly', (tester) async {
    await tester.pumpWidget(lazy(const Style()));
    final before = tester.getSize(find.byType(LazyContainer));
    await tester.pumpWidget(lazy(const Style(padding: EdgeInsets.all(20))));
    expect(tester.getSize(find.byType(LazyContainer)), before);
    await tester.pump(const Duration(milliseconds: 50));
    final height = tester.getSize(find.byType(LazyContainer)).height;
    expect(height - before.height, inExclusiveRange(0, 40));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(LazyContainer)),
      Size(before.width + 40, before.height + 40),
    );
  });

  testWidgets('Space alone needs no box, and can also change', (tester) async {
    Style around(double space) => Style(
      margin: EdgeInsetsDirectional.only(start: space),
      padding: EdgeInsets.all(space),
    );
    Rect words() => tester.getRect(find.byType(_Words));
    Rect all() => tester.getRect(find.byType(LazyContainer));
    await tester.pumpWidget(lazy(around(10)));
    expect(box, findsNothing);
    expect(words().topLeft - all().topLeft, const Offset(20, 10));
    expect(all().bottomRight - words().bottomRight, const Offset(10, 10));

    await tester.pumpWidget(lazy(around(20)));
    expect(box, findsOne);
    expect(words().topLeft - all().topLeft, const Offset(20, 10));
    await tester.pump(const Duration(milliseconds: 50));
    expect(words().left - all().left, inExclusiveRange(20, 40));
    await tester.pumpAndSettle();
    expect(words().topLeft - all().topLeft, const Offset(40, 20));
  });

  testWidgets('What is not there yet needs no box, but comes smoothly', (
    tester,
  ) async {
    const style = Style(hidden: Style(height: 0, opacity: 0));
    Widget note(Widget? child) => app(
      LazyContainer(
        style: style.merge(const Style(motion: motion)),
        hidden: child == null,
        startsHidden: false,
        child: child,
      ),
    );
    double height() => tester.getSize(find.byType(LazyContainer)).height;
    await tester.pumpWidget(note(null));
    expect(box, findsNothing);
    expect(height(), 0);

    await tester.pumpWidget(note(const _Words()));
    expect(box, findsOne);
    var before = 0.0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 10));
      expect(height() - before, inInclusiveRange(0, 4));
      before = height();
    }
    expect(before, tester.getSize(find.byType(_Words)).height);
  });

  testWidgets('An empty one is as large as with a box', (tester) async {
    Widget around(Widget box) => app(
      Row(
        children: [
          Expanded(key: const Key('wide'), child: box),
          IntrinsicWidth(key: const Key('narrow'), child: box),
        ],
      ),
    );
    List<Size> sizes() => [
      for (final key in ['wide', 'narrow'])
        tester.getSize(find.byKey(Key(key))),
    ];
    const style = Style(hidden: Style(height: 0));
    await tester.pumpWidget(
      around(const LazyContainer(style: style, hidden: true)),
    );
    expect(box, findsNothing);
    final without = sizes();
    await tester.pumpWidget(
      around(
        const StyledContainer.controlled(
          style: style,
          states: {},
          hidden: true,
          startsHidden: false,
        ),
      ),
    );
    expect(box, findsNWidgets(2));
    expect(sizes(), without);
    expect(without.first.width, greaterThan(100));
  });

  testWidgets('A box can also close the first time', (tester) async {
    const style = Style(hidden: Style(height: 0));
    var ends = 0;
    await tester.pumpWidget(lazy(style));
    final before = tester.getSize(find.byType(LazyContainer)).height;
    expect(box, findsNothing);
    await tester.pumpWidget(lazy(style, hidden: true, onEnd: () => ends++));
    // It starts from the size that it had.
    expect(tester.getSize(find.byType(LazyContainer)).height, before);
    await tester.pump(const Duration(milliseconds: 50));
    final height = tester.getSize(find.byType(LazyContainer)).height;
    expect(height, inExclusiveRange(0, before));
    expect(ends, 0);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(LazyContainer)).height, 0);
    expect(ends, 1);
  });

  testWidgets('Without a motion, it changes at once', (tester) async {
    const style = Style(hidden: Style(height: 0));
    Widget still({required bool hidden}) => app(
      LazyContainer(
        style: style.merge(const Style(motion: StyleMotion.none)),
        hidden: hidden,
        startsHidden: false,
        child: const _Words(),
      ),
    );
    await tester.pumpWidget(still(hidden: false));
    expect(box, findsNothing);
    await tester.pumpWidget(still(hidden: true));
    expect(tester.getSize(find.byType(LazyContainer)).height, 0);
    await tester.pumpAndSettle();
  });

  testWidgets('What comes from somewhere has a box at once', (tester) async {
    await tester.pumpWidget(
      app(
        const LazyContainer(
          style: Style(motion: motion, hidden: Style(opacity: 0)),
          child: _Words(),
        ),
      ),
    );
    expect(box, findsOne);
    await tester.pumpAndSettle();
  });

  testWidgets('It gets a box when an animation sets out, and follows it', (
    tester,
  ) async {
    const wide = Style(padding: EdgeInsets.all(20));
    final value = AnimationController(vsync: tester);
    addTearDown(value.dispose);
    Widget page({required bool hasBegun}) => app(
      LazyContainer(
        style: const Style(motion: motion),
        animations: [
          Keyframes(const [
            Style(padding: EdgeInsets.zero),
            wide,
          ], timeline: StyleTimeline.animation(value)),
        ],
        hasBegun: hasBegun,
        startsHidden: false,
        child: const _Words(),
      ),
    );
    double space() =>
        tester.getTopLeft(find.byType(_Words)).dy -
        tester.getTopLeft(find.byType(LazyContainer)).dy;
    await tester.pumpWidget(page(hasBegun: false));
    final state = tester.state(find.byType(_Words));
    expect(box, findsNothing);
    await tester.pumpWidget(page(hasBegun: true));
    expect(box, findsOne);
    for (final share in [0.3, 0.8, 1.0, 0.5]) {
      value.value = share;
      await tester.pump(const Duration(milliseconds: 1));
      expect(space(), moreOrLessEquals(20 * share, epsilon: 0.01));
    }
    expect(tester.state(find.byType(_Words)), same(state));
  });

  testWidgets('The child keeps its state', (tester) async {
    await tester.pumpWidget(lazy(const Style()));
    final state = tester.state(find.byType(_Words));
    await tester.pumpWidget(lazy(const Style(color: _red)));
    expect(box, findsOne);
    expect(tester.state(find.byType(_Words)), same(state));
    await tester.pumpAndSettle();
    await tester.pumpWidget(lazy(const Style()));
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(_Words)), same(state));
  });

  testWidgets('Texts and icons are the same with a box', (tester) async {
    const style = Style(
      textStyle: TextStyle(color: _red, fontSize: 20),
      textAlign: TextAlign.end,
    );
    Future<(DefaultTextStyle, IconThemeData)> inside(Widget box) async {
      late (DefaultTextStyle, IconThemeData) found;
      await tester.pumpWidget(
        app(
          DefaultTextStyle(
            style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3),
            textAlign: TextAlign.center,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            textWidthBasis: TextWidthBasis.longestLine,
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: false,
            ),
            child: IconTheme(
              data: const IconThemeData(size: 30, color: _blue, opacity: 0.5),
              child: box,
            ),
          ),
        ),
      );
      final context = tester.element(find.byType(SizedBox).last);
      found = (DefaultTextStyle.of(context), IconTheme.of(context));
      return found;
    }

    const child = SizedBox(width: 7);
    final (texts, icons) = await inside(
      const LazyContainer(style: style, child: child),
    );
    expect(box, findsNothing);
    final (textsInBox, iconsInBox) = await inside(
      const StyledContainer.controlled(style: style, states: {}, child: child),
    );
    expect(box, findsOne);
    expect(texts.style, textsInBox.style);
    expect(texts.textAlign, textsInBox.textAlign);
    expect(texts.softWrap, textsInBox.softWrap);
    expect(texts.overflow, textsInBox.overflow);
    expect(texts.maxLines, textsInBox.maxLines);
    expect(texts.textWidthBasis, textsInBox.textWidthBasis);
    expect(texts.textHeightBehavior, textsInBox.textHeightBehavior);
    expect(icons, iconsInBox);
  });
}

class _Words extends StatefulWidget {
  const _Words();

  @override
  State<_Words> createState() => _WordsState();
}

class _WordsState extends State<_Words> {
  @override
  Widget build(BuildContext context) => const Text('words');
}
