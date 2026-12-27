import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// Every component has to work in all kinds of places.
void main() {
  /// Does this while Flutter checks each size that a box says.
  Future<void> strictly(
    WidgetTester tester,
    Future<void> Function() action,
  ) async {
    debugCheckIntrinsicSizes = true;
    try {
      await action();
      await tester.pumpAndSettle();
    } finally {
      debugCheckIntrinsicSizes = false;
    }
    expect(tester.takeException(), isNull);
  }

  Future<void> show(WidgetTester tester, Widget child) =>
      strictly(tester, () => tester.pumpWidget(app(child)));

  for (final MapEntry(key: name, value: build) in components.entries) {
    testWidgets('$name can be measured', (tester) async {
      await show(
        tester,
        IntrinsicWidth(child: IntrinsicHeight(child: build())),
      );
      await show(
        tester,
        Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          children: [
            TableRow(children: [build(), const Text('in a table')]),
          ],
        ),
      );
      // The strip of tabs in ui_core can't say where its texts will be.
      if (name.contains('tabs') || name.contains('navigation')) return;
      Widget onOneLine(Widget child) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(child: child),
            const Text('on the same line'),
          ],
        ),
      );
      // Flutter 3.47 can't do this with most widgets that have no text.
      const empty = ExcludeSemantics(child: SizedBox());
      await tester.pumpWidget(app(onOneLine(empty)));
      if (tester.takeException() != null) return;
      // What is added to a row can be on its way there for a while.
      await tester.pumpWidget(const SizedBox());
      await show(tester, onOneLine(build()));
    });

    testWidgets('$name works in a row, in a list and in a tight box', (
      tester,
    ) async {
      await show(
        tester,
        Row(
          children: [
            Flexible(child: build()),
            const Text('beside it'),
          ],
        ),
      );
      await show(tester, ListView(children: [build()]));
      await show(tester, SizedBox(width: 340, child: build()));
      await show(tester, SizedBox(width: 340, height: 300, child: build()));
    });

    testWidgets('$name fits on a small phone with large texts', (tester) async {
      tester.resize(const Size(320, 700));
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          app(
            Align(alignment: Alignment.topLeft, child: build()),
            textScale: 2,
            direction: direction,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }

  /// On a phone, the first list of a page has the scroll controller of that
  /// page. If something else takes it, too, a key such as Page Down breaks.
  Future<void> expectOneList(
    WidgetTester tester,
    Widget child, {
    Doing? open,
  }) async {
    final list = GlobalKey();
    await tester.pumpWidget(
      app(
        Column(
          children: [
            SizedBox(height: 300, child: Center(child: child)),
            Expanded(
              child: ListView(
                key: list,
                children: [for (var i = 0; i < 50; i++) Text('Row $i')],
              ),
            ),
          ],
        ),
      ),
    );
    await open?.call(tester);
    await tester.pumpAndSettle();
    expect(
      PrimaryScrollController.of(list.currentContext!).positions,
      hasLength(1),
    );
  }

  for (final MapEntry(key: name, value: build) in components.entries) {
    // These have the list of a page themselves.
    if (const {'page', 'page with a large title'}.contains(name)) continue;
    testWidgets(
      '$name leaves the controller of a page to its list',
      (tester) => expectOneList(tester, build()),
    );
  }

  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    testWidgets(
      '$name leaves the controller of a page to its list',
      (tester) => expectOneList(tester, pageFor(opening), open: opening.open),
    );

    testWidgets('$name can be measured', (tester) async {
      await tester.pumpWidget(app(pageFor(opening)));
      await strictly(tester, () => opening.open(tester));
      await strictly(tester, () => tester.pumpWidget(const SizedBox()));
    });
  }

  testWidgets('The items of a menu can be easier to hit', (tester) async {
    for (final (name, opener, inside) in [
      ('menu button', 'More', 'Rename'),
      ('select', 'Small', 'Large'),
    ]) {
      await tester.pumpWidget(
        app(
          RawTapTargetScope(
            targets: RawTapTargets.material,
            child: componentNamed(name),
          ),
        ),
      );
      await tester.tap(find.text(opener));
      await tester.pumpAndSettle();
      final item = find.ancestor(
        of: find.text(inside),
        matching: find.byWidgetPredicate(
          (widget) => widget is Part && widget.look.minHeight != null,
        ),
      );
      expect(tester.getSize(item.first).height, 48);
    }
  });

  testWidgets('A range slider gets higher with its thumbs', (tester) async {
    Widget sliderWith(double height) => SizedBox(
      width: 200,
      child: IntrinsicHeight(
        child: StyledRangeSlider(
          values: const RawRangeValues(0.2, 0.6),
          onChanged: (_) {},
          thumbStyle: Style(height: height),
        ),
      ),
    );
    Size size() => tester.getSize(find.byType(StyledRangeSlider));
    await show(tester, sliderWith(60));
    expect(size().height, 60);
    await show(tester, sliderWith(90));
    expect(size().height, 90);
  });

  for (final MapEntry(key: style, value: part) in parts.entries) {
    if (!part.hasMargin) continue;
    final name = part.component;
    testWidgets('$name has a margin that nobody can touch', (tester) async {
      const key = ValueKey('component');
      Future<Rect> look(StyledThemeData theme) async {
        await tester.pumpWidget(
          app(
            theme: theme,
            KeyedSubtree(key: key, child: componentNamed(name)),
          ),
        );
        await tester.pumpAndSettle();
        return tester.getRect(find.byKey(key));
      }

      bool isTouched(Offset place) {
        final component = tester.renderObject(find.byKey(key));
        bool isPartOf(RenderObject? object) =>
            object != null && (object == component || isPartOf(object.parent));
        // The [Listener]s are what reacts to a finger.
        return tester
            .hitTestOnBinding(place)
            .path
            .map((entry) => entry.target)
            .whereType<RenderPointerListener>()
            .any(isPartOf);
      }

      final without = await look(const StyledThemeData());
      final rect = await look(
        themeOf({style: const Style(margin: EdgeInsets.all(30))}),
      );
      expect(rect.width, greaterThan(without.width - 1));
      // A rail is always as high as the window.
      final isHigher = without.height + 40;
      expect(rect.height, greaterThanOrEqualTo(min(isHigher, 600)));
      for (final place in [
        rect.centerLeft + const Offset(8, 0),
        rect.centerRight - const Offset(8, 0),
        rect.topCenter + const Offset(0, 8),
        rect.bottomCenter - const Offset(0, 8),
      ]) {
        expect(isTouched(place), isFalse, reason: '$place in $rect');
      }
      expect([
        for (var x = 0.1; x < 1; x += 0.1)
          for (var y = 0.1; y < 1; y += 0.1)
            isTouched(rect.topLeft + Offset(rect.width * x, rect.height * y)),
      ], contains(true));
    });
  }
}
