import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final trail = find.byType(StyledBreadcrumb);
  const names = ['Files', 'Pictures', 'Travel', 'Summer'];

  Widget view({
    List<String> labels = names,
    double width = 700,
    bool isEnabled = true,
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    double textScale = 1,
  }) => app(
    direction: direction,
    disableAnimations: disableAnimations,
    textScale: textScale,
    SizedBox(
      width: width,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Keeper<String?>(
          null,
          builder: (value, onChanged) => StyledBreadcrumb(
            crumbs: [
              for (final label in labels)
                StyledCrumb(
                  label: label,
                  onPressed: isEnabled ? () => onChanged(label) : null,
                ),
            ],
            semanticLabel: 'Folders',
          ),
        ),
      ),
    ),
  );

  /// All names that somebody can see, from left to right. The menu has none.
  String seen(WidgetTester tester) {
    final texts = [
      for (final label in names)
        if (find.descendant(of: trail, matching: find.text(label))
            case final text when text.evaluate().isNotEmpty)
          (tester.getCenter(text).dx, label),
      if (find.bySemanticsLabel('More') case final menu
          when menu.evaluate().isNotEmpty)
        (tester.getCenter(menu).dx, '…'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return texts.map((text) => text.$2).join(' ');
  }

  testWidgets('Every page but the open one can be tapped', (tester) async {
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    expect(seen(tester), 'Files Pictures Travel Summer');
    for (final label in ['Files', 'Travel']) {
      await tester.tap(find.text(label));
      expect(tester.kept<String?>(), label);
      await tester.pumpAndSettle();
    }
    await tester.tapAt(tester.getCenter(find.text('Summer')));
    expect(tester.kept<String?>(), 'Travel');
  });

  testWidgets('It starts on the right if texts do', (tester) async {
    await tester.pumpWidget(view(direction: TextDirection.rtl));
    await tester.pumpAndSettle();
    expect(seen(tester), 'Summer Travel Pictures Files');
    expect(tester.getRect(trail).right, 750);
  });

  testWidgets('Those in the middle go into a menu', (tester) async {
    for (final (width, expected) in [
      (452.0, 'Files Pictures Travel Summer'),
      (451.0, 'Files … Travel Summer'),
      (368.0, 'Files … Travel Summer'),
      (367.0, 'Files … Summer'),
      (254.0, 'Files … Summer'),
      (253.0, '… Summer'),
      (100.0, '… Summer'),
    ]) {
      await tester.pumpWidget(view(width: width));
      await tester.pumpAndSettle();
      expect(seen(tester), expected, reason: '$width');
      expect(tester.takeException(), isNull);
      expect(tester.getSize(trail).width, lessThanOrEqualTo(width));
    }
  });

  testWidgets('The menu has all pages that are not there', (tester) async {
    await tester.pumpWidget(view(width: 330));
    await tester.pumpAndSettle();
    expect(seen(tester), 'Files … Summer');
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    final [pictures, travel] = [
      for (final label in ['Pictures', 'Travel'])
        tester.getCenter(find.text(label)),
    ];
    expect(pictures.dy, lessThan(travel.dy));
    expect(find.text('Files'), findsOneWidget);
    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    expect(tester.kept<String?>(), 'Travel');
    expect(find.text('Travel'), findsNothing);
  });

  testWidgets('The keyboard goes through the pages and the menu', (
    tester,
  ) async {
    await tester.pumpWidget(view(width: 330));
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(tester.kept<String?>(), 'Files');
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(tester.kept<String?>(), 'Pictures');
  });

  testWidgets('A screen reader knows which ones are links', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(view(width: 330));
    await tester.pumpAndSettle();
    expect(
      tester.heard('Folders'),
      isSemantics(role: SemanticsRole.navigation),
    );
    expect(
      tester.heard('Files'),
      isSemantics(isLink: true, hasTapAction: true, hasSelectedState: false),
    );
    expect(
      tester.heard('More'),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
    );
    expect(
      tester.heard('Summer'),
      isSemantics(isLink: false, isSelected: true, hasTapAction: false),
    );
    semantics.dispose();
  });

  testWidgets('A page without a callback is only a text', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(view(isEnabled: false));
    await tester.pumpAndSettle();
    for (final label in names) {
      expect(
        tester.heard(label),
        isSemantics(isLink: false, isFocusable: false, hasTapAction: false),
      );
    }
    semantics.dispose();
  });

  testWidgets('A long name of the open page is cut off', (tester) async {
    const name = 'Everything that happened in the summer of 2019';
    await tester.pumpWidget(view(width: 300, labels: [...names.take(3), name]));
    await tester.pumpAndSettle();
    expect(tester.getSize(trail).width, 300);
    expect(tester.getRect(find.text(name)).right, 550 - 6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The way back closes smoothly', (tester) async {
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    final before = tester.getRect(trail);
    final travel = tester.getCenter(find.text('Travel'));
    await tester.pumpWidget(view(labels: names.sublist(0, 3)));
    var last = before.width;
    for (var time = 0; time < 160; time += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = tester.getSize(trail).width;
      expect(now, inInclusiveRange(last - before.width * 0.12, last));
      expect(tester.getCenter(find.text('Travel').first), travel);
      last = now;
    }
    await tester.pumpAndSettle();
    expect(find.text('Summer'), findsNothing);
    expect(tester.getSize(trail).width, before.width - 40 - 3 * 14 - 18 - 14);
  });

  testWidgets('Nothing moves if an app has no size at first', (tester) async {
    for (final (width, expected) in [
      (700.0, 'Files Pictures Travel Summer'),
      (330.0, 'Files … Summer'),
    ]) {
      tester.resize(Size.zero);
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey(width),
          child: view(width: width),
        ),
      );
      List<Rect> places() => [
        for (final label in expected.replaceAll('… ', '').split(' '))
          tester.getRect(find.text(label)),
      ];
      tester.resize(const Size(800, 600));
      await tester.pump();
      expect(seen(tester), expected);
      final first = places();
      await tester.pumpAndSettle();
      expect(first, places());
    }
  });

  testWidgets('Without animations, everything is there at once', (
    tester,
  ) async {
    await tester.pumpWidget(view(disableAnimations: true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      view(labels: names.sublist(0, 2), disableAnimations: true),
    );
    await tester.pump();
    expect(seen(tester), 'Files Pictures');
  });

  testWidgets('With large texts, more of them are in the menu', (tester) async {
    await tester.pumpWidget(view(width: 480));
    await tester.pumpAndSettle();
    expect(seen(tester), 'Files Pictures Travel Summer');
    await tester.pumpWidget(view(width: 480, textScale: 2));
    await tester.pumpAndSettle();
    expect(seen(tester), 'Files … Summer');
    expect(tester.takeException(), isNull);
  });

  testWidgets('There can be one page, or none', (tester) async {
    for (final labels in [
      const ['Files'],
      const <String>[],
      names,
    ]) {
      await tester.pumpWidget(view(labels: labels));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(seen(tester), labels.join(' '));
    }
  });
}
