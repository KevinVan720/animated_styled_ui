import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  Widget page(
    List<Widget> children, {
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    bool disableAnimations = false,
  }) => app(
    isCentered: false,
    direction: direction,
    textScale: textScale,
    disableAnimations: disableAnimations,
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  final skeleton = find.byType(StyledSkeleton);
  final boxes = find.descendant(of: skeleton, matching: find.byType(Part));

  /// How well each of them can be seen.
  List<double> opacities(WidgetTester tester) => [
    for (final it in tester.renderObjectList<RenderAnimatedOpacity>(
      find.descendant(of: skeleton, matching: find.byType(FadeTransition)),
    ))
      it.opacity.value,
  ];

  group('Lines', () {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('are as high as a text, $textScale', (tester) async {
        for (final lines in [1, 2, 4]) {
          await tester.pumpWidget(
            page(textScale: textScale, [
              StyledSkeleton(lines: lines),
              Text(List.filled(lines, 'text').join('\n'), key: const Key('it')),
            ]),
          );
          final text = tester.getSize(find.byKey(const Key('it')));
          expect(tester.getSize(skeleton), Size(800, text.height));
          expect(boxes, findsNWidgets(lines));
        }
      });
    }

    testWidgets('can be those of another text', (tester) async {
      await tester.pumpWidget(
        page(const [
          StyledSkeleton(style: Style(textStyle: TextStyle(fontSize: 40))),
          Text('text', style: TextStyle(fontSize: 40)),
        ]),
      );
      expect(
        tester.getSize(skeleton).height,
        tester.getSize(find.text('text')).height,
      );
      expect(tester.getSize(boxes).height, 28);
    });

    for (final direction in TextDirection.values) {
      testWidgets('end like a text, ${direction.name}', (tester) async {
        await tester.pumpWidget(
          page(direction: direction, const [
            StyledSkeleton(lines: 2, width: 200),
          ]),
        );
        final first = tester.getRect(boxes.first);
        final last = tester.getRect(boxes.last);
        expect((first.width, last.width), (200, 120));
        direction == TextDirection.ltr
            ? expect((first.left, last.left), (0, 0))
            : expect((first.right, last.right), (800, 800));
      });
    }
  });

  testWidgets('It can be a box', (tester) async {
    await tester.pumpWidget(
      page(const [
        StyledSkeleton(width: 48, height: 48),
        StyledSkeleton(height: 100),
        // There is no limit in here.
        Row(children: [StyledSkeleton(height: 30)]),
      ]),
    );
    expect(tester.getSize(boxes.at(0)), const Size(48, 48));
    expect(tester.getSize(boxes.at(1)), const Size(800, 100));
    expect(tester.getSize(boxes.at(2)), const Size(240, 30));
  });

  testWidgets('It can look different', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(
          skeleton: Style(color: blue, shape: StadiumBorder(), height: 5),
        ),
        const StyledSkeleton(
          lines: 2,
          style: Style(color: red, margin: EdgeInsets.all(10)),
        ),
      ),
    );
    final look = tester.lookIn(skeleton);
    expect((look.color, look.shape), (red, const StadiumBorder()));
    expect(tester.getSize(boxes.first).height, 5);
    expect(tester.getTopLeft(boxes.first).dx, 10);
  });

  group('They pulse', () {
    testWidgets('at the same time, whenever they came', (tester) async {
      await tester.pumpWidget(page(const [StyledSkeleton()]));
      expect(opacities(tester), [1]);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpWidget(
        page(const [StyledSkeleton(), StyledSkeleton(height: 50)]),
      );
      final seen = <double>{};
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        final [first, second] = opacities(tester);
        expect(second, first);
        seen.add((first * 100).roundToDouble());
      }
      expect(seen, containsAll([50, 75, 100]));

      // Nothing goes on when they are gone.
      await tester.pumpWidget(page(const []));
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('but not for whoever wants less motion', (tester) async {
      await tester.pumpWidget(
        page(const [StyledSkeleton()], disableAnimations: true),
      );
      expect(tester.hasRunningAnimations, isFalse);
      expect(opacities(tester), [1]);
      tester.wantLessMotion();
      await tester.pumpWidget(page(const [StyledSkeleton()]));
      await tester.pumpAndSettle();
      expect(opacities(tester), [1]);
    });

    testWidgets('but not while nobody can see them', (tester) async {
      Widget build({required bool isVisible}) =>
          app(TickerMode(enabled: isVisible, child: const StyledSkeleton()));
      await tester.pumpWidget(build(isVisible: false));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(build(isVisible: true));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(build(isVisible: false));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('What has loaded', () {
    Widget build(Widget? child, {bool disableAnimations = false}) => page(
      disableAnimations: disableAnimations,
      [StyledSkeleton(lines: 2, child: child), const Text('below')],
    );
    double top(WidgetTester tester) => tester.getTopLeft(find.text('below')).dy;

    testWidgets('fades in, and its place grows along', (tester) async {
      await tester.pumpWidget(build(null));
      final before = top(tester);
      const child = SizedBox(key: Key('it'), width: 100, height: 200);
      await tester.pumpWidget(build(child));
      expect(top(tester), before);
      var last = before;
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 8));
        expect(top(tester) - last, inInclusiveRange(-1, 20));
        // It is already where it will be.
        expect(tester.getTopLeft(find.byKey(const Key('it'))), Offset.zero);
        last = top(tester);
      }
      expect(last, 200);
      expect(boxes, findsNothing);

      // It can load again.
      await tester.pumpWidget(build(null));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(top(tester), before);
      expect(find.byKey(const Key('it')), findsNothing);
      expect(boxes, findsNWidgets(2));
    });

    testWidgets('can also be there from the start', (tester) async {
      await tester.pumpWidget(build(const Text('Mara Chen')));
      expect(boxes, findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('can be used at once', (tester) async {
      var taps = 0;
      await tester.pumpWidget(build(null));
      await tester.pumpWidget(
        build(StyledButton(onPressed: () => taps++, child: const Text('Open'))),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Open'));
      expect(taps, 1);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('A screen reader only hears what somebody has said', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Widget build({bool isLoaded = false}) => page([
      const StyledSkeleton(lines: 3),
      StyledSkeleton(
        semanticLabel: 'Loading the profile',
        child: isLoaded ? const Text('Mara Chen') : null,
      ),
    ]);
    await tester.pumpWidget(build());
    expect(find.semantics.byLabel(RegExp('.')), findsOne);
    expect(
      tester.heard('Loading the profile'),
      isSemantics(label: 'Loading the profile', isLiveRegion: true),
    );
    await tester.pumpWidget(build(isLoaded: true));
    await tester.pump();
    expect(find.semantics.byLabel('Loading the profile'), findsNothing);
    expect(tester.heard('Mara Chen'), isNotNull);
    semantics.dispose();
  });
}
