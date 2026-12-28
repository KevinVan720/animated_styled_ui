import 'dart:math';
import 'dart:ui' show PointerDeviceKind, Tristate;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stint_core/stint_core.dart';
import 'package:stint_core/studio.dart';

import 'support/edition.dart';
import 'support/screen.dart';

const _words = StintWords();

/// From each place to each other one, and back to the first one.
final _walk = [
  for (var step = 1; step < Place.tabs.length; step++)
    for (var i = 1; i <= Place.tabs.length; i++)
      Place.tabs[i * step % Place.tabs.length],
];

/// What a page can be scrolled with, from top to bottom.
Iterable<ScrollPosition> _lists(WidgetTester tester) => tester
    .stateList<ScrollableState>(
      find.descendant(
        of: find.byType(StintPane),
        matching: find.byType(Scrollable),
      ),
    )
    .map((list) => list.position)
    .where((it) => it.axisDirection == AxisDirection.down)
    .where((it) => it.hasContentDimensions);

/// The places that the bar or the list at the side shows as open.
Set<Place> _open(WidgetTester tester) => {
  for (final node in heard(tester))
    if (node.getSemanticsData() case final data
        when data.flagsCollection.isSelected == Tristate.isTrue)
      for (final place in Place.tabs)
        if (data.label.startsWith(_words.nameOf(place))) place,
};

StudioHost _hostOf(WidgetTester tester) =>
    tester.element(find.byType(StintPane).first).host;

/// Around all texts in front of the page.
Rect _textsInFront(WidgetTester tester) {
  final page = ModalRoute.of(tester.element(find.byType(StintPane).first));
  return [
    for (final text in find.byType(RichText).evaluate())
      if (ModalRoute.of(text) case final route? when route != page)
        if (text.renderObject case final RenderBox box when !box.size.isEmpty)
          box.localToGlobal(Offset.zero) & box.size,
  ].reduce((a, b) => a.expandToInclude(b));
}

void main() {
  for (final (device, width) in [('phone', 402.0), ('computer', 1440.0)]) {
    testWidgets('Each place is a page of its own on a $device', (tester) async {
      final semantics = tester.ensureSemantics();
      await studio.open(tester, '', width: width);
      final host = _hostOf(tester);
      for (final place in _walk) {
        for (final list in _lists(tester).toList()) {
          list.jumpTo(min(300, list.maxScrollExtent));
        }
        await tester.pump();
        await host.go(place);
        await settle(tester);
        // A chat is open beside a list of them, which says so itself.
        expect(
          _open(tester),
          device == 'phone' ? {place} : anyOf(isEmpty, {place}),
          reason: 'After ${place.name} was opened.',
        );
        if (place == Place.chats) continue;
        expect(
          _lists(tester).where((list) => list.pixels > 0),
          isEmpty,
          reason: '${place.name} starts at its top.',
        );
      }
      semantics.dispose();
    });
  }

  testWidgets('A form is in the middle of the window of a computer', (
    tester,
  ) async {
    for (final size in const [Size(1024, 1300), Size(1440, 900)]) {
      await studio.open(
        tester,
        'page=time',
        width: size.width,
        height: size.height,
      );
      _hostOf(tester).addTime().ignore();
      await settle(tester);
      final texts = _textsInFront(tester);
      expect(texts.center.dx, moreOrLessEquals(size.width / 2, epsilon: 16));
      expect(texts.center.dy, moreOrLessEquals(size.height / 2, epsilon: 24));
      expect((Offset.zero & size).expandToInclude(texts), Offset.zero & size);
    }
  }, variant: deviceAt(1440));

  testWidgets('There is no hole beside the fields of the filters', (
    tester,
  ) async {
    for (final page in ['tasks', 'tasks&layout=list']) {
      for (final width in [834.0, 1024.0]) {
        await studio.open(tester, 'page=$page', width: width, height: 1100);
        await tester.tap(
          find.byType(FiltersKey).first,
          kind: PointerDeviceKind.mouse,
        );
        await settle(tester);
        expect(find.byType(FilterFields), findsOneWidget);
        final columns = find.byKey(FilterFields.columns);
        if (columns.evaluate().isEmpty) continue;
        final [one, other] = [
          for (final column in tester.widget<Row>(columns).children)
            tester.getSize(find.byWidget(column)).height,
        ];
        expect(
          min(one, other) / max(one, other),
          greaterThan(0.5),
          reason: '$page at ${width.round()}: $one and $other',
        );
      }
    }
  });
}
