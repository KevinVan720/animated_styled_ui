import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

/// Everything that is around the components of an app.
void main() {
  // In a browser, it is that of the computer otherwise.
  setUp(() {
    final device = TestWidgetsFlutterBinding.instance.platformDispatcher;
    device.platformBrightnessTestValue = Brightness.light;
    addTearDown(device.clearPlatformBrightnessTestValue);
  });

  /// The color of the page that is in front.
  Color? pageColor(WidgetTester tester) => tester
      .widgetList<Part>(find.byType(Part))
      .map((part) => part.look.color)
      .first;

  group('StyledApp', () {
    testWidgets('is an app that needs nothing else', (tester) async {
      await tester.pumpWidget(
        StyledApp(
          debugShowCheckedModeBanner: false,
          home: Builder(
            builder: (context) => Column(
              children: [
                const Text('Home'),
                StyledButton(
                  onPressed: () => Navigator.of(context).pushNamed('/more'),
                  child: const Text('More'),
                ),
                StyledButton(
                  onPressed: () =>
                      showStyledToast(context: context, message: 'Saved'),
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
          routes: {'/more': (context) => const Text('Another page')},
        ),
      );
      expect(pageColor(tester), paper);
      expect(tester.textStyleOf('Home').color, ink);
      expect(tester.textStyleOf('Home').fontSize, 14);
      expect(tester.textStyleOf('Home').decoration, isNot(isNotNull));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOne);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('Another page'), findsOne);
      expect(tester.textStyleOf('Another page').color, ink);
    });

    testWidgets('is there at once', (tester) async {
      await tester.pumpWidget(const StyledApp(home: Text('Home')));
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.getTopLeft(find.text('Home')), Offset.zero);
    });

    testWidgets('is dark if the device is', (tester) async {
      const theme = StyledThemeData(accentColor: blue);
      const dark = StyledThemeData(
        accentColor: yellow,
        pageColor: Color(0xFF101828),
      );
      await tester.pumpWidget(
        const StyledApp(theme: theme, darkTheme: dark, home: Text('Home')),
      );
      expect(pageColor(tester), paper);
      final text = find.text('Home');
      expect(StyledTheme.of(tester.element(text)).accentColor, blue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      // It is on its way there.
      final style = tester.textStyleOf('Home').color!;
      expect(style, isNot(ink));
      expect(style, isNot(const Color(0xFFF2F2F5)));
      await tester.pumpAndSettle();
      expect(pageColor(tester), const Color(0xFF101828));
      expect(tester.textStyleOf('Home').color, const Color(0xFFF2F2F5));
      expect(StyledTheme.of(tester.element(text)).accentColor, yellow);
    });

    testWidgets('can say itself whether it is dark', (tester) async {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          StyledApp(
            key: ValueKey(brightness),
            brightness: brightness,
            home: const Text('Home'),
          ),
        );
        expect(
          tester.textStyleOf('Home').color!.computeLuminance(),
          brightness == Brightness.dark ? greaterThan(0.8) : lessThan(0.1),
        );
      }
    });

    testWidgets('has texts that fit any color of its pages', (tester) async {
      for (final color in [yellow, blue, ink, paper]) {
        await tester.pumpWidget(
          StyledApp(
            key: ValueKey(color),
            theme: StyledThemeData(pageColor: color),
            home: const Text('Home'),
          ),
        );
        expect(
          contrast(tester.textStyleOf('Home').color!, color),
          greaterThan(4.5),
          reason: '$color',
        );
      }
    });

    testWidgets('works with a router', (tester) async {
      final router = _Router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        StyledApp.router(
          theme: const StyledThemeData(accentColor: blue),
          routerDelegate: router,
          routeInformationParser: _Parser(),
        ),
      );
      expect(find.text('Home'), findsOne);
      router.open('More');
      await tester.pumpAndSettle();
      expect(find.text('More'), findsOne);
      expect(
        StyledTheme.of(tester.element(find.text('More'))).accentColor,
        blue,
      );
      // The same page with something else on it.
      router.open('Even more');
      await tester.pump();
      expect(find.text('Even more'), findsOne);
      expect(tester.hasRunningAnimations, isFalse);
      router.open(null);
      await tester.pumpAndSettle();
      expect(find.text('Even more'), findsNothing);
    });

    testWidgets('has words for more than English', (tester) async {
      await tester.pumpWidget(
        StyledApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          home: Builder(
            builder: (context) => Text('${Directionality.of(context)}'),
          ),
        ),
      );
      expect(find.text('${TextDirection.rtl}'), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps what is on its pages when it changes', (tester) async {
      Widget app({StyledThemeData? theme, TransitionBuilder? builder}) =>
          StyledApp(
            theme: theme,
            builder: builder,
            home: const Center(child: StyledTextField(semanticLabel: 'Name')),
          );
      await tester.pumpWidget(app());
      await tester.enterText(find.byType(EditableText), 'Ada');
      await tester.pumpWidget(
        app(theme: const StyledThemeData(cornerRadius: 20)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ada'), findsOne);
    });

    for (final direction in TextDirection.values) {
      testWidgets('leaves its pages where they are when it changes, '
          '${direction.name}', (tester) async {
        Widget app(StyledThemeData theme, [Brightness? brightness]) =>
            StyledApp(
              theme: theme,
              brightness: brightness ?? Brightness.light,
              localizationsDelegates: [
                _Texts(direction),
                DefaultRawWidgetsLocalizations.delegate,
              ],
              home: const StyledScaffold(body: Center(child: Text('Home'))),
            );
        const plain = StyledThemeData();
        await tester.pumpWidget(app(plain));
        await tester.pumpAndSettle();
        final home = find.text('Home');
        expect(Directionality.of(tester.element(home)), direction);
        final place = tester.getCenter(home);
        for (final next in [
          app(plain, Brightness.dark),
          app(const StyledThemeData(textStyle: TextStyle(fontSize: 18))),
          app(
            const StyledThemeData(
              page: Style(color: yellow, textStyle: TextStyle(fontSize: 18)),
            ),
          ),
          app(plain),
        ]) {
          await tester.pumpWidget(next);
          for (var frame = 0; frame < 30; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(
              tester.getCenter(home),
              offsetMoreOrLessEquals(place, epsilon: 1),
            );
          }
          await tester.pumpAndSettle();
        }
      });
    }
  });

  testWidgets('A StyledHost is enough in any other app', (tester) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: ink,
        builder: (context, child) => StyledHost(
          theme: const StyledThemeData(
            accentColor: blue,
            textStyle: TextStyle(fontSize: 17),
          ),
          child: child!,
        ),
        pageRouteBuilder: <T>(settings, builder) =>
            StyledPageRoute<T>(settings: settings, builder: builder),
        home: StyledButton(onPressed: () {}, child: const Text('Save')),
      ),
    );
    expect(tester.lookIn(find.byType(StyledButton)).color, blue);
    expect(tester.textStyleOf('Save').fontSize, 17);
  });

  group('A new page', () {
    Future<NavigatorState> open(
      WidgetTester tester, {
      StyledThemeData? theme,
      TextDirection direction = TextDirection.ltr,
      bool settle = true,
    }) async {
      await tester.pumpWidget(
        StyledApp(
          theme: theme,
          builder: (context, child) =>
              Directionality(textDirection: direction, child: child!),
          home: const Center(child: Text('Home')),
        ),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator))
        ..push(
          StyledPageRoute<void>(
            builder: (context) => const Center(child: Text('Settings')),
          ),
        );
      await tester.pump();
      if (settle) await tester.pumpAndSettle();
      return navigator;
    }

    Finder part(String text) =>
        find.ancestor(of: find.text(text), matching: find.byType(Part)).first;

    testWidgets('comes from the side where a text ends', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(const SizedBox());
        await open(tester, direction: direction, settle: false);
        await tester.pump(const Duration(milliseconds: 40));
        final onItsWay = tester.getCenter(find.text('Settings')).dx - 400;
        expect(
          onItsWay,
          direction == TextDirection.ltr
              ? inExclusiveRange(1, 24)
              : inExclusiveRange(-24, -1),
        );
        await tester.pumpAndSettle();
        expect(tester.getCenter(find.text('Settings')).dx, 400);
        // The other one is still there, but nobody can see it.
        expect(find.text('Home'), findsNothing);
        expect(find.text('Home', skipOffstage: false), findsOne);
      }
    });

    testWidgets('closes from where it is, and at once', (tester) async {
      double placeOf(String text) => tester.getCenter(find.text(text)).dx;
      for (final time in [48, 160, 400, 600]) {
        await tester.pumpWidget(const SizedBox());
        final navigator = await open(
          tester,
          settle: false,
          theme: const StyledThemeData(
            page: Style(
              motion: StyleMotion.spring(duration: Duration(milliseconds: 400)),
              hidden: Style(offset: Offset(400, 0)),
            ),
          ),
        );
        await tester.pump(Duration(milliseconds: time));
        final start = placeOf('Settings');
        navigator.pop();
        await tester.pump();
        expect(placeOf('Settings'), moreOrLessEquals(start, epsilon: 0.1));
        final way = [start];
        while (find.text('Settings').evaluate().isNotEmpty) {
          way.add(placeOf('Settings'));
          await tester.pump(const Duration(milliseconds: 16));
        }
        for (var i = 1; i < way.length; i++) {
          expect(
            way[i] - way[i - 1],
            inInclusiveRange(-0.1, 160),
            reason: '$way',
          );
        }
        // Even if it was almost all there, nobody has to wait for that.
        expect(way[4], greaterThan(start + (800 - start) / 10), reason: '$way');
        expect(way.last, greaterThan(790));
      }
    });

    testWidgets('covers the one before it', (tester) async {
      await open(tester, theme: const StyledThemeData(pageColor: yellow));
      expect(tester.widget<Part>(part('Settings')).look.color, yellow);
      expect(tester.getSize(part('Settings')), const Size(800, 600));
    });

    testWidgets('opens as the theme says', (tester) async {
      await open(
        tester,
        settle: false,
        theme: const StyledThemeData(
          page: Style(
            motion: StyleMotion.curve(Duration(seconds: 1), Curves.linear),
            hidden: Style(offset: Offset(0, 100)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getCenter(find.text('Settings')).dy, closeTo(350, 1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getCenter(find.text('Settings')).dy, 300);
    });

    testWidgets(
      'can be closed with a finger on an iPhone',
      (tester) async {
        await open(tester);
        final finger = await tester.startGesture(const Offset(4, 300));
        for (var i = 0; i < 10; i++) {
          await finger.moveBy(const Offset(50, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        final onItsWay = tester.getCenter(find.text('Settings')).dx;
        await finger.up();
        await tester.pumpAndSettle();
        final isIPhone = defaultTargetPlatform == TargetPlatform.iOS;
        expect(onItsWay, isIPhone ? greaterThan(600) : 400);
        expect(find.text('Settings'), isIPhone ? findsNothing : findsOne);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets('only fades for somebody who wants less motion', (
      tester,
    ) async {
      tester.wantLessMotion();
      await open(tester, settle: false);
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getCenter(find.text('Settings')).dx, 400);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
    });
  });
}

class _Parser extends RouteInformationParser<Object> {
  @override
  Future<Object> parseRouteInformation(RouteInformation _) =>
      SynchronousFuture('');
}

class _Router extends RouterDelegate<Object>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Object> {
  String? _more;

  void open(String? more) {
    _more = more;
    notifyListeners();
  }

  @override
  final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Future<void> setNewRoutePath(Object configuration) => SynchronousFuture(null);

  @override
  Widget build(BuildContext context) => Navigator(
    key: navigatorKey,
    pages: [
      const StyledPage<void>(key: ValueKey('home'), child: Text('Home')),
      if (_more case final more?)
        StyledPage<void>(key: const ValueKey('more'), child: Text(more)),
    ],
    onDidRemovePage: (page) {
      if (page.key == const ValueKey('more')) _more = null;
    },
  );
}

/// The texts of a language that is read in this [direction].
class _Texts extends LocalizationsDelegate<WidgetsLocalizations> {
  const _Texts(this.direction);

  final TextDirection direction;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<WidgetsLocalizations> load(Locale locale) =>
      SynchronousFuture(_InOneDirection(direction));

  @override
  bool shouldReload(_Texts old) => old.direction != direction;
}

class _InOneDirection extends DefaultWidgetsLocalizations {
  const _InOneDirection(this.textDirection);

  @override
  final TextDirection textDirection;
}
