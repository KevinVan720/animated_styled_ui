import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

const _red = Color(0xFFCC0000), _blue = Color(0xFF0000CC);

const _onComputers = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.linux,
  TargetPlatform.macOS,
  TargetPlatform.windows,
});

void main() {
  final bar = find.byWidgetPredicate((it) => it is RawScrollbar);

  /// Where the scrollbar draws, and with which color.
  ({Rect rect, Color color, bool isRound}) drawn(WidgetTester tester) {
    final box = tester.renderObject(
      find.descendant(of: bar, matching: find.byType(CustomPaint)).first,
    );
    late ({Rect rect, Color color, bool isRound}) all;
    expect(
      box,
      paints..something((method, arguments) {
        final path = switch (arguments.firstOrNull) {
          final Path path => path,
          final RRect box => Path()..addRRect(box),
          final Rect box => Path()..addRect(box),
          _ => null,
        };
        // The track is there, too, but nobody can see it.
        if (arguments.lastOrNull case final Paint paint
            when path != null && paint.color.a > 0) {
          final rect = path.getBounds();
          all = (
            rect: rect,
            color: paint.color,
            isRound: !path.contains(rect.topLeft + const Offset(0.5, 0.5)),
          );
          return true;
        }
        return false;
      }),
    );
    return all;
  }

  Widget list({StyledThemeData? theme, Widget? child}) => StyledApp(
    theme: theme,
    home:
        child ??
        ListView(
          children: [
            for (var i = 0; i < 50; i++)
              SizedBox(height: 40, child: Text('$i')),
          ],
        ),
  );

  Future<void> scroll(WidgetTester tester, [Finder? what]) async {
    await tester.drag(what ?? find.byType(ListView), const Offset(0, -200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('A list has the scrollbar of the theme', (tester) async {
    tester.resize(const Size(400, 600));
    await tester.pumpWidget(list());
    await scroll(tester);
    final plain = drawn(tester);
    expect(plain.rect.width, closeTo(6, 0.01));
    expect(plain.rect.right, closeTo(400 - 2, 0.01));
    expect(plain.isRound, isTrue);

    await tester.pumpWidget(
      list(
        theme: const StyledThemeData(
          scrollbarThumb: Style(
            color: _red,
            width: 10,
            margin: EdgeInsets.all(5),
            shape: RoundedRectangleBorder(),
          ),
        ),
      ),
    );
    await scroll(tester);
    final own = drawn(tester);
    expect(own.color, isSameColorAs(_red));
    expect(own.rect.width, closeTo(10, 0.01));
    expect(own.rect.right, closeTo(400 - 5, 0.01));
    expect(own.isRound, isFalse);
  }, variant: _onComputers);

  testWidgets('It can be seen on every page', (tester) async {
    for (final page in const [Color(0xFFFFFFFF), Color(0xFF101014)]) {
      await tester.pumpWidget(list(theme: StyledThemeData(pageColor: page)));
      await scroll(tester);
      final color = Color.alphaBlend(drawn(tester).color, page);
      expect(contrast(color, page), greaterThan(2), reason: '$page');
    }
  }, variant: _onComputers);

  testWidgets('It is as far from the edge at both sides and below', (
    tester,
  ) async {
    tester.resize(const Size(400, 600));
    const theme = StyledThemeData(
      scrollbarThumb: Style(margin: EdgeInsets.fromLTRB(1, 4, 7, 4)),
    );
    Widget rows(Axis axis, TextDirection direction) => list(
      theme: theme,
      child: Directionality(
        textDirection: direction,
        child: ListView(
          scrollDirection: axis,
          children: const [SizedBox.square(dimension: 4000)],
        ),
      ),
    );
    await tester.pumpWidget(rows(Axis.vertical, TextDirection.ltr));
    await scroll(tester);
    expect(drawn(tester).rect.right, closeTo(400 - 7, 0.01));
    await tester.pumpWidget(rows(Axis.vertical, TextDirection.rtl));
    await scroll(tester);
    expect(drawn(tester).rect.left, closeTo(1, 0.01));
    await tester.pumpWidget(rows(Axis.horizontal, TextDirection.ltr));
    await tester.drag(find.byType(ListView), const Offset(-200, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(drawn(tester).rect.bottom, closeTo(600 - 7, 0.01));
  }, variant: _onComputers);

  testWidgets('Sizes that make no sense draw nothing wrong', (tester) async {
    for (final size in const [double.nan, double.infinity, -3.0, 9999.0]) {
      await tester.pumpWidget(
        list(
          theme: StyledThemeData(
            scrollbarThumb: Style(width: size, margin: EdgeInsets.all(size)),
          ),
        ),
      );
      await scroll(tester);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  }, variant: _onComputers);

  testWidgets('A part of a page with another theme has its own', (
    tester,
  ) async {
    await tester.pumpWidget(
      list(
        theme: const StyledThemeData(scrollbarThumb: Style(color: _red)),
        child: StyledTheme(
          data: const StyledThemeData(scrollbarThumb: Style(color: _blue)),
          child: ListView(
            children: const [SizedBox(height: 4000, child: Text('list'))],
          ),
        ),
      ),
    );
    await scroll(tester);
    expect(drawn(tester).color, isSameColorAs(_blue));
  }, variant: _onComputers);

  testWidgets('It gets wider under a mouse, and somebody can pull it', (
    tester,
  ) async {
    tester.resize(const Size(400, 600));
    await tester.pumpWidget(list());
    await scroll(tester);
    final rest = drawn(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(200, 300));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(rest.rect.center);
    await tester.pump();
    final widths = <double>[];
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      widths.add(drawn(tester).rect.width);
    }
    expect(widths.first, lessThan(7));
    expect(widths.last, closeTo(8, 0.01));
    expect(widths, contains(inExclusiveRange(6.2, 7.8)));

    final list_ = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final before = list_.position.pixels;
    await mouse.down(rest.rect.center);
    await tester.pump(const Duration(milliseconds: 100));
    await mouse.moveBy(const Offset(0, 30));
    await mouse.moveBy(const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(list_.position.pixels, greaterThan(before + 50));
    expect(drawn(tester).color, isNot(isSameColorAs(rest.color)));
    await mouse.up();
    await mouse.moveTo(const Offset(200, 300));
    await tester.pumpAndSettle();
    await scroll(tester);
    expect(drawn(tester).rect.width, closeTo(6, 0.01));
    expect(drawn(tester).color, isSameColorAs(rest.color));
  }, variant: _onComputers);

  testWidgets('A StyledScrollArea only has its own scrollbar', (tester) async {
    await tester.pumpWidget(
      list(
        child: const StyledScrollArea(
          child: SizedBox(height: 4000, child: Text('list')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Scrollable), findsWidgets);
    expect(bar, findsNothing);
  }, variant: _onComputers);

  testWidgets('On a phone, there is none, and a list stretches', (
    tester,
  ) async {
    await tester.pumpWidget(list());
    expect(bar, findsNothing);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
    expect(
      find.byType(StretchingOverscrollIndicator),
      defaultTargetPlatform == TargetPlatform.iOS ? findsNothing : findsOne,
    );
  }, variant: TargetPlatformVariant.mobile());

  testWidgets('An app can have another behavior', (tester) async {
    await tester.pumpWidget(
      StyledApp(
        scrollBehavior: const StyledScrollBehavior().copyWith(
          scrollbars: false,
          dragDevices: PointerDeviceKind.values.toSet(),
        ),
        home: ListView(
          children: const [SizedBox(height: 4000, child: Text('list'))],
        ),
      ),
    );
    expect(bar, findsNothing);
    await tester.drag(
      find.byType(ListView),
      const Offset(0, -200),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(position.position.pixels, greaterThan(100));
  }, variant: _onComputers);
}
