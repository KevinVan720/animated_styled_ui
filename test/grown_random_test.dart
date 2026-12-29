@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';
import 'support/seen.dart';

/// Things of any look that grow out of buttons of any look, while somebody opens
/// and closes them at any moment.
///
/// More of them: `flutter test --dart-define=seeds=300 test/grown_random_test.dart`
void main() {
  const seeds = int.fromEnvironment('seeds', defaultValue: 24);

  for (var seed = 0; seed < seeds; seed++) {
    testWidgets('Nothing jumps on the way from a button to its menu, $seed', (
      tester,
    ) async {
      final random = _Random(seed), items = 1 + random.nextInt(5);
      tester.resize(const Size(400, 500));
      await tester.pumpWidget(
        pictured(
          app(
            isCentered: false,
            direction: random.oneOf(TextDirection.values),
            Align(
              alignment: Alignment(random.around(1), random.around(1)),
              child: random.place(
                StyledMenuButton(
                  morphs: true,
                  placement: RawPopoverPlacement(
                    side: random.oneOf(RawPopoverSide.values),
                    align: random.oneOf(RawPopoverAlign.values),
                  ),
                  style: random.button(),
                  menuStyle: random.menu(),
                  items: [
                    for (var i = 1; i <= items; i++)
                      StyledMenuItem(label: 'Item $i', onPressed: () {}),
                  ],
                  child: const Text('More'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final film = [await exactPicture(tester)];
      final menu = tester.widget<RawMenuAnchor>(find.byType(RawMenuAnchor));
      Future<void> go({required bool open}) async {
        open ? menu.controller.open() : menu.controller.close();
        final frames = random.oneOf([300, 5 + random.nextInt(20)]);
        for (var i = 0; i < frames && tester.binding.hasScheduledFrame; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          film.add(await exactPicture(tester));
        }
      }

      for (var left = random.oneOf([1, 2]); left > 0; left--) {
        await go(open: true);
        await go(open: false);
      }
      await tester.everyFrame(() async => film.add(await exactPicture(tester)));
      expect(find.byType(GrowingPopup), findsNothing);
      expect(film.last.differencesTo(film.first), 0);

      expectNoJumps(film);
    });

    testWidgets(
      'Nothing jumps on the way from a button to a dialog, a sheet or '
      'a page, $seed',
      (tester) async {
        final random = _Random(seed);
        final window = random.oneOf(const [Size(400, 500), Size(600, 380)]);
        tester.resize(window);
        final open = random.opens(),
            button = find.byKey(const ValueKey('button'));
        await tester.pumpWidget(
          pictured(
            app(
              isCentered: false,
              direction: random.oneOf(TextDirection.values),
              theme: StyledThemeData(motion: random.motion()),
              Align(
                alignment: Alignment(random.around(1), random.around(1)),
                child: random.place(
                  Builder(
                    key: const ValueKey('button'),
                    builder: (context) => StyledButton(
                      style: random.button(),
                      onPressed: () => open(context),
                      child: const Text('More'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final film = [await exactPicture(tester)];
        Future<void> goOn() async {
          final frames = random.oneOf([300, 5 + random.nextInt(20)]);
          for (var i = 0; i < frames && tester.binding.hasScheduledFrame; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            film.add(await exactPicture(tester));
          }
        }

        final navigator = Navigator.of(tester.element(button));
        for (var left = random.oneOf([1, 2]); left > 0; left--) {
          // While the last one still goes away, this can be too early.
          await tester.tap(button, warnIfMissed: false);
          await goOn();
          if (navigator.canPop()) navigator.pop();
          await goOn();
        }
        await tester.everyFrame(
          () async => film.add(await exactPicture(tester)),
        );
        expect(find.byType(GrowingPopup), findsNothing);
        expect(film.last.differencesTo(film.first), 0);
        expectNoJumps(film);
      },
    );
  }
}

/// Makes up looks and places.
class _Random {
  _Random(int seed) : _random = Random(seed);

  final Random _random;

  int nextInt(int max) => _random.nextInt(max);

  /// A number from minus [most] to [most].
  double around(double most) => (_random.nextDouble() * 2 - 1) * most;

  T oneOf<T>(List<T> all) => all[nextInt(all.length)];

  /// Something that most buttons don't have.
  T? maybe<T>(T Function() value) => nextInt(4) == 0 ? value() : null;

  Color _color() => oneOf(const [blue, red, green, yellow, Color(0xFFE4E4E7)]);

  ShapeBorder _shape() => oneOf([
    const RoundedRectangleBorder(),
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    BeveledRectangleBorder(borderRadius: BorderRadius.circular(8)),
    const StadiumBorder(),
    const CircleBorder(),
    const StarBorder(points: 8, innerRadiusRatio: 0.8),
  ]);

  Style _any() => Style(
    side: maybe(() => BorderSide(color: _color(), width: 1.0 + nextInt(4))),
    shadows: maybe(
      () => const [BoxShadow(blurRadius: 12, offset: Offset(0, 4))],
    ),
    shape: oneOf([null, _shape()]),
  );

  Style button() => _any().merge(
    Style(
      color: maybe(_color) ?? _color().withValues(alpha: oneOf([1, 0.5])),
      gradient: maybe(() => LinearGradient(colors: [_color(), _color()])),
      width: maybe(() => 60.0 + nextInt(140)),
      height: maybe(() => 40.0 + nextInt(60)),
      opacity: maybe(() => 0.5),
      scale: maybe(() => 1 + around(0.3)),
      turns: maybe(() => around(0.1)),
      offset: maybe(() => Offset(around(10), around(10))),
      clipBehavior: maybe(() => Clip.antiAlias),
    ),
  );

  Style menu() => _any().merge(
    Style(
      color: maybe(_color),
      margin: maybe(() => const EdgeInsets.all(12)),
      motion: motion(),
    ),
  );

  StyleMotion? motion() => maybe(
    () => StyleMotion.spring(
      duration: Duration(milliseconds: 250 + nextInt(300)),
      bounce: 0.3,
    ),
  );

  /// Opens something in front of the page.
  void Function(BuildContext context) opens() {
    final look = menu(), height = 20.0 + nextInt(300);
    // If everything behind it gets darker, that changes much more than all else.
    final barrier = oneOf(const [Color(0x00000000), Color(0x66000000)]);
    Widget inside(BuildContext context) =>
        SizedBox(height: height, child: const Text('Inside'));
    return oneOf([
      (context) => showStyledDialog<void>(
        context: context,
        morphs: true,
        barrierColor: barrier,
        style: look,
        title: 'Title',
        builder: inside,
      ),
      (context) => showStyledBottomSheet<void>(
        context: context,
        morphs: true,
        barrierColor: barrier,
        style: look,
        builder: inside,
      ),
      (context) => showStyledSideSheet<void>(
        context: context,
        morphs: true,
        barrierColor: barrier,
        style: look,
        builder: inside,
      ),
      (context) => showStyledActionSheet<void>(
        context: context,
        morphs: true,
        barrierColor: barrier,
        style: look,
        title: 'Title',
        actions: const [StyledAlertAction(label: 'Share')],
      ),
      (context) => Navigator.push(
        context,
        StyledPageRoute<void>(
          morphs: true,
          builder: (context) => Column(
            children: [
              ColoredBox(color: green, child: inside(context)),
              const Text('Page'),
            ],
          ),
        ),
      ),
    ]);
  }

  /// What is around the button.
  Widget place(Widget button) => switch (nextInt(8)) {
    0 => Transform.scale(scale: 0.8, child: button),
    1 => RotatedBox(quarterTurns: 1, child: button),
    2 => Opacity(opacity: 0.6, child: button),
    3 => ClipRect(child: Align(widthFactor: 0.7, child: button)),
    _ => button,
  };
}
