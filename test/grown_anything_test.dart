@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

/// Somebody and the app do anything at any moment, while everything grows out of
/// what somebody has pressed. Nothing goes wrong, and in the end nothing is left
/// of it.
///
/// More of it: `flutter test --dart-define=seeds=100 test/grown_anything_test.dart`
void main() {
  const seeds = int.fromEnvironment('seeds', defaultValue: 4);
  const window = Size(400, 700);
  final popups = find.byType(GrowingPopup);

  for (var seed = 0; seed < seeds; seed++) {
    testWidgets('Anything can happen, $seed', (tester) async {
      final random = Random(seed), all = _App(random), log = all.log;
      addTearDown(all.dispose);
      tester.resize(window);
      final semantics = seed.isEven ? tester.ensureSemantics() : null;
      await tester.pumpWidget(pictured(all.app));
      await tester.pumpAndSettle();
      final before = await exactPicture(tester);
      final navigator = all.navigator.currentState!;

      void check() {
        if (tester.takeException() case final error?) {
          fail('$error\n${log.join('\n')}');
        }
      }

      Future<void> frames(int count) async {
        for (var i = 0; i < count; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          check();
        }
      }

      Future<void> press() async {
        final buttons = [
          for (final button
              in find.byType(ButtonFrame).hitTestable().evaluate())
            button.renderObject! as RenderBox,
        ];
        if (buttons.isEmpty) return;
        final button = buttons[random.nextInt(buttons.length)];
        final place = button.localToGlobal(button.size.center(Offset.zero));
        if (!(Offset.zero & tester.view.physicalSize).contains(place)) return;
        log.add('  at $place');
        await tester.tapAt(place);
      }

      final others = <String, Future<void> Function()>{
        'pop': () async {
          if (navigator.canPop()) navigator.pop();
        },
        'go to the first page': () async =>
            navigator.popUntil((route) => route.isFirst),
        'remove the last page': () async {
          Route<Object?>? last;
          navigator.popUntil((route) {
            last = route;
            return true;
          });
          if (last case final route? when !route.isFirst) {
            navigator.removeRoute(route);
          }
        },
        'pop on the side': () async {
          final side = all.side.currentState;
          if (side != null && side.canPop()) side.pop();
        },
        'go back': () async {
          // Flutter itself can't do that before it has built the page.
          await frames(1);
          await tester.binding.handlePopRoute();
        },
        'press a key': () async {
          await frames(1);
          const keys = [
            LogicalKeyboardKey.escape,
            LogicalKeyboardKey.enter,
            LogicalKeyboardKey.tab,
            LogicalKeyboardKey.space,
            LogicalKeyboardKey.arrowDown,
          ];
          await tester.sendKeyEvent(keys[random.nextInt(keys.length)]);
        },
        'tap beside it': () => tester.tapAt(const Offset(5, 5)),
        'pull': () async {
          final start = Offset(
            random.nextDouble() * 300,
            random.nextDouble() * 400,
          );
          final finger = await tester.startGesture(start);
          for (var i = 0; i < 6; i++) {
            await finger.moveBy(
              random.nextBool() ? const Offset(0, 30) : const Offset(30, 0),
            );
            await frames(1);
          }
          await finger.up();
        },
        'show the keyboard': () async =>
            tester.view.viewInsets = random.nextBool()
            ? const FakeViewPadding(bottom: 250)
            : FakeViewPadding.zero,
        'change the window': () async => tester.view.physicalSize = Size(
          300.0 + random.nextInt(600),
          400.0 + random.nextInt(500),
        ),
        'change the cards': () async => all.changeCards(),
        'change the tab': () async => all.change(() => all.tab = 1 - all.tab),
        'change the look': () async => all.changeLook(),
        'reload the code': () async {
          tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);
          for (final view in tester.binding.renderViews) {
            view.reassemble();
          }
          await frames(1);
        },
      };

      for (var i = 0; i < 60; i++) {
        final other = others.entries.elementAt(random.nextInt(others.length));
        final (name, act) = random.nextInt(5) < 2
            ? ('press', press)
            : (other.key, other.value);
        log.add('$i $name');
        await act();
        check();
        await frames(const [0, 1, 3, 8, 20, 60][random.nextInt(6)]);
      }

      log.add('end');
      all.reset();
      tester.view
        ..viewInsets = FakeViewPadding.zero
        ..physicalSize = window;
      navigator.popUntil((route) => route.isFirst);
      all.side.currentState!.popUntil((route) => route.isFirst);
      await frames(200);
      // A menu can still be open, and another one that it has opened.
      for (var i = 0; i < 3; i++) {
        await tester.tapAt(const Offset(398, 698));
        await frames(60);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      for (final list in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        if (list.position.pixels != 0) list.position.jumpTo(0);
      }
      await frames(100);
      // Another page can be the first one on the side now.
      expect(
        popups.evaluate().length,
        find
            .descendant(of: find.byKey(all.side), matching: popups)
            .evaluate()
            .length,
        reason: log.join('\n'),
      );
      expect(
        (await exactPicture(tester)).differencesTo(before),
        0,
        reason: log.join('\n'),
      );
      semantics?.dispose();
    });
  }
}

/// An app with cards on two tabs, and another navigator below them.
class _App extends ChangeNotifier {
  _App(this._random);

  final Random _random;
  final log = <String>[];
  final navigator = GlobalKey<NavigatorState>();
  final side = GlobalKey<NavigatorState>();

  static const _allCards = [0, 1, 2, 3, 4, 5];
  List<int> _cards = _allCards;
  int tab = 0;
  bool _isDark = false, _hasLess = false, _isOff = false, _isNew = false;
  double _textScale = 1;
  TextDirection _direction = TextDirection.ltr;

  void change(VoidCallback change) {
    change();
    notifyListeners();
  }

