import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

import 'support/app.dart';

/// A list that is higher than the window.
Widget _rows({ScrollController? controller, int count = 40}) => ListView(
  controller: controller,
  children: [
    for (var i = 0; i < count; i++) SizedBox(height: 50, child: Text('Row $i')),
  ],
);

Widget _action(String label, {VoidCallback? onPressed}) => StyledIconButton(
  key: ValueKey(label),
  onPressed: onPressed ?? () {},
  semanticLabel: label,
  icon: const Icon(IconData(0x2b)),
);

/// Such an action, with the space around it that also counts for a finger.
Finder _button(String label) => find.byKey(ValueKey(label));

void main() {
  final bar = find.byType(StyledAppBar);

  /// A page with this bar and with something to scroll below it.
  Widget page(StyledAppBar bar, {Widget? body}) =>
      StyledScaffold(appBar: bar, body: body ?? _rows());

  /// The color of the line below the bar.
  Color line(WidgetTester tester) => [
    for (final Style(:shape) in tester.looksIn(bar))
      if (shape case Border(:final bottom)) bottom.color,
  ].single;

  final hasLine = isSameColorAs(ink.withValues(alpha: 0.12));
  final hasNoLine = isSameColorAs(ink.withValues(alpha: 0));

  Future<void> scroll(WidgetTester tester, double distance) async {
    await tester.drag(find.text('Row 5'), Offset(0, -distance));
    await tester.pumpAndSettle();
  }

  testWidgets('It says where somebody is, and what there is to do', (
    tester,
  ) async {
    var added = 0;
    await tester.pumpWidget(
      app(
        isCentered: false,
        page(
          StyledAppBar(
            title: 'Notes',
            subtitle: '40 of them',
            actions: [
              _action('Search'),
              _action('New note', onPressed: () => added++),
            ],
          ),
        ),
      ),
    );
    expect(tester.getRect(bar), const Rect.fromLTWH(0, 0, 800, 56));
    expect(tester.getRect(find.byType(ListView)).top, 56);
    expect(tester.textStyleOf('Notes').fontSize, 17);
    // Everything is beside each other, in the middle of the bar.
    final title = tester.getRect(find.text('Notes'));
    final subtitle = tester.getRect(find.text('40 of them'));
    expect(title.left, 16);
    expect(subtitle.left, 16);
    expect((title.top + subtitle.bottom) / 2, moreOrLessEquals(28));
    final add = tester.getRect(_button('New note'));
    expect(add.right, 792);
    expect(add.center.dy, 28);
    expect(tester.getRect(_button('Search')).right, add.left - 4);
    await tester.tap(find.bySemanticsLabel('New note'));
    expect(added, 1);

    expect(
      tester.heard('Notes'),
      isSemantics(isHeader: true, namesRoute: true),
    );
    expect(tester.heard('40 of them'), isSemantics(isHeader: false));
    expect(tester.heard('New note'), isSemantics(isButton: true));
  });

  testWidgets('The keyboard gets to what is in it', (tester) async {
    var added = 0;
    await tester.pumpWidget(
      app(
        page(
          StyledAppBar(
            title: 'Notes',
            leading: _action('Menu'),
            actions: [_action('New note', onPressed: () => added++)],
          ),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.heard('Menu'), isSemantics(isFocused: true));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.heard('New note'), isSemantics(isFocused: true));
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(added, 1);
  });

  testWidgets('It is mirrored where people read from right to left', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        isCentered: false,
        direction: TextDirection.rtl,
        page(
          StyledAppBar(
            title: 'Notes',
            leading: _action('Menu'),
            actions: [_action('New note')],
          ),
        ),
      ),
    );
    final menu = tester.getRect(_button('Menu'));
    expect(menu.right, 792);
    expect(tester.getRect(find.text('Notes')).right, menu.left - 8);
    expect(tester.getRect(_button('New note')).left, 8);
  });

  group('On a page that somebody came to,', () {
    /// An app that has just opened a page with this bar.
    Future<void> open(
      WidgetTester tester,
      StyledAppBar bar, {
      bool isDialog = false,
      bool canPop = true,
    }) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        StyledApp(
          navigatorKey: navigator,
          home: page(const StyledAppBar(title: 'First')),
        ),
      );
      expect(find.bySemanticsLabel(RegExp('Back|Close')), findsNothing);
      navigator.currentState!
          .push(
            StyledPageRoute<void>(
              fullscreenDialog: isDialog,
              builder: (context) => PopScope(canPop: canPop, child: page(bar)),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
    }

    testWidgets('it has a button to go back', (tester) async {
      await open(tester, const StyledAppBar(title: 'Second'));
      final back = find.bySemanticsLabel('Back');
      expect(tester.heard('Back'), isSemantics(isButton: true));
      expect(
        tester.getRect(back).right,
        lessThan(tester.getRect(find.text('Second')).left),
      );
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOne);
      expect(find.text('Second'), findsNothing);
    });

    testWidgets('a dialog has one to close it', (tester) async {
      await open(tester, const StyledAppBar(title: 'Second'), isDialog: true);
      expect(find.bySemanticsLabel('Back'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOne);
    });

    testWidgets('it asks the page before it goes back', (tester) async {
      await open(tester, const StyledAppBar(title: 'Second'), canPop: false);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Second'), findsOne);
    });

    testWidgets('something else can be in that place', (tester) async {
      await open(
        tester,
        StyledAppBar(title: 'Second', leading: _action('Menu')),
      );
      expect(find.bySemanticsLabel('Back'), findsNothing);
      expect(tester.getRect(_button('Menu')).left, 8);
    });
  });

  group('There is a line below it', () {
    testWidgets('as soon as something has scrolled there', (tester) async {
      await tester.pumpWidget(
        app(
          page(
            const StyledAppBar(
              title: 'Notes',
              style: Style(
                scrolledUnder: Style(
                  textStyle: TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
            ),
          ),
        ),
      );
      expect(line(tester), hasNoLine);
      expect(tester.textStyleOf('Notes').fontStyle, isNot(FontStyle.italic));
      await tester.drag(find.text('Row 5'), const Offset(0, -60));
      await tester.pump();
      await tester.pump();
      expect(line(tester), hasLine);
      await tester.pumpAndSettle();
      expect(tester.textStyleOf('Notes').fontStyle, FontStyle.italic);
      await scroll(tester, -100);
      expect(line(tester), hasNoLine);
      expect(tester.hasRunningAnimations, false);
    });

    testWidgets('also if the page starts like that', (tester) async {
      final controller = ScrollController(initialScrollOffset: 100);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          page(
            const StyledAppBar(title: 'Notes'),
            body: _rows(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(line(tester), hasLine);
    });

    testWidgets('but not for something that scrolls to the side', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          page(
            const StyledAppBar(title: 'Notes'),
            body: PageView(
              children: const [
                Center(child: Text('One')),
                Center(child: Text('Two')),
              ],
            ),
          ),
        ),
      );
      await tester.drag(find.text('One'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsOne);
      expect(line(tester), hasNoLine);
    });

    testWidgets('but not for a list with something above it', (tester) async {
      await tester.pumpWidget(
        app(
          page(
            const StyledAppBar(title: 'Notes'),
            body: Column(
              children: [
                const SizedBox(height: 40, child: Text('Of today')),
                Expanded(child: _rows()),
              ],
            ),
          ),
        ),
      );
      await scroll(tester, 100);
      expect(line(tester), hasNoLine);
    });

    testWidgets('only while the list is there', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper(
            0,
            builder: (value, onChanged) => page(
              const StyledAppBar(title: 'Notes'),
              body: value == 2
                  ? const Center(child: Text('Nothing here'))
                  : IndexedStack(
                      index: value,
                      children: [_rows(), const Text('Another place')],
                    ),
            ),
          ),
        ),
      );
      final keeper = tester.state<KeeperState<int>>(find.byType(Keeper<int>));
      await scroll(tester, 100);
      expect(line(tester), hasLine);
      for (final (place, matcher) in [(1, hasNoLine), (0, hasLine)]) {
        keeper.set(place);
        await tester.pumpAndSettle();
        expect(line(tester), matcher);
      }
      keeper.set(2);
      await tester.pumpAndSettle();
      expect(line(tester), hasNoLine);
    });

    testWidgets("also in Material's Scaffold", (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: const PreferredSize(
              preferredSize: Size.fromHeight(56),
              child: StyledAppBar(title: 'Notes'),
            ),
            body: _rows(),
          ),
        ),
      );
      final before = line(tester);
      expect(before.a, 0);
      await scroll(tester, 100);
      expect(line(tester).a, greaterThan(0.1));
    });
  });

  group('A large title', () {
    Widget view({
      Widget? body,
      String title = 'Notes',
      bool isLarge = true,
      bool disableAnimations = false,
      TextDirection direction = TextDirection.ltr,
    }) => app(
      isCentered: false,
      disableAnimations: disableAnimations,
      direction: direction,
      page(
        StyledAppBar(title: title, isLarge: isLarge, leading: _action('Menu')),
        body: body,
      ),
    );

    /// The height of the letters that somebody sees.
    double lettersOf(WidgetTester tester, String text) =>
        tester.getRect(find.text(text)).height;

    testWidgets('gets small while the page scrolls', (tester) async {
      await tester.pumpWidget(view());
      final full = tester.getSize(bar).height;
      final title = tester.getRect(find.text('Notes'));
      expect(title.height, moreOrLessEquals(28, epsilon: 0.01));
      expect(title.left, 16);
      expect(
        title.top,
        greaterThan(tester.getRect(_button('Menu')).bottom - 1),
      );
      final row = tester.getRect(find.text('Row 0')).top;
      expect(row, full);

      // What is below the finger moves along with it.
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Row 5')),
      );
      await finger.moveBy(const Offset(0, -kTouchSlop));
      await tester.pump();
      final start = tester.getRect(find.text('Row 0')).top;
      await finger.moveBy(const Offset(0, -10));
      await tester.pump();
      expect(tester.getRect(find.text('Row 0')).top, start - 10);
      final way = tester.getSize(bar).height;
      expect(way, inExclusiveRange(56, full));
      expect(lettersOf(tester, 'Notes'), inExclusiveRange(17, 28));
      await finger.moveBy(const Offset(0, -200));
      await tester.pump();
      expect(tester.getSize(bar).height, 56);
      expect(lettersOf(tester, 'Notes'), 17);
      expect(
        tester.getRect(find.text('Notes')).left,
        tester.getRect(_button('Menu')).right + 8,
      );
      await finger.up();
      await tester.pumpAndSettle();
      expect(line(tester), hasLine);

      // All the way back.
      await tester.drag(find.byType(ListView), const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, full);
      expect(lettersOf(tester, 'Notes'), moreOrLessEquals(28, epsilon: 0.01));
      expect(line(tester), hasNoLine);
    });

    testWidgets('never stays in between', (tester) async {
      await tester.pumpWidget(view());
      final full = tester.getSize(bar).height;
      for (final (distance, height) in [(10.0, full), (30.0, 56.0)]) {
        await tester.drag(
          find.byType(ListView),
          Offset(0, -distance),
          touchSlopY: 0,
        );
        await tester.pump();
        expect(tester.getSize(bar).height, full - distance);
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.getSize(bar).height, inExclusiveRange(56, full));
        await tester.pumpAndSettle();
        expect(tester.getSize(bar).height, height);
        await tester.drag(find.byType(ListView), const Offset(0, 600));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('waits for whoever turns a wheel', (tester) async {
      await tester.pumpWidget(view());
      final full = tester.getSize(bar).height;
      final mouse = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(const Offset(400, 300));
      for (var i = 1; i <= 3; i++) {
        await tester.sendEventToBinding(mouse.scroll(const Offset(0, 6)));
        await tester.pumpAndSettle();
        expect(tester.getSize(bar).height, full - 6 * i);
      }
    });

    testWidgets('stays where it is without anything to scroll', (tester) async {
      await tester.pumpWidget(view(body: _rows(count: 3)));
      final full = tester.getSize(bar).height;
      await tester.drag(find.text('Row 1'), const Offset(0, -100));
      await tester.pump();
      expect(tester.getSize(bar).height, full);
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, full);
    });

    testWidgets('also gets small above a list with its own controller', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(view(body: _rows(controller: controller)));
      final full = tester.getSize(bar).height;
      controller.jumpTo(200);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getSize(bar).height, inExclusiveRange(56, full));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, 56);
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, full);
    });

    testWidgets('stays above a wheel, a text and the list of a field', (
      tester,
    ) async {
      final options = {for (var i = 1; i <= 60; i++) i: 'Option $i'};
      final text = TextEditingController(text: 'Line\n' * 60);
      addTearDown(text.dispose);
      final field = find.byType(EditableText);
      for (final (child, dragged) in [
        (const SizedBox(), find.text('Page')),
        (
          StyledWheelPicker<int>(options: options, value: 1, onChanged: (_) {}),
          find.text('Option 2'),
        ),
        (
          StyledTextField(semanticLabel: 'Text', controller: text, maxLines: 5),
          field,
        ),
        (
          StyledCombobox<int>(options: options, value: null, onChanged: (_) {}),
          find.text('Option 3'),
        ),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          view(body: Column(children: [const Text('Page'), child])),
        );
        final full = tester.getSize(bar).height;
        if (child is StyledCombobox) {
          await tester.tap(field);
          await tester.pumpAndSettle();
        }
        final way = tester.getTopLeft(dragged).dy;
        await tester.drag(dragged, const Offset(0, -120));
        await tester.pumpAndSettle();
        expect(tester.getSize(bar).height, full, reason: '$child');
        if (child is StyledCombobox) {
          expect(tester.getTopLeft(dragged).dy, lessThan(way));
        }
      }
    });

    testWidgets('gets small above a text that fills the page', (tester) async {
      final text = TextEditingController(text: 'Line\n' * 60);
      addTearDown(text.dispose);
      await tester.pumpWidget(
        view(
          body: StyledTextField(
            semanticLabel: 'Text',
            controller: text,
            maxLines: 30,
          ),
        ),
      );
      await tester.drag(find.byType(EditableText), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, 56);
    });

    testWidgets('can change, and the list stays where it is', (tester) async {
      await tester.pumpWidget(view());
      await scroll(tester, 300);
      final row = tester.getRect(find.text('Row 10'));
      await tester.pumpWidget(view(title: 'Letters'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Row 10')), row);
      expect(find.text('Notes'), findsNothing);
      expect(lettersOf(tester, 'Letters'), 17);
    });

    testWidgets('can get small for good, and keeps the state of the page', (
      tester,
    ) async {
      final states = <State>{};
      final body = Keeper(
        0,
        builder: (value, onChanged) => Text('Tapped $value times'),
      );
      Widget pages(bool isLarge) => view(isLarge: isLarge, body: body);
      await tester.pumpWidget(pages(true));
      final full = tester.getSize(bar).height;
      states.add(tester.state(find.byType(Keeper<int>)));
      await tester.pumpWidget(pages(false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getSize(bar).height, inExclusiveRange(56, full));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, 56);
      await tester.pumpWidget(pages(true));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, full);
      states.add(tester.state(find.byType(Keeper<int>)));
      expect(states, hasLength(1));
    });

    testWidgets('can come and go above a list that has scrolled', (
      tester,
    ) async {
      final states = <State>{};
      double row() => tester.getRect(find.text('Row 10')).top;

      /// The list stays where it is, and the bar is as low as before.
      Future<void> become({required bool isLarge}) async {
        final before = row();
        await tester.pumpWidget(view(isLarge: isLarge));
        expect(row(), before);
        while (tester.binding.hasScheduledFrame) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(row(), before);
          expect(tester.getSize(bar).height, 56);
        }
        states.add(tester.state(find.byType(Scrollable).last));
      }

      await tester.pumpWidget(view());
      final full = tester.getSize(bar).height;
      await tester.pumpWidget(view(isLarge: false));
      await tester.pumpAndSettle();
      await scroll(tester, 300);
      await become(isLarge: true);
      final before = row();
      await tester.drag(find.byType(ListView), const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(row(), greaterThan(before + 10));
      expect(tester.getSize(bar).height, 56);
      await become(isLarge: false);
      await become(isLarge: true);

      // It opens at the top, as if it had always been like that.
      await tester.drag(find.byType(ListView), const Offset(0, 800));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).height, full);
      expect(tester.getRect(find.text('Row 0')).top, full);
      expect(states, hasLength(1));

      // It can turn around on its way.
      await scroll(tester, 300);
      await tester.pumpWidget(view(isLarge: false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await become(isLarge: true);
      // Above a list that has not scrolled, it closes smoothly.
      await tester.drag(find.byType(ListView), const Offset(0, 800));
      await tester.pumpAndSettle();
      await tester.pumpWidget(view(isLarge: false));
      var last = full;
      while (tester.binding.hasScheduledFrame) {
        expect(row(), tester.getSize(bar).height + 500);
        expect(tester.getSize(bar).height, inInclusiveRange(last - 8, last));
        last = tester.getSize(bar).height;
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(last, 56);
    });

    testWidgets('is on the right where people start there', (tester) async {
      await tester.pumpWidget(view(direction: TextDirection.rtl));
      expect(tester.getRect(find.text('Notes')).right, 784);
      await scroll(tester, 300);
      expect(
        tester.getRect(find.text('Notes')).right,
        tester.getRect(_button('Menu')).left - 8,
      );
    });
  });

  testWidgets('Nothing jumps if it changes', (tester) async {
    Widget view(StyledAppBar bar) => app(isCentered: false, page(bar));
    await tester.pumpWidget(
      view(StyledAppBar(title: 'Notes', actions: [_action('Search')])),
    );
    final search = _button('Search');
    final before = tester.getRect(search);
    await tester.pumpWidget(
      view(
        StyledAppBar(
          title: '3 notes',
          subtitle: 'of 40',
          leading: _action('Cancel'),
          actions: [_action('Search'), _action('Delete')],
        ),
      ),
    );
    await tester.pump();
    expect(tester.getRect(search), before);
    await tester.pump(const Duration(milliseconds: 80));
    final onItsWay = tester.getRect(search);
    await tester.pumpAndSettle();
    final after = tester.getRect(search);
    expect(after.left, lessThan(before.left - 40));
    expect(onItsWay.left, inExclusiveRange(after.left, before.left));
    expect(find.text('Notes'), findsNothing);
    // A screen reader only knows the new title, also while the old one is
    // still on its way out.
    expect(tester.heard('3 notes'), isSemantics(isHeader: true));
    expect(find.bySemanticsLabel('Notes'), findsNothing);
  });

  testWidgets('An action can move to somewhere else', (tester) async {
    // For example, because a tour shows it wherever it is.
    final search = GlobalKey();
    Widget view({required bool isInBar}) => app(
      isCentered: false,
      page(
        StyledAppBar(
          title: 'Notes',
          actions: [
            if (isInBar)
              StyledIconButton(
                key: search,
                onPressed: () {},
                semanticLabel: 'Search',
                icon: const Icon(IconData(0x2b)),
              ),
            _action('Delete'),
          ],
        ),
        body: isInBar
            ? null
            : Center(
                child: StyledButton(
                  key: search,
                  onPressed: () {},
                  child: const Text('Search'),
                ),
              ),
      ),
    );
    await tester.pumpWidget(view(isInBar: true));
    for (final isInBar in [false, true, false]) {
      await tester.pumpWidget(view(isInBar: isInBar));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byKey(search), findsOne);
      expect(tester.heard('Search'), isSemantics(isButton: true));
      await tester.pumpAndSettle();
      expect(find.byType(StyledIconButton), findsNWidgets(isInBar ? 2 : 1));
    }
  });

  testWidgets('The title is where its style says', (tester) async {
    Widget view(String title) => app(
      isCentered: false,
      page(
        StyledAppBar(
          title: title,
          titleStyle: const Style(
            selfAlignment: Alignment.center,
            textStyle: TextStyle(color: red, fontSize: 20),
          ),
          leading: _action('Menu'),
          actions: [_action('Search'), _action('Delete')],
        ),
      ),
    );
    await tester.pumpWidget(view('Notes'));
    final title = find.text('Notes');
    expect(tester.getRect(title).center.dx, moreOrLessEquals(400));
    expect(tester.textStyleOf('Notes').color, red);
    expect(tester.textStyleOf('Notes').fontSize, 20);
    // A longer one doesn't get below the buttons beside it.
    final long = 'Notes ' * 6 + 'and';
    await tester.pumpWidget(view(long));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text(long)).right,
      lessThanOrEqualTo(tester.getRect(_button('Search')).left),
    );
  });

  testWidgets('It shares a small phone with large letters', (tester) async {
    tester.resize(const Size(320, 640));
    var saved = 0;
    await tester.pumpWidget(
      app(
        isCentered: false,
        textScale: 2,
        page(
          StyledAppBar(
            title: 'Everything from today',
            leading: _action('Menu'),
            actions: [
              StyledButton(
                onPressed: () => saved++,
                child: const Text('Save it'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), null);
    final title = tester.getRect(find.text('Everything from today'));
    final save = tester.getRect(find.byType(StyledButton));
    expect(title.width, greaterThan(50));
    expect(title.right, lessThanOrEqualTo(save.left));
    expect(save.right, lessThanOrEqualTo(312));
    // A word is never broken: this letter is 28 pixels wide.
    expect(
      tester.getSize(find.text('Save it')).width,
      greaterThanOrEqualTo(4 * 28),
    );
    await tester.tap(find.text('Save it'));
    expect(saved, 1);
  });

  testWidgets('A field takes all of its width', (tester) async {
    await tester.pumpWidget(
      app(
        isCentered: false,
        page(
          StyledAppBar(
            leading: _action('Menu'),
            actions: const [StyledTextField(hintText: 'Search')],
          ),
        ),
      ),
    );
    final field = tester.getRect(find.byType(StyledTextField));
    expect(field.left, tester.getRect(_button('Menu')).right + 4);
    expect(field.right, 792);
  });

  group('On a phone with a notch,', () {
    Future<void> show(WidgetTester tester, Style style) async {
      tester
        ..resize(const Size(800, 600))
        ..view.padding = const FakeViewPadding(left: 20, top: 40);
      await tester.pumpWidget(
        app(
          isCentered: false,
          page(
            StyledAppBar(
              title: 'Notes',
              style: style,
              leading: _action('Menu'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// The box with the color of the bar.
    Rect box(WidgetTester tester) => tester.getRect(
      find
          .descendant(
            of: bar,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is StyledContainer && widget.style.color == blue,
            ),
          )
          .first,
    );

    testWidgets('its color goes on behind that', (tester) async {
      await show(tester, const Style(color: blue));
      expect(box(tester).topLeft, Offset.zero);
      expect(box(tester).height, 40 + 56);
      final menu = tester.getRect(_button('Menu'));
      expect(menu.left, 28);
      expect(menu.center.dy, 40 + 28);
      expect(tester.getRect(find.text('Row 0')).topLeft, const Offset(20, 96));
    });

    testWidgets('it floats below that', (tester) async {
      await show(tester, const Style(color: blue, margin: EdgeInsets.all(10)));
      expect(box(tester).topLeft, const Offset(30, 50));
      expect(box(tester).height, 56);
    });

    testWidgets("the system's icons are readable on it", (tester) async {
      SystemUiOverlayStyle shown() => tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.descendant(
              of: bar,
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            ),
          )
          .value;
      await show(tester, const Style(color: blue));
      expect(shown(), SystemUiOverlayStyle.light);
      await show(tester, const Style(color: yellow));
      expect(shown(), SystemUiOverlayStyle.dark);
    });
  });
}
