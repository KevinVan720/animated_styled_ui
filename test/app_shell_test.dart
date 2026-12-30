import 'dart:math' show max, min;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/shell_navigation.dart';
import 'package:animated_styled_ui/src/with_mark.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/pixels.dart';

const _phone = Size(400, 800), _tablet = Size(800, 600);
const _desktop = Size(1300, 700);

const _places = [
  StyledDestination(label: 'Home', icon: Icon(IconData(0x2302))),
  StyledDestination(label: 'Find', icon: Icon(IconData(0x2315))),
  StyledDestination(label: 'Help', icon: Icon(IconData(0x2316))),
];

/// Rails that are as wide as somebody wants them to be.
const _rails = [
  null,
  Style(margin: EdgeInsets.all(12), padding: EdgeInsets.all(20)),
  Style(width: 130),
  Style(minWidth: 150),
  Style(maxWidth: 80),
];

/// A list that is higher than each window, and goes on below the others.
Widget _rows(String name) => ListView.builder(
  itemCount: 40,
  itemBuilder: (context, index) =>
      SizedBox(height: 50, child: Text('$name $index')),
);

StyledShellAction _action({VoidCallback? onPressed, Style? style}) =>
    StyledShellAction(
      icon: const Icon(IconData(0x2b)),
      label: 'Write',
      onPressed: onPressed,
      style: style,
    );

