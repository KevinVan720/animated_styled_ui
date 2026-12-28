import 'dart:ui' show Tristate;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/numbers.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

StyledDestination _place(String label, {bool enabled = true}) =>
    StyledDestination(
      label: label,
      icon: const Icon(IconData(0x2302)),
      enabled: enabled,
    );

void main() {
  final drawer = find.byType(StyledNavigationDrawer);

  testWidgets('What is new is at the end of a row', (tester) async {
    Widget view(Widget? badge, {Style? style}) => app(
      isCentered: false,
      StyledNavigationDrawer(
        sections: [
          StyledNavigationSection(
            destinations: [
              StyledDestination(
                label: 'Inbox',
                icon: const Icon(IconData(0x2302)),
                badge: badge,
                semanticLabel: 'Inbox, 3 new',
              ),
              _place('Sent'),
            ],
          ),
        ],
        selectedIndex: 0,
        onDestinationSelected: (_) {},
        itemStyle: style,
      ),
    );
    const badge = StyledBadge(count: 3);
    await tester.pumpWidget(view(badge));
    final row = tester.getRect(drawer);
    expect(
      tester.getRect(find.byType(StyledBadge)).right,
      moreOrLessEquals(row.right - 8 - 12, epsilon: 1.1),
    );
    expect(
      tester.getRect(find.text('Inbox')).left,
      tester.getRect(find.text('Sent')).left,
    );
    expect(tester.heard(RegExp('^Inbox, 3 new')), isNotNull);

    // A look that has everything in the middle keeps it there.
    const middle = Style(childAlignment: Alignment.center);
    await tester.pumpWidget(view(null, style: middle));
    await tester.pumpAndSettle();
    final without = tester.getRect(find.text('Inbox')).center.dx;
    expect(without, greaterThan(row.center.dx));
    await tester.pumpWidget(view(badge, style: middle));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Inbox')).center.dx,
      inInclusiveRange(without - 16, without),
    );
  });

  Widget view({
    List<String> labels = const ['Family', 'Work'],
    int first = 0,
    Widget? header = const Text('Letters'),
    Widget? footer = const Text('Ada'),
    Style? style,
    Style? indicatorStyle,
    Style? titleStyle,
    TextDirection direction = TextDirection.ltr,
    bool disableAnimations = false,
    StyledThemeData? theme,
  }) => app(
    theme: theme,
    direction: direction,
    disableAnimations: disableAnimations,
    isCentered: false,
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: Keeper(
        first,
        builder: (value, onChanged) => StyledNavigationDrawer(
          header: header,
          footer: footer,
          sections: [
            StyledNavigationSection(
              destinations: [_place('Inbox'), _place('Sent', enabled: false)],
            ),
            StyledNavigationSection(
              title: 'Labels',
              destinations: [for (final label in labels) _place(label)],
            ),
          ],
          selectedIndex: value,
          onDestinationSelected: onChanged,
          style: style,
          indicatorStyle: indicatorStyle,
          titleStyle: titleStyle,
          semanticLabel: 'Folders',
        ),
      ),
    ),
  );

  /// Where the box behind the chosen destination is.
  Rect indicator(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: drawer,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is StyledContainer &&
            widget.style.color == ink.withValues(alpha: 0.12),
      ),
    ),
  );

  testWidgets('It is as high as the window, with a header and a footer', (
    tester,
  ) async {
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    expect(tester.getRect(drawer), const Rect.fromLTWH(0, 0, 256, 600));
    double top(String text) => tester.getRect(find.text(text)).top;
    expect(
      [
        for (final text in ['Letters', 'Inbox', 'Labels', 'Work', 'Ada'])
          top(text),
      ],
      [
        for (final text in ['Letters', 'Inbox', 'Labels', 'Work', 'Ada'])
          top(text),
      ]..sort(),
    );
    expect(tester.getRect(find.text('Ada')).bottom, 600 - 8);
    // In the middle of an app bar beside it, which is 56 high.
    expect(tester.getCenter(find.text('Letters')).dy, 28);
  });

  testWidgets('It counts the destinations of all sections', (tester) async {
    await tester.pumpWidget(view());
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    expect(tester.kept<int>(), 3);
    expect(indicator(tester).center.dy, tester.getCenter(find.text('Work')).dy);
    // A title is none of them, and a disabled one can't be chosen.
    await tester.tap(find.text('Labels'));
    await tester.tap(find.text('Sent'));
    await tester.pumpAndSettle();
    expect(tester.kept<int>(), 3);
  });

  testWidgets('It tells that somebody has chosen the same one again', (
    tester,
  ) async {
    final choices = <int>[];
    await tester.pumpWidget(
      app(
        StyledNavigationDrawer(
          destinations: [_place('Inbox'), _place('Sent')],
          selectedIndex: 0,
          onDestinationSelected: choices.add,
        ),
      ),
    );
    await tester.tap(find.text('Inbox'));
    await tester.tap(find.text('Sent'));
    await tester.pumpAndSettle();
    expect(choices, [0, 1]);
    // The app has not done anything with that.
    expect(
      indicator(tester).center.dy,
      tester.getCenter(find.text('Inbox')).dy,
    );
  });

  testWidgets('It works with the keyboard', (tester) async {
    await tester.pumpWidget(view());
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.arrowDown);
    expect(tester.kept<int>(), 2, reason: 'The disabled one is left out.');
    await tester.pressKey(LogicalKeyboardKey.end);
    expect(tester.kept<int>(), 3);
    await tester.pressKey(LogicalKeyboardKey.home);
    expect(tester.kept<int>(), 0);
  });

  testWidgets('A screen reader hears titles, names, places and the choice', (
    tester,
  ) async {
    await tester.pumpWidget(view());
    final inbox = tester.heard('Inbox\nTab 1 of 4').getSemanticsData();
    expect(inbox.role, SemanticsRole.tab);
    expect(inbox.flagsCollection.isSelected, Tristate.isTrue);
    expect(inbox.hasAction(SemanticsAction.tap), isTrue);
    final work = tester.heard('Work\nTab 4 of 4').getSemanticsData();
    expect(work.flagsCollection.isSelected, Tristate.isFalse);
    final sent = tester.heard('Sent\nTab 2 of 4').getSemanticsData();
    expect(sent.flagsCollection.isEnabled, Tristate.isFalse);
    expect(sent.hasAction(SemanticsAction.tap), isFalse);
    expect(
      tester.heard('Labels').getSemanticsData().flagsCollection.isHeader,
      isTrue,
    );
    expect(find.bySemanticsLabel('Folders'), findsOne);
  });

  testWidgets('It can say more than the label', (tester) async {
    await tester.pumpWidget(
      app(
        StyledNavigationDrawer(
          destinations: const [
            StyledDestination(
              label: 'Inbox',
              semanticLabel: 'Inbox, 3 new letters',
              icon: Icon(IconData(0x2302)),
            ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    );
    expect(tester.heard('Inbox, 3 new letters\nTab 1 of 1'), isNotNull);
    expect(find.bySemanticsLabel('Inbox'), findsNothing);
  });

  testWidgets('It is on the right if texts go to the left', (tester) async {
    await tester.pumpWidget(view(direction: TextDirection.rtl));
    await tester.pumpAndSettle();
    expect(tester.getRect(drawer).right, 800);
    final text = tester.getRect(find.text('Inbox'));
    expect(text.right, lessThan(tester.getRect(find.byType(Icon).first).left));
    expect(text.right, greaterThan(740));
  });

  testWidgets('Only the destinations scroll, to the chosen one', (
    tester,
  ) async {
    tester.resize(const Size(400, 300));
    final labels = [for (var i = 0; i < 12; i++) 'Label $i'];
    await tester.pumpWidget(view(labels: labels, first: 9));
    await tester.pump();
    // It is there in the first picture that somebody can see.
    bool isShown(String label) {
      final text = tester.getRect(find.text(label));
      return text.top > tester.getRect(find.text('Letters')).bottom &&
          text.bottom < tester.getRect(find.text('Ada')).top;
    }

    expect(isShown('Label 7'), isTrue);
    expect(isShown('Inbox'), isFalse);
    final keeper = tester.state<KeeperState<int>>(find.byType(Keeper<int>));
    keeper.set(0);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(isShown('Inbox'), isFalse, reason: 'It moves there.');
    await tester.pumpAndSettle();
    expect(isShown('Inbox'), isTrue);
    expect(tester.getRect(find.text('Ada')).bottom, 300 - 8);
  });

  testWidgets('It never scrolls what is around it', (tester) async {
    tester.resize(const Size(400, 300));
    final page = ScrollController();
    addTearDown(page.dispose);
    Widget view(int index) => app(
      isCentered: false,
      ListView(
        controller: page,
        children: [
          const SizedBox(height: 250),
          SizedBox(
            height: 200,
            child: StyledNavigationDrawer(
              destinations: [for (var i = 0; i < 9; i++) _place('$i')],
              selectedIndex: index,
              onDestinationSelected: (_) {},
            ),
          ),
          const SizedBox(height: 300),
        ],
      ),
    );
    await tester.pumpWidget(view(8));
    await tester.pumpAndSettle();
    expect(page.offset, 0);
    await tester.pumpWidget(view(0));
    await tester.pumpAndSettle();
    expect(page.offset, 0);
  });

  testWidgets('Destinations come and go smoothly', (tester) async {
    await tester.pumpWidget(view(labels: ['Family', 'Work'], first: 3));
    await tester.pumpAndSettle();
    double top(String text) => tester.getRect(find.text(text)).top;
    final work = top('Work');
    // An app changes both at the same time.
    tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(4);
    await tester.pumpWidget(view(labels: ['Family', 'Friends', 'Work']));
    // The same one is still chosen, so its box stays with it.
    for (var last = work, i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(top('Work'), inInclusiveRange(last, work + 41));
      expect(top('Work') - last, lessThan(12));
      expect(
        indicator(tester).center.dy,
        closeTo(tester.getCenter(find.text('Work')).dy, 0.1),
      );
      last = top('Work');
    }
    await tester.pumpAndSettle();
    expect(top('Work'), work + 40);
    expect(top('Friends'), work);
    // And back.
    tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(3);
    await tester.pumpWidget(view(labels: ['Family', 'Work']));
    await tester.pump(const Duration(milliseconds: 60));
    expect(top('Work'), inExclusiveRange(work, work + 40));
    await tester.pumpAndSettle();
    expect(top('Work'), work);
    expect(find.text('Friends'), findsNothing);
  });

  testWidgets('A new destination can be chosen at once', (tester) async {
    await tester.pumpWidget(view(labels: ['Family', 'Work'], first: 2));
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pumpWidget(view(labels: ['Friends', 'Family', 'Work']));
    await tester.pumpAndSettle();
    expect(
      indicator(tester).center.dy,
      tester.getCenter(find.text('Friends')).dy,
    );
    expect(tester.kept<int>(), 2);
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    expect(tester.kept<int>(), 4);
  });

  testWidgets('Its box can also look different while it is pressed', (
    tester,
  ) async {
    await tester.pumpWidget(
      view(
        indicatorStyle: const Style(
          color: green,
          pressed: Style(color: blue),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder box(Color color) => find.descendant(
      of: drawer,
      matching: find.byWidgetPredicate(
        (widget) => widget is StyledContainer && widget.style.color == color,
      ),
    );
    expect(box(green), findsOne);
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Inbox')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(box(blue), findsOne);
    await finger.up();
    await tester.pumpAndSettle();
    expect(box(green), findsOne);
    // Another one that is pressed isn't the chosen one yet.
    final other = await tester.startGesture(
      tester.getCenter(find.text('Family')),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(box(blue), findsNothing);
    await other.up();
    await tester.pumpAndSettle();
  });

  testWidgets('Its box can be seen on any color', (tester) async {
    for (final color in [ink, paper, yellow, const Color(0xFF312E81)]) {
      await tester.pumpWidget(
        view(
          style: Style(color: color),
          theme: const StyledThemeData(accentColor: ink),
        ),
      );
      await tester.pumpAndSettle();
      final looks = tester.looksIn(drawer);
      final box = looks.singleWhere((look) => look.color?.a == 0.12);
      final line = box.color!.withValues(alpha: 1);
      expect(contrast(line, color), greaterThan(3), reason: '$color');
    }
  });

  testWidgets('Its color goes on below the edges of a screen', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(800, 600)
      ..padding = const FakeViewPadding(left: 40, top: 30, right: 40);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(view(style: const Style(width: null)));
    await tester.pumpAndSettle();
    expect(tester.getRect(drawer).topLeft, Offset.zero);
    expect(tester.getRect(find.text('Letters')).left, 40 + 8);
    expect(tester.getCenter(find.text('Letters')).dy, 30 + 28);
    // The page is on its other side.
    expect(indicator(tester).right, 256 - 8);
    await tester.pumpWidget(
      view(style: const Style(margin: EdgeInsets.all(8))),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Letters')).left,
      40 + 8 + 8,
      reason: 'All of it floats.',
    );
  });

  testWidgets('Its titles have the look of others in the theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      view(
        theme: const StyledThemeData(
          sectionHeader: Style(textStyle: TextStyle(color: green)),
        ),
        titleStyle: const Style(textStyle: TextStyle(fontSize: 20)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.textStyleOf('Labels').color, green);
    expect(tester.textStyleOf('Labels').fontSize, 20);
  });

  testWidgets('It can be in a list, with a header and a footer', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(isCentered: false, ListView(children: [view()])),
    );
    await tester.pumpWidget(
      app(
        isCentered: false,
        ListView(
          children: [
            StyledNavigationDrawer(
              header: const Text('Letters'),
              footer: const Text('Ada'),
              destinations: [_place('Inbox'), _place('Sent')],
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // 8 around everything and between its parts, 40 for the header and for
    // each destination, and 14 for the footer.
    expect(tester.getSize(drawer).height, 8 + 40 + 8 + 80 + 8 + 14 + 8);
  });

  testWidgets('It is there at once without animations', (tester) async {
    await tester.pumpWidget(view(disableAnimations: true));
    await tester.tap(find.text('Work'));
    await tester.pump();
    await tester.pump();
    expect(indicator(tester).center.dy, tester.getCenter(find.text('Work')).dy);
    await tester.pumpAndSettle();
  });

  test('It has either destinations or sections', () {
    Widget drawer({
      List<StyledDestination>? destinations,
      List<StyledNavigationSection>? sections,
    }) => StyledNavigationDrawer(
      destinations: destinations,
      sections: sections,
      selectedIndex: 0,
      onDestinationSelected: (_) {},
    );
    expect(drawer, throwsAssertionError);
    expect(
      () => drawer(destinations: const [], sections: const []),
      throwsAssertionError,
    );
  });

  test('Something keeps its number while others come and go', () {
    final numbers = Numbers();
    expect(numbers.of(['a', 'b', 'c']), [0, 1, 2]);
    expect(numbers.of(['a', 'x', 'b', 'c']), [0, 0.5, 1, 2]);
    // In another language, all of them are still the same.
    expect(numbers.of(['A', 'X', 'B', 'C']), [0, 0.5, 1, 2]);
    expect(numbers.of(['X', 'B', 'C']), [0.5, 1, 2]);
    expect(numbers.of(['Y', 'Z', 'X', 'B', 'C']), [-1.5, -0.5, 0.5, 1, 2]);
    expect(numbers.of(['Y', 'Z', 'X', 'B']), [-1.5, -0.5, 0.5, 1]);
    expect(numbers.of(['Y', 'Z', 'X', 'B', 'D']), [-1.5, -0.5, 0.5, 1, 2]);
    expect(numbers.of([]), isEmpty);
    expect(numbers.of(['a', 'a']), [0, 1]);
  });
}