  void changeCards() => change(() {
    _cards = [...(_random.nextBool() ? _cards : _allCards)]..shuffle(_random);
    if (_cards.isNotEmpty && _random.nextBool()) _cards.removeLast();
  });

  void changeLook() => change(
    () => switch (_random.nextInt(6)) {
      0 => _isDark = !_isDark,
      1 => _textScale = const [1.0, 1.5, 0.8][_random.nextInt(3)],
      2 => _direction = TextDirection.values[_random.nextInt(2)],
      3 => _hasLess = !_hasLess,
      4 => _isOff = !_isOff,
      _ => _isNew = !_isNew,
    },
  );

  void reset() => change(() {
    _cards = _allCards;
    tab = 0;
    _isDark = _hasLess = _isOff = _isNew = false;
    _textScale = 1;
    _direction = TextDirection.ltr;
  });

  /// Opens anything.
  void _open(BuildContext context) {
    void openNext(Object? answer) {
      if (answer == 1 && context.mounted) _open(context);
    }

    const actions = [
      StyledAlertAction(label: 'No', value: 0),
      StyledAlertAction(label: 'Yes', value: 1),
    ];
    final opens = <String, Future<void> Function()>{
      'a dialog': () => showStyledDialog(
        context: context,
        title: 'Dialog',
        builder: _content,
      ),
      'an alert': () => showStyledAlert<int>(
        context: context,
        title: 'Alert',
        actions: actions,
      ).then(openNext),
      'a sheet': () => showStyledBottomSheet(
        context: context,
        title: 'Sheet',
        heightFractions: _random.nextBool() ? const [0.4, 1] : null,
        builder: _content,
      ),
      'a side sheet': () => showStyledSideSheet(
        context: context,
        title: 'Side',
        isAtEnd: _random.nextBool(),
        builder: _content,
      ),
      'an action sheet': () => showStyledActionSheet<int>(
        context: context,
        title: 'Actions',
        actions: actions,
      ).then(openNext),
      'a palette': () => showStyledCommandPalette(
        context: context,
        commands: [
          for (final label in const ['Rename', 'Move', 'Copy'])
            StyledCommand(label: label, onPressed: () => openNext(1)),
        ],
      ),
      'a page': () => Navigator.push(context, _page()),
      'a page in front': () =>
          Navigator.of(context, rootNavigator: true).push(_page()),
    };
    final MapEntry(key: name, value: open) = opens.entries.elementAt(
      _random.nextInt(opens.length),
    );
    log.add('  opens $name');
    open().ignore();
  }

  Route<void> _page() => StyledPageRoute(
    morphs: _random.nextInt(4) > 0,
    fullscreenDialog: _random.nextInt(4) == 0,
    maintainState: _random.nextInt(4) > 0,
    builder: (context) => SafeArea(child: _content(context)),
  );

  Widget _content(BuildContext context) {
    void press(String name, VoidCallback act) {
      log.add('  $name');
      // Flutter can also remove a page that is below another one that closes.
      // Then it is still there for a moment, but it can't do anything any more.
      if (ModalRoute.of(context)!.isCurrent) act();
    }

    return SingleChildScrollView(
      primary: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          StyledButton(
            onPressed: () => _open(context),
            child: const Text('More'),
          ),
          StyledButton.secondary(
            onPressed: () => press('close and open', () {
              if (Navigator.canPop(context)) Navigator.pop(context);
              _open(navigator.currentContext!);
            }),
            child: const Text('Instead'),
          ),
          StyledButton.secondary(
            onPressed: () => press(
              'replace',
              () => Navigator.pushReplacement(context, _page()).ignore(),
            ),
            child: const Text('Replace'),
          ),
          const StyledTextField(semanticLabel: 'Name'),
          _menu(context),
          StyledButton(
            onPressed: () => press('close', () {
              if (Navigator.canPop(context)) Navigator.pop(context);
            }),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _menu(BuildContext context) => StyledMenuButton(
    items: [
      StyledMenuItem(label: 'Open', onPressed: () => _open(context)),
      StyledMenuItem(label: 'Nothing', onPressed: () {}),
    ],
    child: const Text('Menu'),
  );

  Widget _list(BuildContext context) => ListView(
    primary: false,
    children: [
      for (final card in _cards)
        Padding(
          key: ValueKey((card, _isNew)),
          padding: const EdgeInsets.all(4),
          child: card.isEven
              ? StyledCard(
                  onPressed: _isOff ? null : () => _open(context),
                  child: Text('Card $card'),
                )
              : StyledListTile(
                  onPressed: _isOff ? null : () => _open(context),
                  title: Text('Card $card'),
                ),
        ),
    ],
  );

  Widget get app => ListenableBuilder(
    listenable: this,
    builder: (context, _) => WidgetsApp(
      debugShowCheckedModeBanner: false,
      color: ink,
      navigatorKey: navigator,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(_textScale),
          disableAnimations: _hasLess,
        ),
        child: Directionality(
          textDirection: _direction,
          child: StyledTheme(
            data: StyledThemeData(
              popupsMorph: true,
              pageColor: _isDark ? const Color(0xFF121214) : paper,
            ),
            child: page!,
          ),
        ),
      ),
      pageRouteBuilder: <T>(settings, builder) =>
          StyledPageRoute<T>(settings: settings, builder: builder),
      home: ListenableBuilder(
        listenable: this,
        builder: (context, _) => Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: tab,
                sizing: StackFit.expand,
                children: [
                  _list(context),
                  Center(child: _menu(context)),
                ],
              ),
            ),
            SizedBox(
              height: 200,
              child: Navigator(
                key: side,
                onGenerateRoute: (settings) => StyledPageRoute<void>(
                  settings: settings,
                  builder: _content,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
