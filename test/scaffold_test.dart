import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/page_foot.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

/// A list that is higher than the window, and goes on behind the system's bar.
Widget _rows({int count = 40}) => ListView.builder(
  itemCount: count,
  itemBuilder: (context, index) =>
      SizedBox(height: 50, child: Text('Row $index')),
);

const _bar = StyledAppBar(title: 'Notes');

final Widget _button = StyledButton.floating(
  onPressed: () {},
  semanticLabel: 'Write',
  icon: const Icon(IconData(0x2b)),
);

/// A phone with a notch, and with a bar of the system at the bottom.
void _usePhone(WidgetTester tester, {double keyboard = 0}) {
  tester
    ..resize(const Size(400, 800))
    ..view.padding = FakeViewPadding(top: 40, bottom: keyboard > 0 ? 0 : 30)
    ..view.viewInsets = FakeViewPadding(bottom: keyboard);
}

void main() {
  final page = find.byType(StyledScaffold);
  final list = find.byType(ListView);
  final button = find.byType(StyledButton);

  /// The boxes that have a color or a pattern of a page.
  Iterable<StyledContainer> painted(WidgetTester tester) =>
      tester.widgetList<StyledContainer>(
        find.byWidgetPredicate(
          (widget) =>
              widget is StyledContainer &&
              (widget.style.color ?? widget.style.gradient) != null,
        ),
      );

  Rect rectOf(WidgetTester tester, String text) =>
      tester.getRect(find.text(text));

  /// Scrolls down, and says where the list ends.
  Future<double> endOf(WidgetTester tester) async {
    await tester.drag(list, const Offset(0, -3000));
    await tester.pumpAndSettle();
    return rectOf(tester, 'Row 39').top + 50;
  }

  testWidgets('It has a bar, a body, and something below that', (tester) async {
    await tester.pumpWidget(
      app(
        isCentered: false,
        StyledScaffold(
          appBar: _bar,
          body: _rows(),
          footer: const SizedBox(height: 60, child: Text('Below')),
        ),
      ),
    );
    expect(tester.getRect(find.byWidget(_bar)).bottom, 56);
    expect(tester.getRect(list), const Rect.fromLTRB(0, 56, 800, 540));
    expect(rectOf(tester, 'Below').top, 540);
  });

  testWidgets('Its body fills the page', (tester) async {
    await tester.pumpWidget(
      app(
        isCentered: false,
        const StyledScaffold(body: Center(child: Text('Nothing here'))),
      ),
    );
    expect(tester.getCenter(find.text('Nothing here')), const Offset(400, 300));
  });

  testWidgets('Its bar and its footer are only as high as they have to be', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        isCentered: false,
        StyledScaffold(
          appBar: const Center(child: SizedBox(height: 50)),
          body: _rows(),
          footer: const Align(child: SizedBox(height: 70)),
        ),
      ),
    );
    expect(tester.getRect(list), const Rect.fromLTRB(0, 50, 800, 530));
  });

  testWidgets('Its footer is never higher than the page', (tester) async {
    await tester.pumpWidget(
      app(
        isCentered: false,
        StyledScaffold(
          body: _rows(),
          footer: const SingleChildScrollView(child: SizedBox(height: 900)),
        ),
      ),
    );
    final footer = find.byType(SingleChildScrollView);
    expect(tester.getSize(footer).height, 600);
  });

  group('Nothing is behind the notch,', () {
    testWidgets('and a list ends above the bar of the system', (tester) async {
      _usePhone(tester);
      await tester.pumpWidget(app(StyledScaffold(body: _rows())));
      expect(tester.getRect(list), const Rect.fromLTRB(0, 40, 400, 800));
      expect(await endOf(tester), 770);
    });

    testWidgets('nor behind the bar at the bottom', (tester) async {
      _usePhone(tester);
      late EdgeInsets inFooter, inBody;
      await tester.pumpWidget(
        app(
          StyledScaffold(
            appBar: _bar,
            body: Builder(
              builder: (context) {
                inBody = MediaQuery.paddingOf(context);
                return const Text('Body');
              },
            ),
            footer: Builder(
              builder: (context) {
                inFooter = MediaQuery.paddingOf(context);
                return const SizedBox(height: 60, child: Text('Below'));
              },
            ),
          ),
        ),
      );
      expect(rectOf(tester, 'Body').top, 96);
      expect(rectOf(tester, 'Below').top, 800 - 30 - 60);
      // Nobody has to do that again.
      expect((inBody, inFooter), (EdgeInsets.zero, EdgeInsets.zero));
    });

    testWidgets('also after a navigation bar has gone', (tester) async {
      _usePhone(tester);
      Future<Rect> show({required bool hasBar}) async {
        await tester.pumpWidget(
          app(
            StyledScaffold(
              body: const Text('Body'),
              footer: hasBar
                  ? StyledNavigationBar(
                      destinations: const [
                        StyledDestination(label: 'A', icon: Text('a')),
                        StyledDestination(label: 'B', icon: Text('b')),
                      ],
                      selectedIndex: 0,
                      onDestinationSelected: (_) {},
                    )
                  : const SizedBox(height: 60, child: Text('Below')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return hasBar
            ? tester.getRect(find.byType(StyledNavigationBar))
            : rectOf(tester, 'Below');
      }

      // Its color goes on behind the bar of the system.
      expect((await show(hasBar: true)).bottom, 800);
      expect((await show(hasBar: false)).bottom, 800 - 30);
      expect((await show(hasBar: true)).bottom, 800);
    });

    testWidgets('also on a phone that lies on its side', (tester) async {
      tester
        ..resize(const Size(800, 400))
        ..view.padding = const FakeViewPadding(left: 40, right: 40, bottom: 20);
      await tester.pumpWidget(
        app(
          StyledScaffold(
            appBar: _bar,
            body: const Align(
              alignment: Alignment.centerRight,
              child: Text('Body'),
            ),
            footer: const Text('Below'),
            floatingButton: _button,
          ),
        ),
      );
      expect(rectOf(tester, 'Notes').left, 40 + 16);
      expect(rectOf(tester, 'Body').right, 760);
      expect(rectOf(tester, 'Below').left, 40);
      expect(tester.getRect(button).right, 760 - 16);
    });
  });

  group('While the keyboard is open,', () {
    testWidgets('everything is above it', (tester) async {
      _usePhone(tester, keyboard: 300);
      late double inBody;
      await tester.pumpWidget(
        app(
          StyledScaffold(
            appBar: _bar,
            body: Builder(
              builder: (context) {
                inBody = MediaQuery.viewInsetsOf(context).bottom;
                return _rows();
              },
            ),
            footer: const SizedBox(height: 60, child: Text('Below')),
            floatingButton: _button,
          ),
        ),
      );
      expect(rectOf(tester, 'Below').top, 800 - 300 - 60);
      expect(tester.getRect(list).bottom, 440);
      expect(tester.getRect(button).bottom, 440 - 16);
      expect(inBody, 0);
    });

    testWidgets('it covers a navigation bar', (tester) async {
      _usePhone(tester);
      final view = app(
        StyledScaffold(
          body: _rows(),
          footer: StyledNavigationBar(
            destinations: const [
              StyledDestination(label: 'Home', icon: Text('1')),
              StyledDestination(label: 'Search', icon: Text('2')),
            ],
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
          floatingButton: _button,
        ),
      );
      await tester.pumpWidget(view);
      final bar = find.byType(StyledNavigationBar);
      final before = tester.getRect(bar);
      // Its color goes down to the edge, and what is in it doesn't.
      expect(before.bottom, 800);
      expect(rectOf(tester, 'Home').bottom, lessThan(770));
      expect(tester.getRect(list).bottom, before.top);
      _usePhone(tester, keyboard: 300);
      await tester.pumpWidget(view);
      await tester.pumpAndSettle();
      expect(tester.getRect(list).bottom, 500);
      expect(tester.getRect(button).bottom, 500 - 16);
      expect(find.text('Home').hitTestable(), findsNothing);
      // Some keyboards let the page shine through.
      expect(find.byType(PageFoot), paintsNothing);
    });

    testWidgets('a field with the focus is still there', (tester) async {
      _usePhone(tester);
      final view = app(
        StyledScaffold(
          appBar: _bar,
          body: ListView(
            children: const [
              SizedBox(height: 500),
              StyledTextField(hintText: 'Name'),
              SizedBox(height: 600),
            ],
          ),
          footer: const SizedBox(height: 60, child: Text('Below')),
        ),
      );
      await tester.pumpWidget(view);
      final field = find.byType(StyledTextField);
      await tester.tap(field);
      await tester.pump();
      _usePhone(tester, keyboard: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(field).bottom, lessThanOrEqualTo(440));
      expect(tester.getRect(field).top, greaterThan(96));
    });
  });

  group('The button in front of it', () {
    testWidgets('is at the end, and a list goes on above it', (tester) async {
      _usePhone(tester);
      await tester.pumpWidget(
        app(StyledScaffold(body: _rows(), floatingButton: _button)),
      );
      await tester.pumpAndSettle();
      final box = tester.getRect(button);
      expect(box.right, 400 - 16);
      expect(box.bottom, 800 - 30 - 16);
      expect(await endOf(tester), moreOrLessEquals(box.top - 16));
    });

    testWidgets('is on the left where people read to the left', (tester) async {
      await tester.pumpWidget(
        app(
          direction: TextDirection.rtl,
          StyledScaffold(body: _rows(), floatingButton: _button),
        ),
      );
      expect(tester.getRect(button).left, 16);
    });

    testWidgets('can come and go', (tester) async {
      Widget view({bool hasButton = true, Widget? footer}) => app(
        StyledScaffold(
          body: _rows(),
          floatingButton: hasButton ? _button : null,
          footer: footer,
        ),
      );
      await tester.pumpWidget(view(hasButton: false));
      expect(button, findsNothing);
      await tester.pumpWidget(view());
      await tester.pump(const Duration(milliseconds: 60));
      // It gets larger, and it is on its way in.
      final onItsWay = tester.getRect(button).width;
      await tester.pumpAndSettle();
      final width = tester.getRect(button).width;
      expect(onItsWay, inExclusiveRange(width / 2, width));
      expect(tester.getRect(button).bottom, 600 - 16);

      // It goes up when something comes below it.
      await tester.pumpWidget(
        view(footer: const SizedBox(height: 60, child: Text('Below'))),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester.getRect(button).bottom,
        inExclusiveRange(540 - 16, 600 - 16),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(button).bottom, 540 - 16);

      await tester.pumpWidget(view(hasButton: false));
      await tester.pump(const Duration(milliseconds: 60));
      expect(button, findsOne);
      expect(button.hitTestable(), findsNothing);
      expect(tester.getRect(list).bottom, inExclusiveRange(540, 600));
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      expect(tester.getRect(list).bottom, 600);
    });
  });

  group('A message stays above', () {
    Future<double> bottomOf(WidgetTester tester, Widget view) async {
      await tester.pumpWidget(view);
      showStyledToast(
        context: tester.element(list),
        message: 'Saved',
        duration: null,
      );
      await tester.pumpAndSettle();
      return tester
          .getRect(
            find.ancestor(
              of: find.text('Saved'),
              matching: find.byType(Dismissible),
            ),
          )
          .bottom;
    }

    testWidgets('its footer', (tester) async {
      _usePhone(tester);
      final view = app(
        StyledScaffold(
          body: _rows(),
          footer: const SizedBox(height: 60, child: Text('Below')),
        ),
      );
      expect(await bottomOf(tester, view), 800 - 30 - 60 - 12);
    });

    testWidgets('its button', (tester) async {
      _usePhone(tester);
      final bottom = await bottomOf(
        tester,
        app(StyledScaffold(body: _rows(), floatingButton: _button)),
      );
      expect(bottom, tester.getRect(button).top - 12);
    });

    testWidgets('but not above a button that is beside it', (tester) async {
      tester.resize(const Size(1200, 800));
      final bottom = await bottomOf(
        tester,
        app(StyledScaffold(body: _rows(), floatingButton: _button)),
      );
      expect(bottom, 800 - 12);
    });
  });

  group('Its look', () {
    const sunset = LinearGradient(colors: [yellow, red]);

    testWidgets('is there without any design system', (tester) async {
      await tester.pumpWidget(
        WidgetsApp(
          color: blue,
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: const StyledScaffold(body: Text('Body')),
        ),
      );
      expect(painted(tester).single.style.color, paper);
      final text = tester.textStyleOf('Body');
      expect(text.color, ink);
      expect(text.decoration, isNot(TextDecoration.underline));
    });

    testWidgets('is not painted again in a StyledApp', (tester) async {
      Widget view(Widget page) => StyledApp(
        theme: const StyledThemeData(
          page: Style(
            gradient: sunset,
            textStyle: TextStyle(fontSize: 20, letterSpacing: 2),
          ),
        ),
        home: page,
      );
      await tester.pumpWidget(view(const Text('Body')));
      final before = painted(tester).length;
      await tester.pumpWidget(view(const StyledScaffold(body: Text('Body'))));
      expect(painted(tester), hasLength(before));
      final text = tester.textStyleOf('Body');
      expect((text.fontSize, text.letterSpacing), (20, 2));
    });

    testWidgets(
      'fills a page that has opened, and is not painted again there',
      (tester) async {
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          StyledApp(navigatorKey: navigator, home: const Text('Home')),
        );
        Future<int> open(Widget page) async {
          navigator.currentState!
              .push(StyledPageRoute<void>(builder: (context) => page))
              .ignore();
          await tester.pumpAndSettle();
          return painted(tester).length;
        }

        final before = await open(const Text('Body'));
        navigator.currentState!.pop();
        await tester.pumpAndSettle();
        expect(await open(const StyledScaffold(body: Text('Body'))), before);
        expect(
          tester.getSize(find.byType(StyledScaffold)),
          const Size(800, 600),
        );
      },
    );

    testWidgets('can be that of this page only', (tester) async {
      await tester.pumpWidget(
        const StyledApp(
          home: StyledScaffold(
            style: Style(color: blue),
            appBar: _bar,
            body: Text('Body'),
          ),
        ),
      );
      final box = find.ancestor(
        of: find.text('Body'),
        matching: find.byWidgetPredicate(
          (widget) => widget is StyledContainer && widget.style.color == blue,
        ),
      );
      expect(tester.getSize(box), const Size(800, 600));
      for (final text in ['Body', 'Notes']) {
        expect(
          contrast(tester.textStyleOf(text).color!, blue),
          greaterThan(4.5),
        );
      }
    });

    testWidgets('is that of the theme around it', (tester) async {
      await tester.pumpWidget(
        const StyledApp(
          home: StyledTheme(
            data: StyledThemeData(pageColor: Color(0xFF1B1B1F)),
            child: StyledScaffold(body: Text('Body')),
          ),
        ),
      );
      expect(
        painted(tester).map((box) => box.style.color),
        contains(isSameColorAs(ink)),
      );
      expect(
        contrast(tester.textStyleOf('Body').color!, ink),
        greaterThan(4.5),
      );
    });

    testWidgets('moves to a new one', (tester) async {
      Widget view(Color color) => filmed(
        app(
          isCentered: false,
          StyledScaffold(
            style: Style(color: color),
            body: const Text('Body'),
          ),
        ),
      );
      Future<Color> shown() => colorAt(tester, const Offset(700, 500));
      await tester.pumpWidget(view(yellow));
      expect(await shown(), isSameColorAs(yellow));
      await tester.pumpWidget(view(blue));
      await tester.pump(const Duration(milliseconds: 60));
      final onItsWay = await shown();
      expect(onItsWay, isNot(isSameColorAs(yellow)));
      expect(onItsWay, isNot(isSameColorAs(blue)));
      await tester.pumpAndSettle();
      expect(await shown(), isSameColorAs(blue));
    });
  });

  group('In a sheet, it', () {
    Future<void> open(WidgetTester tester, Widget page) async {
      _usePhone(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        StyledApp(navigatorKey: navigator, home: const Text('First')),
      );
      showStyledBottomSheet<void>(
        context: navigator.currentContext!,
        isScrollable: false,
        builder: (context) => page,
      ).ignore();
      await tester.pumpAndSettle();
    }

    testWidgets('has its color, and only the height that it needs', (
      tester,
    ) async {
      await open(
        tester,
        const StyledScaffold(
          appBar: StyledAppBar(title: 'Filter'),
          body: SizedBox(height: 100, child: Text('Body')),
          footer: SizedBox(height: 60, child: Text('Below')),
        ),
      );
      expect(tester.getSize(page).height, 56 + 100 + 60);
      expect(
        tester.lookIn(page).color,
        null,
        reason: 'The sheet has its color already.',
      );
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(page, findsNothing);
    });

    testWidgets('can have a long list', (tester) async {
      await open(
        tester,
        StyledScaffold(
          appBar: const StyledAppBar(title: 'Filter'),
          body: _rows(),
        ),
      );
      expect(tester.takeException(), null);
      expect(tester.getSize(page).height, greaterThan(400));
      expect(tester.getRect(list).top, tester.getRect(page).top + 56);
    });
  });

  testWidgets('Nothing moves if an app has no size at first', (tester) async {
    for (final isLarge in [false, true]) {
      tester.resize(Size.zero);
      await tester.pumpWidget(
        app(
          key: ValueKey(isLarge),
          isCentered: false,
          StyledScaffold(
            appBar: StyledAppBar(title: 'Notes', isLarge: isLarge),
            body: _rows(),
            footer: const Text('Below'),
            floatingButton: _button,
          ),
        ),
      );
      List<Rect> places() => [
        tester.getRect(find.byType(StyledAppBar)),
        for (final text in ['Notes', 'Row 0', 'Below']) rectOf(tester, text),
        tester.getRect(button),
      ];
      _usePhone(tester);
      await tester.pump();
      final first = places();
      await tester.pumpAndSettle();
      expect(first, places());
    }
  });

  testWidgets('What comes and goes makes its space, and the body stays', (
    tester,
  ) async {
    Widget view({Widget? appBar, Widget? footer}) => app(
      StyledScaffold(
        appBar: appBar,
        body: Keeper(0, builder: (value, _) => Text('Body $value')),
        footer: footer,
      ),
    );
    await tester.pumpWidget(view());
    tester.state<KeeperState<int>>(find.byType(Keeper<int>)).set(1);
    await tester.pumpWidget(
      view(appBar: _bar, footer: const SizedBox(height: 60)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    expect(rectOf(tester, 'Body 1').top, inExclusiveRange(0, 56));
    await tester.pumpAndSettle();
    expect(rectOf(tester, 'Body 1').top, 56);
    await tester.pumpWidget(view());
    await tester.pump(const Duration(milliseconds: 60));
    expect(rectOf(tester, 'Body 1').top, inExclusiveRange(0, 56));
    await tester.pumpAndSettle();
    expect(rectOf(tester, 'Body 1').top, 0);
    expect(find.byWidget(_bar), findsNothing);
  });

  for (final isLarge in [false, true]) {
    testWidgets(
      'A tap on the status bar scrolls up, ${isLarge ? 'also below' : 'without'}'
      ' a large title',
      (tester) async {
        _usePhone(tester);
        await tester.pumpWidget(
          app(
            StyledScaffold(
              appBar: StyledAppBar(title: 'Notes', isLarge: isLarge),
              body: _rows(),
            ),
          ),
        );
        final top = rectOf(tester, 'Row 0').top;
        await tester.drag(list, const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(find.text('Row 0'), findsNothing);
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.statusBar.name,
          SystemChannels.statusBar.codec.encodeMethodCall(
            const MethodCall('handleScrollToTop'),
          ),
          (_) {},
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Row 0').hitTestable(), findsNothing);
        await tester.pumpAndSettle();
        expect(rectOf(tester, 'Row 0').top, top);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets('The icons of the system are readable on it', (tester) async {
    for (final (color, style) in [
      (blue, SystemUiOverlayStyle.light),
      (yellow, SystemUiOverlayStyle.dark),
    ]) {
      await tester.pumpWidget(
        app(
          StyledScaffold(
            style: Style(color: color),
            body: const Text('Body'),
          ),
        ),
      );
      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.descendant(
          of: page,
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ),
      );
      expect(region.value, style);
    }
  });
}
