import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawButton, RawTimeOfDay;

import 'support/app.dart';
import 'support/components.dart';

/// A list with a [PageStorageKey] remembers its place. Flutter also gives that
/// to every scroll view in there without such a key, unless it doesn't want to
/// know.
void main() {
  /// The scroll views that would start where something else in the app has been,
  /// because Flutter finds a key around them that isn't theirs.
  Iterable<String> takingAnotherPlace(WidgetTester tester) sync* {
    for (final element in tester.allElements) {
      if (element case StatefulElement(state: final ScrollableState view)) {
        if (!view.position.keepScrollOffset) continue;
        final keys = <Object?>[];
        element.visitAncestorElements((around) {
          if (around.widget.key case PageStorageKey(:final value)) {
            keys.add(value);
          }
          return around.widget is! PageStorage;
        });
        if (keys.isEmpty) continue;
        // This is the list itself.
        if (element.findAncestorStateOfType<ScrollableState>() == null) {
          continue;
        }
        yield '$keys: ${view.position.axis.name} in '
            '${element.debugGetCreatorChain(12)}';
      }
    }
  }

  Widget list(Widget child, {bool hasItemKey = false}) => app(
    isCentered: false,
    ListView(
      key: const PageStorageKey('list'),
      children: [
        Center(
          key: hasItemKey ? const PageStorageKey('item') : null,
          child: child,
        ),
      ],
    ),
  );

  /// The list in these is that of the app.
  const lists = {
    'page',
    'page with a large title',
    'refresh indicator',
    'followed list',
    'followed list without news',
  };

  /// These scroll as a whole. With a key, they remember their place, as a list
  /// does.
  const whole = {
    'scroll area',
    'table',
    'data table',
    'opening data table',
    'carousel',
    'board',
  };

  for (final MapEntry(key: name, value: build) in components.entries) {
    if (lists.contains(name)) continue;
    testWidgets('A $name has its own place in a list', (tester) async {
      await tester.pumpWidget(list(build()));
      await tester.pump(const Duration(seconds: 1));
      expect(takingAnotherPlace(tester), isEmpty);
      // Several things in this item can scroll.
      await tester.pumpWidget(list(build(), hasItemKey: true));
      await tester.pump(const Duration(seconds: 1));
      expect(
        takingAnotherPlace(tester),
        whole.contains(name) ? isNotEmpty : isEmpty,
      );
    });
  }

  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    testWidgets('A $name has its own place, opened from a list', (
      tester,
    ) async {
      for (final hasItemKey in [false, true]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(list(pageFor(opening), hasItemKey: hasItemKey));
        await opening.open(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(takingAnotherPlace(tester), isEmpty);
      }
    });
  }

  /// Shows a list with this [child] in the middle, and scrolls it there.
  Future<void> scrollTo(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        isCentered: false,
        ListView(
          key: const PageStorageKey('list'),
          children: [
            const SizedBox(height: 900),
            Center(child: child),
            const SizedBox(height: 900),
          ],
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await tester.dragFrom(const Offset(5, 500), const Offset(0, -320));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('Wheels never turn because of the list around them', (
    tester,
  ) async {
    final told = <Object?>[];
    await scrollTo(
      tester,
      StyledWheelPicker<int>(
        options: {for (var day = 1; day <= 31; day++) day: 'Day $day'},
        value: 2,
        onChanged: told.add,
      ),
    );
    expect(find.text('Day 2'), findsOne);
    expect(told, isEmpty);

    // In a popup, too.
    const time = RawTimeOfDay(hour: 9, minute: 30);
    await scrollTo(tester, StyledTimePicker(value: time, onChanged: told.add));
    await tester.tap(find.byType(RawButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(told, [time]);
  });

  testWidgets('A component with a key of its own remembers its place', (
    tester,
  ) async {
    final rows = [for (var row = 1; row <= 60; row++) row];
    final places = PageStorageBucket();
    for (final (axis, build) in <(Axis, Widget Function(Key? key))>[
      (
        Axis.vertical,
        (key) => StyledScrollArea(
          key: key,
          child: Column(children: [for (final row in rows) Text('Row $row')]),
        ),
      ),
      (
        Axis.vertical,
        (key) => StyledDataTable<int>(
          key: key,
          rows: rows,
          columns: [
            StyledDataColumn(label: 'Row', width: 800, textOf: (row) => '$row'),
          ],
        ),
      ),
      (
        Axis.horizontal,
        (key) => StyledCarousel(
          key: key,
          itemCount: 5,
          itemBuilder: (_, index) => Text('Photo $index'),
        ),
      ),
    ]) {
      /// How far it has gone along this [axis], and to the other side.
      (double, double) placeIn(WidgetTester tester) {
        var along = 0.0, across = 0.0;
        for (final view in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        )) {
          final ScrollPosition(axis: way, :pixels) = view.position;
          way == axis ? along += pixels : across += pixels;
        }
        return (along, across);
      }

      for (final key in [null, PageStorageKey((axis, build))]) {
        Future<void> show({bool isThere = true}) async {
          await tester.pumpWidget(
            app(
              PageStorage(
                bucket: places,
                child: SizedBox(
                  width: 300,
                  height: 200,
                  child: isThere ? build(key) : null,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await show();
        expect(placeIn(tester), (0, 0));
        for (final view in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        )) {
          view.position.jumpTo(300);
        }
        await tester.pumpAndSettle();
        expect(placeIn(tester).$1, 300);
        await show(isThere: false);
        await show();
        expect(placeIn(tester), (key == null ? 0 : 300, 0));
        await show(isThere: false);
      }
    }
  });

  for (final loop in [false, true]) {
    testWidgets('A carousel that remembers its page shows its dot, too '
        '(loop: $loop)', (tester) async {
      final semantics = tester.ensureSemantics();
      final places = PageStorageBucket();
      Future<void> show({int count = 4, bool isThere = true}) async {
        await tester.pumpWidget(
          app(
            PageStorage(
              bucket: places,
              child: SizedBox(
                width: 300,
                height: 200,
                child: isThere
                    ? StyledCarousel(
                        key: const PageStorageKey('photos'),
                        loop: loop,
                        itemCount: count,
                        itemBuilder: (_, index) => Text('Photo $index'),
                      )
                    : null,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      void expectPage(int index, {int count = 4}) {
        expect(find.text('Photo $index').hitTestable(), findsOne);
        expect(find.semantics.byValue('${index + 1} of $count'), findsOne);
      }

      await show();
      expectPage(0);
      for (var i = 0; i < 2; i++) {
        await tester.fling(find.byType(PageView), const Offset(-200, 0), 800);
        await tester.pumpAndSettle();
      }
      expectPage(2);
      await show(isThere: false);
      await show();
      expectPage(2);
      // The next one is beside it.
      await tester.fling(find.byType(PageView), const Offset(-200, 0), 800);
      await tester.pumpAndSettle();
      expectPage(3);
      if (loop) return semantics.dispose();
      // It is gone in the meantime.
      await show(isThere: false);
      await show(count: 2);
      expectPage(1, count: 2);
      semantics.dispose();
    });
  }
}
