import 'package:animated_styled_ui/src/fading.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const thing = ValueKey('thing'), other = ValueKey('other');
  const box = SizedBox(key: thing, width: 100, height: 40);

  /// Something that is there all the time, beside a [child] in the same page.
  Widget page(Widget child) => app(
    isCentered: false,
    Stack(
      children: [
        child,
        const SizedBox(key: other, width: 10, height: 10),
      ],
    ),
  );
  RenderBox boxOf(WidgetTester tester, Key key) =>
      tester.renderObject<RenderBox>(find.byKey(key));

  final cases = <String, (Widget Function(Widget), double)>{
    'all of it': ((it) => it, 1),
    'a part of the light': ((it) => Opacity(opacity: 0.4, child: it), 0.4),
    'less in two of them': (
      (it) => Opacity(
        opacity: 0.5,
        child: RepaintBoundary(child: Opacity(opacity: 0.5, child: it)),
      ),
      0.25,
    ),
    'what an animation says': (
      (it) =>
          FadeTransition(opacity: const AlwaysStoppedAnimation(0.3), child: it),
      0.3,
    ),
    'what a style says': (
      (it) => StyledContainer(style: const Style(opacity: 0.6), child: it),
      0.6,
    ),
    'a part of the light in a list': (
      (it) => SizedBox.square(
        dimension: 200,
        child: CustomScrollView(
          slivers: [
            SliverOpacity(opacity: 0.7, sliver: SliverToBoxAdapter(child: it)),
          ],
        ),
      ),
      0.7,
    ),
    'nothing offstage': ((it) => Offstage(child: it), 0),
    'nothing on another tab': (
      (it) => IndexedStack(children: [const SizedBox(), it]),
      0,
    ),
    'nothing that is invisible': ((it) => Opacity(opacity: 0, child: it), 0),
  };
  for (final MapEntry(key: name, value: (wrap, visibility)) in cases.entries) {
    testWidgets('There is $name', (tester) async {
      final here = FadeMark(), there = FadeMark();
      addTearDown(here.dispose);
      addTearDown(there.dispose);
      expect(here.visibilityBeside(there), isNull);
      await tester.pumpWidget(
        Opacity(
          // This is around both of them.
          opacity: 0.5,
          child: page(Stack(children: [wrap(_Marked(here)), _Marked(there)])),
        ),
      );
      expect(
        here.visibilityBeside(there),
        moreOrLessEquals(visibility, epsilon: 0.01),
      );
      await tester.pumpWidget(page(_Marked(there)));
      expect(here.visibilityBeside(there), 0);
      await tester.pumpWidget(page(const SizedBox()));
      expect(here.visibilityBeside(there), isNull);
    });
  }

  testWidgets('It knows which part nothing cuts off', (tester) async {
    Rect? part(WidgetTester tester) =>
        visiblePartOf(boxOf(tester, thing), other: boxOf(tester, other));
    await tester.pumpWidget(ClipRect(child: page(box)));
    expect(part(tester), isNull);
    final scroll = ScrollController(initialScrollOffset: 10);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      page(
        // In here, everything is twice as large.
        Transform.scale(
          scale: 2,
          child: SizedBox(
            width: 60,
            height: 120,
            child: ListView(
              controller: scroll,
              children: const [
                Align(alignment: Alignment.topLeft, child: box),
                SizedBox(height: 300),
              ],
            ),
          ),
        ),
      ),
    );
    expect(part(tester), const Rect.fromLTRB(0, 10, 60, 130));
    // Two of them.
    await tester.pumpWidget(
      page(
        const ClipRect(
          clipper: _Clip(Rect.fromLTRB(0, 0, 50, 50)),
          child: ClipRect(
            clipper: _Clip(Rect.fromLTRB(20, -10, 80, 30)),
            child: box,
          ),
        ),
      ),
    );
    expect(part(tester), const Rect.fromLTRB(20, 0, 50, 30));
    // Nothing is left of something without a size.
    await tester.pumpWidget(
      page(ClipRect(child: Transform.scale(scale: 0, child: box))),
    );
    expect(part(tester), Rect.zero);
  });

  testWidgets('It finds the way to anything else', (tester) async {
    await tester.pumpWidget(
      app(
        isCentered: false,
        Stack(
          children: [
            Positioned(
              left: 200,
              top: 100,
              child: Transform.scale(
                scale: 2,
                alignment: Alignment.topLeft,
                child: box,
              ),
            ),
            const Positioned(
              left: 300,
              top: 300,
              child: RotatedBox(
                quarterTurns: 1,
                child: SizedBox(key: other, width: 50, height: 20),
              ),
            ),
          ],
        ),
      ),
    );
    final way = wayBetween(boxOf(tester, thing), boxOf(tester, other))!;
    // The other one starts at its top right corner, and goes down.
    expect(
      MatrixUtils.transformRect(way, const Rect.fromLTWH(0, 0, 100, 40)),
      within(distance: 0.01, from: const Rect.fromLTRB(-200, -80, -120, 120)),
    );
    await tester.pumpWidget(
      app(
        Column(
          children: [
            box,
            Transform.scale(
              scale: 0,
              child: const SizedBox(key: other, width: 50, height: 20),
            ),
          ],
        ),
      ),
    );
    expect(wayBetween(boxOf(tester, thing), boxOf(tester, other)), isNull);
  });
}

/// Marks the place where it is.
class _Marked extends LeafRenderObjectWidget {
  const _Marked(this.mark);

  final FadeMark mark;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMarked(mark);
}

class _RenderMarked extends RenderBox {
  _RenderMarked(this.mark);

  final FadeMark mark;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(const Size(30, 20));

  @override
  bool get sizedByParent => true;

  @override
  void paint(PaintingContext context, Offset offset) => mark.paint(context);
}

class _Clip extends CustomClipper<Rect> {
  const _Clip(this.rect);

  final Rect rect;

  @override
  Rect getClip(Size size) => rect;

  @override
  Rect getApproximateClipRect(Size size) => rect;

  @override
  bool shouldReclip(_Clip oldClipper) => oldClipper.rect != rect;
}