void main() {
  final bar = find.byType(ShellBar), side = find.byType(ShellSide);
  final list = find.byType(ListView).hitTestable();

  /// Without a [page], each part of the app has a list.
  Widget view({
    int first = 0,
    List<StyledDestination> destinations = _places,
    Widget Function(int place)? page,
    bool hasBranches = false,
    RawBranchBackBehavior backBehavior = RawBranchBackBehavior.firstDestination,
    ValueChanged<int>? onChosen,
    Widget? header,
    Widget? footer,
    StyledShellAction? action,
    bool showNavigation = true,
    bool extendBody = false,
    double minWidthForRail = 600,
    double minWidthForDrawer = 1200,
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    bool disableAnimations = false,
  }) {
    Widget pageOf(int place) =>
        page?.call(place) ?? _rows(_places[place].label);
    return filmed(
      app(
        isCentered: false,
        theme: theme,
        direction: direction,
        textScale: textScale,
        disableAnimations: disableAnimations,
        Keeper(
          first,
          builder: (value, onChanged) {
            void choose(int index) {
              onChosen?.call(index);
              onChanged(index);
            }

            return hasBranches
                ? StyledAppShell.branches(
                    destinations: destinations,
                    selectedIndex: value,
                    onDestinationSelected: choose,
                    header: header,
                    footer: footer,
                    action: action,
                    showNavigation: showNavigation,
                    extendBody: extendBody,
                    minWidthForRail: minWidthForRail,
                    minWidthForDrawer: minWidthForDrawer,
                    backBehavior: backBehavior,
                    branches: [
                      for (var i = 0; i < destinations.length; i++)
                        (context) => pageOf(i),
                    ],
                  )
                : StyledAppShell(
                    destinations: destinations,
                    selectedIndex: value,
                    onDestinationSelected: choose,
                    header: header,
                    footer: footer,
                    action: action,
                    showNavigation: showNavigation,
                    extendBody: extendBody,
                    minWidthForRail: minWidthForRail,
                    minWidthForDrawer: minWidthForDrawer,
                    body: pageOf(value),
                  );
          },
        ),
      ),
    );
  }

  /// Opens a page above the one with this text.
  void open(WidgetTester tester, String text, Widget page) =>
      Navigator.of(tester.element(find.text(text)))
          .push(StyledPageRoute<void>(builder: (context) => page))
          .ignore();

  /// Gives the window another size, and waits until everything has moved.
  Future<void> become(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    await tester.pumpAndSettle();
  }

  Rect rectOf(WidgetTester tester, String text) =>
      tester.getRect(find.text(text));

  group('There is', () {
    testWidgets('a bar, a rail or a drawer, as the window is wide', (
      tester,
    ) async {
      tester.resize(_phone);
      await tester.pumpWidget(view());
      expect(tester.getRect(bar), const Rect.fromLTRB(0, 736, 400, 800));
      expect(tester.getRect(list), const Rect.fromLTRB(0, 0, 400, 736));

      await become(tester, _tablet);
      final rail = tester.getRect(side);
      expect(rail.topLeft, Offset.zero);
      expect(rail.height, 600);
      expect(rail.width, inExclusiveRange(70, 120));
      expect(tester.getRect(list), Rect.fromLTRB(rail.right, 0, 800, 600));

      await become(tester, _desktop);
      expect(tester.getRect(side), const Rect.fromLTRB(0, 0, 256, 700));
      expect(tester.getRect(list), const Rect.fromLTRB(256, 0, 1300, 700));
      expect(bar, findsNothing);
    });

    testWidgets('what the app wants for a width', (tester) async {
      tester.resize(_desktop);
      Future<double> widthWith({
        double rail = 600,
        double drawer = 1200,
      }) async {
        await tester.pumpWidget(
          view(minWidthForRail: rail, minWidthForDrawer: drawer),
        );
        await tester.pumpAndSettle();
        return tester.any(bar) ? 0 : tester.getSize(side).width;
      }

      expect(await widthWith(drawer: 1300), 256);
      expect(await widthWith(drawer: 1301), inExclusiveRange(70, 120));
      // Somebody can fold it for more space.
      expect(await widthWith(drawer: double.infinity), lessThan(120));
      expect(await widthWith(rail: double.infinity, drawer: 1301), 0);
      expect(await widthWith(rail: double.infinity), 256);

      // It never needs more than there is.
      tester.view.physicalSize = const Size(200, 700);
      expect(await widthWith(drawer: 0), 200);
    });

    // Where the names and the icons are, and what they look like.
    List<Object> looksOf(WidgetTester tester) => [
      for (final StyledDestination(:label, :icon) in _places)
        for (final part in [find.text(label), find.byWidget(icon)])
          (
            tester.getRect(part),
            tester
                .widget<RichText>(
                  find.descendant(of: part, matching: find.byType(RichText)),
                )
                .text
                .style,
          ),
    ];

    for (final (name, size, build) in <(String, Size, Widget Function())>[
      (
        'the bar',
        _phone,
        () => Align(
          alignment: Alignment.bottomCenter,
          child: StyledNavigationBar(
            destinations: _places,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      ),
      (
        'the rail',
        _tablet,
        () => Align(
          alignment: Alignment.topLeft,
          child: StyledNavigationRail(
            destinations: _places,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      ),
      (
        'the drawer',
        _desktop,
        () => Align(
          alignment: Alignment.topLeft,
          child: StyledNavigationDrawer(
            destinations: _places,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      ),
    ]) {
      testWidgets('$name that also exists without it', (tester) async {
        tester.resize(size);
        for (final theme in [
          const StyledThemeData(),
          const StyledThemeData(
            navigationBar: Style(margin: EdgeInsets.all(12)),
            navigationRail: Style(padding: EdgeInsets.all(20)),
            navigationDrawer: Style(width: 300, color: blue),
            navigationItem: Style(minHeight: 70),
          ),
        ]) {
          // Only the texts of a page have a font for the signs of keys.
          await tester.pumpWidget(
            app(isCentered: false, theme: theme, StyledScaffold(body: build())),
          );
          await tester.pumpAndSettle();
          final alone = looksOf(tester);
          await tester.pumpWidget(view(theme: theme));
          await tester.pumpAndSettle();
          expect(looksOf(tester), alone);
        }
      });
    }

    testWidgets('a rail with everything in its middle, however wide it is', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        for (final rail in _rails) {
          Future<void> check() async {
            final item = find.byType(ShellItem);
            for (var i = 0; i < _places.length; i++) {
              final middle = tester.getCenter(item.at(i)).dx;
              for (final part in [Icon, Text]) {
                expect(
                  tester
                      .getCenter(
                        find.descendant(
                          of: item.at(i),
                          matching: find.byType(part),
                        ),
                      )
                      .dx,
                  closeTo(middle, 0.1),
                  reason: '$part, ${direction.name}, $rail',
                );
              }
            }
          }

          tester.resize(_tablet);
          await tester.pumpWidget(
            KeyedSubtree(
              key: UniqueKey(),
              child: view(
                direction: direction,
                theme: StyledThemeData(navigationRail: rail),
              ),
            ),
          );
          await check();
          await become(tester, _desktop);
          await become(tester, _tablet);
          await check();
        }
      }
    });

    testWidgets('a rail or a drawer on the right, if texts start there', (
      tester,
    ) async {
      tester.resize(_tablet);
      await tester.pumpWidget(view(direction: TextDirection.rtl));
      expect(tester.getRect(side).right, 800);
      expect(tester.getRect(list).right, tester.getRect(side).left);
      await become(tester, _desktop);
      expect(tester.getRect(side).left, 1300 - 256);
    });
  });

  group('What is open keeps its state', () {
    Widget counter(int place) => Column(
      children: [
        Keeper(0, builder: (value, _) => Text('Counted $value')),
        Expanded(child: _rows('Row')),
      ],
    );

    for (final hasBranches in [false, true]) {
      testWidgets(
        'in a window of another size, ${hasBranches ? 'also with' : 'without'} '
        'branches',
        (tester) async {
          tester.resize(_phone);
          await tester.pumpWidget(
            view(page: counter, hasBranches: hasBranches),
          );
          tester.state<KeeperState<int>>(find.byType(Keeper<int>).last).set(5);
          await tester.drag(list, const Offset(0, -500));
          await tester.pumpAndSettle();
          final top = rectOf(tester, 'Row 12').top;
          for (final size in [_tablet, _desktop, _tablet, _phone, _desktop]) {
            await become(tester, size);
            expect(find.text('Counted 5'), findsOne, reason: '$size');
            expect(rectOf(tester, 'Row 12').top, top, reason: '$size');
          }
        },
      );
    }

    testWidgets('while another part of the app is open', (tester) async {
      tester.resize(_tablet);
      await tester.pumpWidget(view(hasBranches: true));
      await tester.drag(list, const Offset(0, -500));
      await tester.pumpAndSettle();
      final top = rectOf(tester, 'Home 12').top;
      await tester.tap(find.text('Find'));
      await tester.pumpAndSettle();
      expect(find.text('Home 12'), findsNothing);
      open(tester, 'Find 1', const Text('Found'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(rectOf(tester, 'Home 12').top, top);
      await tester.tap(find.text('Find'));
      await tester.pumpAndSettle();
      expect(find.text('Found'), findsOne);

      // Choosing it again leads back to its first page.
      await tester.tap(find.text('Find'));
      await tester.pumpAndSettle();
      expect(find.text('Found'), findsNothing);
      expect(find.text('Find 1'), findsOne);
    });

    testWidgets('and the back button of a phone leads through it', (
      tester,
    ) async {
      for (final (behavior, places) in [
        (RawBranchBackBehavior.firstDestination, [0]),
        (RawBranchBackBehavior.history, [1, 0]),
      ]) {
        tester.resize(_phone);
        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey(behavior),
            child: view(hasBranches: true, backBehavior: behavior),
          ),
        );
        for (final label in ['Find', 'Help']) {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        open(tester, 'Help 1', const Text('An answer'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('An answer'), findsNothing);
        expect(tester.kept<int>(), 2);
        for (final place in places) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(tester.kept<int>(), place);
        }
      }
    });
  });

  group('Somebody can', () {
    testWidgets('choose a part of the app, also the same one again', (
      tester,
    ) async {
      final chosen = <int>[];
      for (final size in [_phone, _tablet, _desktop]) {
        tester.resize(size);
        chosen.clear();
        await tester.pumpWidget(
          view(
            destinations: [
              ..._places.take(2),
              const StyledDestination(
                label: 'Help',
                icon: Icon(IconData(0x2316)),
                enabled: false,
              ),
            ],
            onChosen: chosen.add,
          ),
        );
        await tester.pumpAndSettle();
        for (final label in ['Find', 'Find', 'Help', 'Home']) {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        expect(chosen, [1, 1, 0], reason: '$size');
      }
    });

    testWidgets('do that with the keyboard', (tester) async {
      for (final (size, next) in [
        (_phone, LogicalKeyboardKey.arrowRight),
        (_tablet, LogicalKeyboardKey.arrowDown),
        (_desktop, LogicalKeyboardKey.arrowDown),
      ]) {
        tester.resize(size);
        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey(size),
            child: view(
              page: (place) => StyledButton(
                onPressed: () {},
                child: Text('Do ${_places[place].label}'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        void expectFocus(Pattern name) => expect(
          tester.heard(name),
          isSemantics(isFocused: true),
          reason: '$size',
        );
        // A bar is after the page.
        if (size == _phone) await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.tab);
        expectFocus(RegExp('^Home'));
        await tester.pressKey(next);
        expectFocus(RegExp('^Find'));
        expect(tester.kept<int>(), 0);
        await tester.pressKey(LogicalKeyboardKey.enter);
        expect(tester.kept<int>(), 1);
        expectFocus(RegExp('^Find'));
        if (size == _phone) {
          await tester.pressTabAtTheEnd();
        } else {
          await tester.pressKey(LogicalKeyboardKey.tab);
        }
        expectFocus('Do Find');
      }
    });

    testWidgets('hear what there is, and what is chosen', (tester) async {
      for (final size in [_phone, _tablet, _desktop]) {
        tester.resize(size);
        await tester.pumpWidget(
          view(
            first: 1,
            destinations: const [
              StyledDestination(
                label: 'Home',
                semanticLabel: 'Home, 3 new',
                icon: Icon(IconData(0x2302)),
              ),
              StyledDestination(label: 'Find', icon: Icon(IconData(0x2315))),
            ],
            action: _action(onPressed: () {}),
          ),
        );
        await tester.pumpAndSettle();
        final home = tester.heard('Home, 3 new\nTab 1 of 2');
        expect(
          home,
          isSemantics(
            role: SemanticsRole.tab,
            isSelected: false,
            hasTapAction: true,
          ),
        );
        expect(tester.heard('Find\nTab 2 of 2'), isSemantics(isSelected: true));
        // The button is none of them.
        final all = home.parent!;
        expect((all.role, all.childrenCount), (SemanticsRole.tabBar, 2));
        expect(
          tester.heard('Write'),
          isSemantics(isButton: true, hasTapAction: true),
        );
        expect(
          find.semantics.byLabel('Navigation menu').evaluate(),
          hasLength(size == _desktop ? 1 : 0),
        );
      }
    });

    testWidgets('move the focus to each part, also in another place', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      addTearDown(tester.view.reset);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = _phone;
      await tester.pumpWidget(view());
      for (final size in [_phone, _tablet, _desktop, _phone, _desktop]) {
        await become(tester, size);
        for (final name in ['Home', 'Find', 'Help']) {
          final part = find.semantics
              .byLabel(RegExp('^$name\n'))
              .evaluate()
              .single;
          expect(
            part.getSemanticsData().hasAction(SemanticsAction.focus),
            isTrue,
            reason: '$name at ${size.width}',
          );
          tester.binding.performSemanticsAction(
            SemanticsActionEvent(
              type: SemanticsAction.focus,
              nodeId: part.id,
              viewId: tester.view.viewId,
            ),
          );
          await tester.pumpAndSettle();
          expect(part, isSemantics(isFocused: true));
        }
      }
      semantics.dispose();
    });

    testWidgets('get to a destination that is out of sight', (tester) async {
      tester.resize(const Size(800, 200));
      await tester.pumpWidget(
        view(
          first: 7,
          page: (_) => const SizedBox(),
          destinations: [
            for (var i = 0; i < 8; i++)
              StyledDestination(
                label: 'Part $i',
                icon: const Icon(IconData(0x2302)),
              ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Part 7').hitTestable(), findsOne);
      expect(find.text('Part 0').hitTestable(), findsNothing);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.home);
      expect(find.text('Part 0').hitTestable(), findsOne);
    });
  });

  group('What somebody can do everywhere', () {
    final button = find.byType(StyledButton);

    testWidgets('is at the end of a bar, and first in a rail', (tester) async {
      var count = 0;
      final action = _action(onPressed: () => count++);
      tester.resize(_phone);
      await tester.pumpWidget(view(action: action));
      expect(
        tester.getRect(button).left,
        greaterThan(rectOf(tester, 'Help').right),
      );
      await tester.tap(button);

      await become(tester, _tablet);
      expect(
        tester.getRect(button).bottom,
        lessThan(rectOf(tester, 'Home').top),
      );
      expect(tester.getCenter(button).dx, tester.getCenter(side).dx);
      await tester.tap(button);
      expect(find.text('Write'), findsNothing);

      await become(tester, _desktop);
      expect(tester.getSize(button).width, 256 - 16);
      await tester.tap(find.text('Write'));
      expect(count, 3);
    });

    testWidgets('has its name in a tooltip if there is no space', (
      tester,
    ) async {
      final name = find.text('Write');
      Future<Rect> hovered() async {
        final mouse = await tester.hover(button);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        final rect = tester.getRect(name);
        await mouse.removePointer();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        return rect;
      }

      tester.resize(_phone);
      await tester.pumpWidget(view(action: _action(onPressed: () {})));
      expect((await hovered()).bottom, lessThan(tester.getRect(button).top));
      expect(name, findsNothing);
      await become(tester, _tablet);
      // It isn't in front of the destinations.
      expect((await hovered()).left, greaterThan(tester.getRect(button).right));
      expect(name, findsNothing);
      // Here, everybody can read it anyway.
      await become(tester, _desktop);
      await hovered();
      expect(name, findsOne);
    });

    testWidgets('can have a long name', (tester) async {
      final button = find.byType(StyledButton);
      for (final name in ['Write', 'New message', 'Write to all of them']) {
        for (final textScale in [1.0, 2.0]) {
          tester.resize(_desktop);
          await tester.pumpWidget(
            KeyedSubtree(
              key: UniqueKey(),
              child: view(
                textScale: textScale,
                action: StyledShellAction(
                  icon: const Icon(IconData(0x2b)),
                  label: name,
                  onPressed: () {},
                ),
              ),
            ),
          );
          final icon = find.descendant(of: button, matching: find.byType(Icon));
          final whole = tester.getSize(find.text(name)).width;
          void expectInside() {
            final box = tester.getRect(button), text = rectOf(tester, name);
            expect(tester.getRect(icon).left, greaterThan(box.left + 6));
            expect(text.right, lessThan(box.right - 6));
          }

          expectInside();
          for (final size in [_tablet, _desktop]) {
            tester.view.physicalSize = size;
            final way = [tester.getCenter(icon).dx];
            for (var i = 0; i < 60; i++) {
              await tester.pump(Duration(milliseconds: i == 0 ? 0 : 16));
              way.add(tester.getCenter(icon).dx);
              if (tester.any(find.text(name))) {
                // It is cut off. Otherwise, it would end somewhere else in each
                // frame.
                expect(tester.getSize(find.text(name)).width, whole);
              }
            }
            await tester.pumpAndSettle();
            // The icon takes the shortest way, and swings a little.
            final last = tester.getCenter(icon).dx, more = 2 * textScale;
            for (final x in way) {
              expect(
                x,
                inInclusiveRange(
                  min(way[0], last) - more,
                  max(way[0], last) + more,
                ),
                reason: '$name at $textScale: $way',
              );
            }
          }
          expectInside();
        }
      }
    });

    testWidgets('can be disabled, and have its own look', (tester) async {
      tester.resize(_phone);
      await tester.pumpWidget(
        view(
          action: _action(style: const Style(color: green)),
        ),
      );
      expect(tester.heard('Write'), isSemantics(isEnabled: false));
      expect(tester.lookIn(button).color, green);
    });

    testWidgets('comes and goes smoothly', (tester) async {
      for (final size in [_phone, _tablet, _desktop]) {
        tester.resize(size);
        final near = find.text(size == _phone ? 'Help' : 'Home');
        Offset place() => tester.getCenter(near);
        await tester.pumpWidget(view());
        await tester.pumpAndSettle();
        final without = place();
        await tester.pumpWidget(view(action: _action(onPressed: () {})));
        await tester.pump();
        expect(place(), without);
        await tester.pump(const Duration(milliseconds: 60));
        final onItsWay = (place() - without).distance;
        await tester.pumpAndSettle();
        final way = (place() - without).distance;
        expect(onItsWay, inExclusiveRange(0, way), reason: '$size');
        await tester.pumpWidget(view());
        await tester.pump(const Duration(milliseconds: 60));
        expect((place() - without).distance, inExclusiveRange(0, way));
        await tester.pumpAndSettle();
        expect(place(), without);
      }
    });
  });

  group('Several things that somebody can do', () {
    final button = find.byType(StyledMenuButton);
    final popup = find.byType(GrowingPopup);
    late List<String> log;
    setUp(() => log = []);

    StyledShellAction several({bool isEmpty = false, Style? menuStyle}) =>
        StyledShellAction.menu(
          icon: const Icon(IconData(0x2b)),
          label: 'New',
          menuStyle: menuStyle,
          items: [
            if (!isEmpty)
              for (final name in ['Letter', 'Folder'])
                StyledMenuItem(label: name, onPressed: () => log.add(name)),
          ],
        );

    testWidgets('are in a menu that grows out of the button', (tester) async {
      for (final direction in TextDirection.values) {
        for (final size in [_phone, _tablet, _desktop]) {
          final reason = '$size, ${direction.name}';
          tester.resize(size);
          await tester.pumpWidget(
            KeyedSubtree(
              key: UniqueKey(),
              child: view(direction: direction, action: several()),
            ),
          );
          final closed = tester.getRect(button);
          expect(find.text('New'), findsNWidgets(size == _desktop ? 1 : 0));
          await tester.tap(button);
          await tester.pumpAndSettle();
          // It covers the button, and grows away from the edge that this is at.
          final box = find
              .descendant(of: popup, matching: find.byType(StyledContainer))
              .first;
          final menu = tester.getRect(box);
          final isBar = size == _phone;
          final isAtLeft = isBar == (direction == TextDirection.rtl);
          expect(
            isAtLeft ? menu.left : menu.right,
            moreOrLessEquals(
              isAtLeft ? closed.left : closed.right,
              epsilon: 0.5,
            ),
            reason: reason,
          );
          expect(
            isBar ? menu.bottom : menu.top,
            moreOrLessEquals(isBar ? closed.bottom : closed.top, epsilon: 0.5),
            reason: reason,
          );
          expect((Offset.zero & size).expandToInclude(menu).size, size);
          await tester.tap(find.text('Folder'));
          await tester.pumpAndSettle();
          expect(popup, findsNothing);
          expect(tester.getRect(button), closed, reason: reason);
        }
      }
      expect(log, List.filled(6, 'Folder'));
    });

    testWidgets('open smoothly', (tester) async {
      for (final size in [_phone, _tablet, _desktop]) {
        tester.resize(size);
        await tester.pumpWidget(view(action: several()));
        await tester.pumpAndSettle();
        final opening = await film(tester, () => tester.tap(button));
        expectSmooth(opening, 'It opens at $size');
        await tester.pumpAndSettle();
        final closing = await film(
          tester,
          () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        );
        expectSmooth(closing, 'It closes at $size');
        await tester.pumpAndSettle();
      }
    });

    testWidgets('open with the keyboard, too', (tester) async {
      for (final size in [_phone, _tablet, _desktop]) {
        void expectFocus(String name) => expect(
          tester.heard(name),
          isSemantics(isFocused: true),
          reason: '$size',
        );
        tester.resize(size);
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: view(action: several()),
          ),
        );
        await tester.pressKey(LogicalKeyboardKey.tab);
        // In a bar, it is after the pages.
        if (size == _phone) await tester.pressKey(LogicalKeyboardKey.tab);
        expectFocus('New');
        await tester.pressKey(LogicalKeyboardKey.enter);
        expectFocus('Letter');
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        await tester.pressKey(LogicalKeyboardKey.enter);
        expect(popup, findsNothing);
        expectFocus('New');
      }
      expect(log, List.filled(3, 'Folder'));
    });

    testWidgets('have a name in a tooltip until the menu opens', (
      tester,
    ) async {
      tester.resize(_tablet);
      await tester.pumpWidget(view(action: several()));
      expect(
        tester.heard('New'),
        isSemantics(
          isButton: true,
          hasTapAction: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      await tester.hover(button);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOne);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('New'), findsNothing);
      expect(find.text('Letter'), findsOne);
    });

    testWidgets('can be none, and have their own look', (tester) async {
      tester.resize(_phone);
      await tester.pumpWidget(view(action: several(isEmpty: true)));
      expect(tester.heard('New'), isSemantics(isEnabled: false));
      await tester.pumpWidget(
        view(
          action: several(menuStyle: const Style(color: green)),
        ),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<StyledContainer>(
              find.descendant(
                of: popup,
                matching: find.byType(StyledContainer),
              ),
            )
            .map((container) => container.style.color),
        contains(green),
      );
    });

    testWidgets('can open again after the window gets wider', (tester) async {
      tester.resize(_tablet);
      await tester.pumpWidget(view(action: several()));
      await tester.tap(button);
      await tester.pumpAndSettle();
      // Like all other menus, it closes then.
      await become(tester, _desktop);
      expect(popup, findsNothing);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Letter'));
      await tester.pumpAndSettle();
      expect(log, ['Letter']);
    });
  });

  group('What is new in a part of the app', () {
    const mark = Key('mark');
    List<StyledDestination> places({Widget? badge}) => [
      _places[0],
      StyledDestination(
        label: _places[1].label,
        icon: _places[1].icon,
        badge: badge,
      ),
      _places[2],
    ];
    const badge = SizedBox(key: mark, width: 24, height: 18);
    Rect markOf(WidgetTester tester) => tester.getRect(find.byKey(mark));

    testWidgets('is on its icon, and in a drawer at the end of the row', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        for (final size in [_phone, _tablet, _desktop]) {
          tester.resize(size);
          await tester.pumpWidget(
            KeyedSubtree(
              key: UniqueKey(),
              child: view(
                direction: direction,
                destinations: places(badge: badge),
              ),
            ),
          );
          final isLtr = direction == TextDirection.ltr;
          final icon = tester.getRect(find.byWidget(_places[1].icon));
          final label = rectOf(tester, 'Find'), mark = markOf(tester);
          expect(
            OnIcon.of(tester.element(find.byKey(const Key('mark')))),
            size != _desktop,
          );
          if (size == _desktop) {
            final row = tester.getRect(
              find.ancestor(
                of: find.text('Find'),
                matching: find.byType(ShellItem),
              ),
            );
            expect(mark.center.dy, label.center.dy);
            expect(isLtr ? row.right - mark.right : mark.left - row.left, 12);
            expect(
              isLtr ? label.left - icon.right : icon.left - label.right,
              8,
            );
          } else {
            // The label and the icon are where they are without it.
            expect(
              icon.center.dx,
              moreOrLessEquals(label.center.dx, epsilon: 0.6),
            );
            final corner = isLtr ? icon.topRight : icon.topLeft;
            expect(mark.contains(corner), isTrue, reason: '$mark $corner');
            // It grows away from the icon.
            expect(
              isLtr ? mark.right - icon.right : icon.left - mark.left,
              greaterThan(10),
            );
          }
        }
      }
    });

    testWidgets('goes from there to there', (tester) async {
      for (final direction in TextDirection.values) {
        tester.resize(_tablet);
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: view(
              direction: direction,
              destinations: places(badge: badge),
            ),
          ),
        );
        for (final size in [_desktop, _tablet]) {
          double end() {
            final Rect(:left, :right) = markOf(tester);
            return direction == TextDirection.ltr ? right : size.width - left;
          }

          tester.view.physicalSize = size;
          await tester.pump();
          final across = [end()], down = [markOf(tester).top];
          for (var i = 0; i < 60; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            across.add(end());
            down.add(markOf(tester).top);
          }
          expect((across.last - across.first).abs(), greaterThan(100));
          for (final way in [across, down]) {
            final all = way.last - way.first;
            for (var i = 1; i < way.length; i++) {
              final step = way[i] - way[i - 1];
              expect(
                all.abs() < 10 ? step / 10 : step / all,
                inInclusiveRange(-0.05, 0.3),
                reason: '$size, ${direction.name}: $way',
              );
            }
          }
          await tester.pumpAndSettle();
        }
      }
    });

    testWidgets('comes and goes smoothly', (tester) async {
      for (final size in [_phone, _tablet, _desktop]) {
        tester.resize(size);
        await tester.pumpWidget(view(destinations: places()));
        await tester.pumpAndSettle();
        final before = rectOf(tester, 'Find');
        for (final badge in [const StyledBadge(count: 3), null]) {
          final change = await film(
            tester,
            () => tester.pumpWidget(view(destinations: places(badge: badge))),
          );
          expectSmooth(change, '$badge at $size');
          await tester.pumpAndSettle();
          expect(rectOf(tester, 'Find'), before);
          expect(
            find.byType(StyledBadge),
            findsNWidgets(badge == null ? 0 : 1),
          );
        }
      }
    });

    testWidgets('takes no space without a number', (tester) async {
      tester.resize(_desktop);
      const long = 'What everybody has written in all of these years';
      Size sizeWith(Widget? badge) => tester.getSize(find.text(long));
      final sizes = <Size>[];
      for (final badge in [
        null,
        const StyledBadge(count: 0),
        const StyledBadge(count: 12),
      ]) {
        await tester.pumpWidget(
          view(
            destinations: [
              StyledDestination(
                label: long,
                icon: _places[0].icon,
                badge: badge,
              ),
              _places[1],
            ],
          ),
        );
        await tester.pumpAndSettle();
        sizes.add(sizeWith(badge));
      }
      expect(sizes[1], sizes[0]);
      expect(sizes[2].width, lessThan(sizes[0].width - 20));
    });
  });

  testWidgets('A drawer has a header and a footer', (tester) async {
    tester.resize(_desktop);
    final large = view(
      header: const Row(
        children: [
          Text('+'),
          Expanded(child: Text('Letters')),
        ],
      ),
      footer: const Text('Ada'),
      action: _action(onPressed: () {}),
    );
    await tester.pumpWidget(large);
    final (header, action) = (
      rectOf(tester, 'Letters'),
      rectOf(tester, 'Write'),
    );
    // It is where the title of a page is, and as wide as the destinations.
    expect(header.center.dy, 28);
    expect(header.right, 256 - 8);
    expect(action.top, greaterThan(header.bottom));
    expect(rectOf(tester, 'Home').top, greaterThan(action.bottom));
    expect(rectOf(tester, 'Ada').bottom, 700 - 8);

    for (final size in [_tablet, _phone]) {
      await become(tester, size);
      expect(find.text('Letters'), findsNothing);
      expect(find.text('Ada'), findsNothing);
    }
  });

  group('On a phone,', () {
    const notch = FakeViewPadding(top: 40, bottom: 30);

    void useKeyboard(WidgetTester tester, double height) => tester.view
      ..viewInsets = FakeViewPadding(bottom: height)
      ..padding = height > 0 ? const FakeViewPadding(top: 40) : notch;

    testWidgets("the bar goes on below the system's own", (tester) async {
      tester
        ..resize(_phone)
        ..view.padding = notch;
      late EdgeInsets inside;
      await tester.pumpWidget(
        view(
          page: (_) => Builder(
            builder: (context) {
              inside = MediaQuery.paddingOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      );
      expect(tester.getRect(bar), const Rect.fromLTRB(0, 706, 400, 800));
      expect(rectOf(tester, 'Home').bottom, lessThan(770));
      expect(inside, const EdgeInsets.only(top: 40));
    });

    testWidgets('and in a wider window, a rail does that beside a notch', (
      tester,
    ) async {
      tester
        ..resize(const Size(800, 400))
        ..view.padding = const FakeViewPadding(left: 40, right: 40, bottom: 20);
      late EdgeInsets inside;
      await tester.pumpWidget(
        view(
          page: (_) => Builder(
            builder: (context) {
              inside = MediaQuery.paddingOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      );
      expect(tester.getRect(side).left, 0);
      expect(rectOf(tester, 'Home').left, greaterThan(40));
      expect(inside, const EdgeInsets.only(right: 40, bottom: 20));
    });

    for (final extendBody in [false, true]) {
      testWidgets(
        'the keyboard covers the bar, ${extendBody ? 'also with' : 'without'} '
        'something behind it',
        (tester) async {
          tester
            ..resize(_phone)
            ..view.padding = notch;
          await tester.pumpWidget(
            view(
              extendBody: extendBody,
              page: (_) => StyledScaffold(
                body: _rows('Row'),
                footer: const SizedBox(height: 60, child: Text('Below')),
              ),
            ),
          );
          final top = tester.getRect(bar).top;
          expect(rectOf(tester, 'Below').top, top - 60);
          useKeyboard(tester, 300);
          await tester.pumpAndSettle();
          expect(rectOf(tester, 'Below').top, 500 - 60);
          // As it opens, it only covers a part of the bar.
          useKeyboard(tester, 20);
          await tester.pumpAndSettle();
          expect(rectOf(tester, 'Below').top, tester.getRect(bar).top - 60);
        },
      );
    }

    testWidgets('a list can go on behind a bar that floats', (tester) async {
      const theme = StyledThemeData(
        navigationBar: Style(margin: EdgeInsets.all(12)),
      );
      tester
        ..resize(_phone)
        ..view.padding = notch;
      await tester.pumpWidget(view(theme: theme));
      final top = tester.getRect(bar).top;
      expect(tester.getRect(list).bottom, top);
      for (final hasBranches in [false, true]) {
        await tester.pumpWidget(
          view(theme: theme, extendBody: true, hasBranches: hasBranches),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(list).bottom, 800);
        await tester.drag(list, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(rectOf(tester, 'Home 39').top + 50, top);
      }
      // Beside a rail, there is nothing to go on behind.
      await become(tester, _tablet);
      expect(tester.getRect(list).left, tester.getRect(side).right);
    });

    testWidgets('a message stays above the bar', (tester) async {
      tester.resize(_phone);
      await tester.pumpWidget(view());
      showStyledToast(
        context: tester.element(list),
        message: 'Saved',
        duration: null,
      );
      await tester.pumpAndSettle();
      final message = find.ancestor(
        of: find.text('Saved'),
        matching: find.byType(Dismissible),
      );
      expect(tester.getRect(message).bottom, tester.getRect(bar).top - 12);
    });

    testWidgets('a page can do without the bar', (tester) async {
      tester.resize(_phone);
      await tester.pumpWidget(view());
      await tester.pumpWidget(view(showNavigation: false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getRect(bar).top, inExclusiveRange(736, 800));
      expect(find.text('Find').hitTestable(), findsNothing);
      await tester.pumpAndSettle();
      expect(tester.getRect(list).bottom, 800);
      expect(find.semantics.byLabel(RegExp('^Find\n')), findsNothing);

      await tester.pumpWidget(view());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getRect(bar).top, inExclusiveRange(736, 800));
      await tester.pumpAndSettle();
      expect(tester.getRect(bar).top, 736);
      expect(tester.getRect(list).bottom, 736);
    });

    testWidgets('there is no bar for another page of the same part', (
      tester,
    ) async {
      tester.resize(_phone);
      await tester.pumpWidget(view(hasBranches: true));
      open(
        tester,
        'Home 1',
        const StyledScaffold(
          appBar: StyledAppBar(title: 'A letter'),
          body: Text('Dear Ada'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Home').hitTestable(), findsNothing);
      // A window with enough space still has the others.
      await become(tester, _tablet);
      expect(find.text('Home').hitTestable(), findsOne);
      expect(find.text('Dear Ada'), findsOne);
      await become(tester, _phone);
      expect(find.text('Home').hitTestable(), findsNothing);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Home').hitTestable(), findsOne);
      expect(tester.getRect(bar).top, 736);
    });
  });

  group('Its page', () {
    /// The boxes that have a color.
    Iterable<Style> painted(WidgetTester tester) => [
      for (final box in tester.widgetList<StyledContainer>(
        find.byType(StyledContainer),
      ))
        if (box.style.color case final color? when color.a > 0) box.style,
    ];

    testWidgets('has a color and readable texts without anything else', (
      tester,
    ) async {
      tester.resize(_phone);
      await tester.pumpWidget(
        WidgetsApp(
          color: blue,
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: StyledAppShell(
            destinations: _places,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            body: const Text('Body'),
          ),
        ),
      );
      expect(painted(tester).first.color, paper);
      expect(tester.textStyleOf('Body').color, ink);
      expect(
        tester.textStyleOf('Body').decoration,
        isNot(TextDecoration.underline),
      );
    });

    testWidgets('is not painted again in a StyledApp', (tester) async {
      tester.resize(_phone);
      const theme = StyledThemeData(
        page: Style(color: yellow, textStyle: TextStyle(letterSpacing: 2)),
      );
      const page = StyledScaffold(body: Text('Body'));
      Future<int> pagesIn(Widget home) async {
        await tester.pumpWidget(StyledApp(theme: theme, home: home));
        await tester.pumpAndSettle();
        expect(tester.textStyleOf('Body').letterSpacing, 2);
        return painted(tester).where((look) => look.color == yellow).length;
      }

      final without = await pagesIn(page);
      final shell = StyledAppShell(
        destinations: _places,
        selectedIndex: 0,
        onDestinationSelected: (_) {},
        body: page,
      );
      expect(await pagesIn(shell), without);
    });

    testWidgets('is behind a bar that floats', (tester) async {
      tester.resize(_phone);
      await tester.pumpWidget(
        view(
          theme: const StyledThemeData(
            page: Style(color: yellow),
            navigationBar: Style(margin: EdgeInsets.all(12), color: blue),
          ),
          page: (_) => const StyledScaffold(body: Text('Body')),
        ),
      );
      await tester.pumpAndSettle();
      expect(await colorAt(tester, const Offset(6, 790)), yellow);
      expect(await colorAt(tester, const Offset(30, 784)), blue);
    });
  });

  group('Nothing jumps,', () {
    /// What is there after each frame, until nothing moves any more.
    Future<List<T>> after<T>(
      WidgetTester tester,
      Size size,
      T Function() of, {
      int frames = 60,
    }) async {
      tester.view.physicalSize = size;
      return [
        for (var i = 0; i < frames; i++)
          await tester
              .pump(Duration(milliseconds: i == 0 ? 0 : 16))
              .then((_) => of()),
      ];
    }

    /// It never goes most of the way at once, and never [back] by more than
    /// this part of it.
    void expectOneWay(Iterable<double> places, {double back = 0.001}) {
      final all = places.toList();
      final way = all.last - all.first;
      for (var i = 1; i < all.length; i++) {
        final step = (all[i] - all[i - 1]) / way;
        expect(step, inInclusiveRange(-back, 0.3), reason: '$i: $all');
      }
    }

    testWidgets('and a rail turns into a drawer and back', (tester) async {
      tester.resize(_tablet);
      await tester.pumpWidget(
        view(
          header: const Text('Letters'),
          footer: const Text('Ada'),
          action: _action(onPressed: () {}),
        ),
      );
      final indicator = find.descendant(
        of: side,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is StyledContainer &&
              widget.style.color == ink.withValues(alpha: 0.12),
        ),
      );
      final item = find.ancestor(
        of: find.text('Find'),
        matching: find.byType(ShellItem),
      );
      final ways = <List<double>>[];
      for (final size in [_desktop, _tablet]) {
        final frames = await after(tester, size, () {
          final outside = tester.getSize(side).width;
          return (
            outside: outside,
            inside: [
              for (final part in [indicator, item, find.byType(StyledButton)])
                outside - tester.getSize(part).width,
            ],
            icon: tester.getRect(find.byWidget(_places[1].icon)).left,
          );
        });
        expectOneWay([for (final frame in frames) frame.outside]);
        final (first, last) = (frames.first.outside, frames.last.outside);
        ways.add([
          for (final (:outside, inside: _, icon: _) in frames)
            (outside - first) / (last - first),
        ]);
        // The icons take the shortest way.
        final (from, to) = (frames.first.icon, frames.last.icon);
        for (final (:icon, inside: _, outside: _) in frames) {
          expect(icon, inInclusiveRange(min(from, to) - 4, max(from, to) + 4));
        }
        // All of them always fill the space in it.
        for (final (index, frame) in frames.indexed) {
          for (final space in frame.inside) {
            expect(space, inInclusiveRange(12, 17.1), reason: '$index');
            expect(space, moreOrLessEquals(frame.inside.first, epsilon: 0.01));
          }
        }
        await tester.pumpAndSettle();
      }
      // It closes like it opens.
      for (final (index, open) in ways.first.indexed) {
        expect(ways.last[index], moreOrLessEquals(open, epsilon: 0.05));
      }
    });

    testWidgets('and a bar goes away before a rail comes in', (tester) async {
      const wide = Size(800, 800);
      ({double? bar, double? side}) now() => (
        bar: tester.any(bar) ? tester.getRect(bar).top : null,
        side: tester.any(side) ? tester.getSize(side).width : null,
      );
      // What is there first can also be the only thing that there ever was.
      for (final (from, to) in [(_phone, wide), (wide, _phone)]) {
        tester.resize(from);
        await tester.pumpWidget(
          KeyedSubtree(key: ValueKey(from), child: view()),
        );
        for (final size in [to, from]) {
          final frames = await after(tester, size, now);
          expectOneWay([for (final frame in frames) ?frame.bar]);
          expectOneWay([for (final frame in frames) ?frame.side]);
          expect(frames.first.bar != null, size == wide);
          expect(frames.last.bar != null, size == _phone);
          expect(frames.any((it) => it.bar != null && it.side != null), false);
          // There is no pause between them.
          expect(
            frames.where((it) => (it.bar ?? 800) > 799 && (it.side ?? 0) < 1),
            hasLength(lessThan(5)),
          );
          await tester.pumpAndSettle();
        }
      }
    });

    testWidgets('and both turn around if the window does', (tester) async {
      const wide = Size(800, 800);
      tester.resize(_phone);
      await tester.pumpWidget(view());
      await after(tester, wide, () {}, frames: 6);
      final onItsWay = tester.getRect(bar).top;
      expect(onItsWay, inExclusiveRange(736, 800));
      var tops = await after(tester, _phone, () => tester.getRect(bar).top);
      expect(tops.first, moreOrLessEquals(onItsWay, epsilon: 5));
      await tester.pumpAndSettle();
      expect(tester.getRect(bar).top, 736);

      await become(tester, wide);
      final width = tester.getSize(side).width;
      await after(tester, _phone, () {}, frames: 6);
      expect(tester.getSize(side).width, inExclusiveRange(1, width - 1));
      tops = await after(tester, wide, () => tester.getSize(side).width);
      await tester.pumpAndSettle();
      expect(tester.getSize(side).width, width);
      expect(tester.getRect(list).left, width);
    });

    testWidgets('also if an app has no size at first', (tester) async {
      for (final size in [_phone, _tablet, _desktop]) {
        tester.resize(Size.zero);
        await tester.pumpWidget(
          KeyedSubtree(key: ValueKey(size), child: view()),
        );
        final frames = await after(
          tester,
          size,
          () => [
            for (final part in [bar, side, list])
              tester.any(part) ? tester.getRect(part) : null,
          ],
        );
        expect(frames.first.first != null, size == _phone);
        for (final frame in frames) {
          expect(frame, frames.last);
        }
      }
    });

    group(
      'and what is open never has less space than before and after that,',
      () {
        const page = ValueKey('page');

        /// There is something in the page that needs all of the space that this
        /// has at both ends. If it doesn't fit, it throws an error.
        Future<void> check(
          WidgetTester tester,
          Size from,
          Size to, {
          TextDirection direction = TextDirection.ltr,
          StyledThemeData? theme,
          List<StyledDestination> destinations = _places,
          double textScale = 1,
        }) async {
          Future<Size> start(Size size, {Size needed = Size.zero}) async {
            tester.resize(size);
            final app = view(
              theme: theme,
              direction: direction,
              textScale: textScale,
              destinations: destinations,
              header: const Text('Letters'),
              action: _action(onPressed: () {}),
              page: (_) => Column(
                key: page,
                children: [
                  Row(children: [SizedBox.fromSize(size: needed)]),
                ],
              ),
            );
            await tester.pumpWidget(KeyedSubtree(key: UniqueKey(), child: app));
            return tester.getSize(find.byKey(page));
          }

          final last = await start(to), first = await start(from);
          final needed = Size(
            min(first.width, last.width),
            min(first.height, last.height),
          );
          await start(from, needed: needed);
          final frames = await after(
            tester,
            to,
            () => (
              page: tester.getRect(find.byKey(page)),
              side: tester.any(side) ? tester.getRect(side) : null,
            ),
          );
          final reason = '$from to $to, ${direction.name}';
          for (final (page: place, side: beside) in frames) {
            expect(
              place.width,
              greaterThan(needed.width - 0.1),
              reason: reason,
            );
            if (first.width > last.width) {
              // It is only laid out once.
              expect(place.width, closeTo(last.width, 0.1), reason: reason);
            }
            // The navigation is never in front of it.
            final (edge, end) = direction == TextDirection.ltr
                ? (place.left, beside?.right ?? 0)
                : (place.right, beside?.left ?? to.width);
            expect(edge, closeTo(end, 0.1), reason: reason);
          }
          if (tester.any(side) || frames.first.side != null) {
            // At first, large letters can need more space than a drawer has.
            expectOneWay([
              for (final frame in frames) ?frame.side?.width,
            ], back: 0.06);
          }
          await tester.pumpAndSettle();
          expect(tester.getSize(find.byKey(page)), last);
        }

        for (final direction in TextDirection.values) {
          testWidgets(direction.name, (tester) async {
            for (final (from, to) in const [
              // Two apps beside each other, or a phone that folds.
              (1440.0, 390.0),
              (1440.0, 800.0),
              (800.0, 390.0),
              // One step of a mouse that pulls at the window.
              (1210.0, 1190.0),
              (610.0, 590.0),
            ]) {
              await check(
                tester,
                Size(from, 800),
                Size(to, 800),
                direction: direction,
              );
            }
          });

          testWidgets('also beside any other rail, ${direction.name}', (
            tester,
          ) async {
            tester.view.padding = const FakeViewPadding(left: 14, right: 10);
            for (final rail in _rails) {
              await check(
                tester,
                const Size(1440, 800),
                const Size(800, 800),
                theme: StyledThemeData(navigationRail: rail),
                direction: direction,
              );
            }
          });
        }

        testWidgets('also with longer names, and larger letters', (
          tester,
        ) async {
          const names = [
            StyledDestination(label: 'Messages', icon: Icon(IconData(0x2302))),
            StyledDestination(label: 'Home', icon: Icon(IconData(0x2315))),
          ];
          for (final textScale in [1.0, 1.2, 2.0]) {
            for (final theme in const [
              null,
              StyledThemeData(
                navigationItem: Style(
                  margin: EdgeInsets.symmetric(horizontal: 3),
                  selected: Style(padding: EdgeInsets.all(20)),
                ),
                navigationRail: Style(textStyle: TextStyle(letterSpacing: 2)),
              ),
            ]) {
              await check(
                tester,
                const Size(1440, 800),
                const Size(800, 800),
                destinations: names,
                textScale: textScale,
                theme: theme,
              );
            }
          }
        });

        testWidgets('also from top to bottom', (tester) async {
          for (final (from, to) in const [
            // Somebody turns a phone, and that needs a rail then.
            (Size(400, 800), Size(800, 400)),
            (Size(800, 400), Size(400, 800)),
            (Size(400, 800), Size(400, 500)),
          ]) {
            await check(tester, from, to);
          }
        });

        testWidgets('but it is cut off at its edge', (tester) async {
          tester.resize(const Size(1500, 100));
          Widget view(double width, TextDirection direction) => pictured(
            app(
              isCentered: false,
              direction: direction,
              ColoredBox(
                color: red,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(
                    width: width,
                    child: StyledAppShell(
                      destinations: _places,
                      selectedIndex: 0,
                      onDestinationSelected: (_) {},
                      body: const ColoredBox(color: yellow),
                    ),
                  ),
                ),
              ),
            ),
          );
          for (final direction in TextDirection.values) {
            await tester.pumpWidget(view(1300, direction));
            await tester.pumpAndSettle();
            await tester.pumpWidget(view(700, direction));
            await tester.pump(const Duration(milliseconds: 16));
            final pixels = await picture(tester);
            Color at(double x) => pixels.at(
              Offset(direction == TextDirection.ltr ? x : 1500 - x, 50),
            );
            expect(at(690), yellow);
            expect(at(710), red);
            await tester.pumpAndSettle();
          }
        });
      },
    );

    for (final isOff in [false, true]) {
      testWidgets(
        'and everything is there at once '
        '${isOff ? 'without animations' : 'for somebody who wants less motion'}',
        (tester) async {
          if (!isOff) tester.wantLessMotion();
          tester.resize(_phone);
          await tester.pumpWidget(
            view(
              disableAnimations: isOff,
              header: const Text('Letters'),
              action: _action(onPressed: () {}),
            ),
          );
          List<Rect> places() => [
            for (final part in [
              list,
              find.text('Home'),
              find.text('Help'),
              find.byType(StyledButton),
            ])
              tester.getRect(part),
          ];
          for (final size in [_tablet, _desktop, _tablet, _phone]) {
            tester.view.physicalSize = size;
            await tester.pump();
            await tester.pump();
            expect(tester.any(bar), size == _phone);
            expect(tester.any(side), size != _phone);
            final atOnce = places();
            await tester.pumpAndSettle();
            expect(places(), atOnce, reason: '$size');
            if (isOff) continue;
            // Only this was sudden. A color still fades.
            for (final look in tester.looksIn(find.byType(StyledAppShell))) {
              expect(look.motion, isNot(StyleMotion.none));
            }
          }
        },
      );
    }

    for (final hasBranches in [false, true]) {
      testWidgets('and another part of the app fades in, '
          '${hasBranches ? 'also with' : 'without'} branches', (tester) async {
        tester.resize(_phone);
        Widget page(int place) => ColoredBox(
          color: place == 0 ? yellow : blue,
          child: const SizedBox.expand(),
        );
        Future<Color> shown() => colorAt(tester, const Offset(200, 200));
        await tester.pumpWidget(view(page: page, hasBranches: hasBranches));
        expect(await shown(), yellow);
        await tester.tap(find.text('Find'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final onItsWay = await shown();
        expect(onItsWay, isNot(yellow));
        expect(onItsWay, isNot(blue));
        await tester.pumpAndSettle();
        expect(await shown(), blue);

        await tester.pumpWidget(
          view(page: page, hasBranches: hasBranches, disableAnimations: true),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Home'));
        await tester.pump();
        await tester.pump();
        expect(await shown(), yellow);
      });
    }

    testWidgets('and a page without a color fades out, too', (tester) async {
      tester.resize(_phone);
      await tester.pumpWidget(
        view(
          hasBranches: true,
          page: (place) => Align(
            alignment: Alignment(0, place - 1),
            child: Container(height: 200, color: blue),
          ),
        ),
      );
      for (final label in ['Find', 'Home']) {
        expectSmooth(
          await film(tester, () => tester.tap(find.text(label))),
          label,
        );
        await tester.pumpAndSettle();
      }
    });

    testWidgets('and destinations come and go', (tester) async {
      tester.resize(_tablet);
      await tester.pumpWidget(view(first: 1));
      final before = rectOf(tester, 'Find').top;
      Widget without() => view(first: 1, destinations: _places.sublist(1));
      await tester.pumpWidget(without());
      tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(0);
      await tester.pump();
      expect(rectOf(tester, 'Find').top, before);
      await tester.pump(const Duration(milliseconds: 60));
      final onItsWay = rectOf(tester, 'Find').top;
      await tester.pumpAndSettle();
      expect(onItsWay, inExclusiveRange(rectOf(tester, 'Find').top, before));
      expect(find.text('Home'), findsNothing);
      await tester.tap(find.text('Help'));
      await tester.pumpAndSettle();
      expect(tester.kept<int>(), 1);
    });

    testWidgets('and one that goes away keeps its name until it is gone', (
      tester,
    ) async {
      for (final size in [_tablet, _desktop]) {
        for (final gone in _places) {
          tester.resize(size);
          final left = [..._places]..remove(gone);
          Widget page(int _) => const SizedBox.expand();
          await tester.pumpWidget(view(page: page));
          // Its button changes once more while it goes away.
          final mouse = await tester.hover(find.text(gone.label));
          await tester.pumpAndSettle();
          await tester.pumpWidget(view(page: page, destinations: left));
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            for (final place in _places) {
              expect(find.text(place.label), findsOneWidget, reason: '$i');
            }
          }
          await tester.pumpAndSettle();
          expect(find.text(gone.label), findsNothing);
          await mouse.removePointer();
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  });
}
