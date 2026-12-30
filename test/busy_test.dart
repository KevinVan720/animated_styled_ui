import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/confirming.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/pixels.dart';

/// How a button looks and answers while it is still doing something.
void main() {
  const icon = SizedBox.square(key: Key('icon'), dimension: 18);

  final buttons =
      <String, Widget Function({required bool busy, VoidCallback? onPressed})>{
        'StyledButton': ({required busy, onPressed}) => StyledButton(
          busy: busy,
          onPressed: onPressed,
          icon: icon,
          child: const Text('Send'),
        ),
        'StyledButton.secondary': ({required busy, onPressed}) =>
            StyledButton.secondary(
              busy: busy,
              onPressed: onPressed,
              child: const Text('Send'),
            ),
        'StyledButton.plain': ({required busy, onPressed}) =>
            StyledButton.plain(
              busy: busy,
              onPressed: onPressed,
              child: const Text('Send'),
            ),
        'StyledButton.destructive': ({required busy, onPressed}) =>
            StyledButton.destructive(
              busy: busy,
              onPressed: onPressed,
              child: const Text('Send'),
            ),
        'StyledButton.floating': ({required busy, onPressed}) =>
            StyledButton.floating(
              busy: busy,
              onPressed: onPressed,
              icon: icon,
              semanticLabel: 'Send',
            ),
        'StyledIconButton': ({required busy, onPressed}) => StyledIconButton(
          busy: busy,
          onPressed: onPressed,
          semanticLabel: 'Send',
          icon: icon,
        ),
        'StyledIconButton that is on': ({required busy, onPressed}) =>
            StyledIconButton(
              busy: busy,
              selected: true,
              onPressed: onPressed,
              semanticLabel: 'Send',
              icon: icon,
            ),
      };

  /// The button of a page, below another one. It is busy until the test says that
  /// it is done. Until then, the app can also take away what it does.
  Widget page(
    Widget Function({required bool busy, VoidCallback? onPressed}) button,
    List<String> log, {
    bool isTakenAway = false,
    bool isDark = false,
  }) => app(
    isDark: isDark,
    fontFamily: 'Roboto',
    Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        StyledButton(
          onPressed: () => log.add('back'),
          child: const Text('Back'),
        ),
        Keeper<bool>(
          false,
          builder: (isBusy, onChanged) => button(
            busy: isBusy,
            onPressed: switch (isBusy) {
              true when isTakenAway => null,
              true => () => log.add('once more'),
              false => () {
                log.add('send');
                onChanged(true);
              },
            },
          ),
        ),
      ],
    ),
  );

  for (final MapEntry(key: name, value: button) in buttons.entries) {
    group('A $name', () {
      final target = name.startsWith('StyledIconButton')
          ? find.byType(StyledIconButton)
          : find.byType(StyledButton).last;

      for (final isTakenAway in [false, true]) {
        testWidgets('that is busy keeps the focus, '
            '${isTakenAway ? 'without' : 'with'} a callback', (tester) async {
          final log = <String>[];
          await tester.pumpWidget(page(button, log, isTakenAway: isTakenAway));
          await tester.pressKey(LogicalKeyboardKey.tab);
          await tester.pressKey(LogicalKeyboardKey.tab);
          final focused = FocusManager.instance.primaryFocus;
          for (var i = 0; i < 3; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pump();
            await tester.sendKeyEvent(LogicalKeyboardKey.space);
            await tester.pump(const Duration(milliseconds: 300));
            expect(log, ['send']);
            expect(FocusManager.instance.primaryFocus, focused);
            expect(tester.lookIn(target).outline, isNotNull);
          }
          tester.state<KeeperState<bool>>(find.byType(Keeper<bool>)).set(false);
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pump();
          expect(log, ['send', 'send']);
          expect(FocusManager.instance.primaryFocus, focused);
        });
      }

      testWidgets('that is busy does not answer to a finger or a mouse', (
        tester,
      ) async {
        final log = <String>[];
        await tester.pumpWidget(pictured(page(button, log)));
        // The color at its edge, beside the line.
        Future<Color> color() async {
          await tester.pump(const Duration(seconds: 1));
          final box = tester.getRect(
            find.descendant(of: target, matching: find.byType(Part)).first,
          );
          return (await exactPicture(tester))
              .at(box.centerLeft.translate(4, 0));
        }

        final before = await color();
        await tester.tap(target);
        expect(await color(), before);
        await tester.tap(target);
        await tester.longPress(target);
        expect(log, ['send']);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(target));
        await tester.pump();
        expect(
          tester.binding.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.basic,
        );
        expect(await color(), before);
        await mouse.down(tester.getCenter(target));
        expect(await color(), before);
        await mouse.up();
        await tester.pump(const Duration(seconds: 1));
        expect(log, ['send']);
      });

      testWidgets('that is busy can be read', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(page(button, []));
        final before = tester.lookIn(target);
        expect(tester.heard('Send'), isSemantics(value: '', isButton: true));
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.lookIn(target).color, before.color);
        expect(tester.lookIn(target).opacity ?? 1, 1);
        expect(
          tester.heard('Send'),
          isSemantics(
            label: 'Send',
            value: 'Working',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            isLiveRegion: true,
          ),
        );
        // There is only one stop for all of it.
        expect(
          tester.semantics.simulatedAccessibilityTraversal(),
          hasLength(2),
        );
        semantics.dispose();
      });

      for (final isDark in [false, true]) {
        testWidgets('has a line that can be seen, '
            '${isDark ? 'dark' : 'light'}', (tester) async {
          await tester.pumpWidget(pictured(page(button, [], isDark: isDark)));
          await tester.tap(target);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 700));
          final sign = tester.getRect(
            find.descendant(of: target, matching: find.byType(BusySign)),
          );
          final pixels = await exactPicture(tester);
          final behind = pixels.at(sign.topLeft);
          var most = 1.0;
          for (var y = sign.top; y < sign.bottom; y++) {
            for (var x = sign.left; x < sign.right; x++) {
              final found = contrast(pixels.at(Offset(x, y)), behind);
              if (found > most) most = found;
            }
          }
          expect(most, greaterThan(3));
        });
      }

      testWidgets('that gets busy changes smoothly', (tester) async {
        tester.resize(const Size(420, 420));
        await tester.pumpWidget(filmed(page(button, [])));
        final widths = <double>[tester.getSize(target).width];
        for (final isBusy in [true, false]) {
          final change = await film(
            tester,
            () async => tester
                .state<KeeperState<bool>>(find.byType(Keeper<bool>))
                .set(isBusy),
            onFrame: (_) => widths.add(tester.getSize(target).width),
          );
          expectSmooth(change, isBusy ? 'It gets busy' : 'It is done');
        }
        expect(widths.last, moreOrLessEquals(widths.first, epsilon: 0.1));
        for (final (index, width) in widths.skip(1).indexed) {
          expect((width - widths[index]).abs(), lessThan(8));
        }
        if (!name.contains(RegExp('secondary|plain|destructive'))) {
          // The line has the place of the icon.
          expect(widths, everyElement(moreOrLessEquals(widths.first)));
        }
      });
    });
  }

  testWidgets('A screen reader hears that a button is busy', (tester) async {
    if (!kIsWeb) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(supportsAnnounce: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(page(buttons.values.first, []));
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeAnnouncements().single.message, 'Working');
    await tester.pump(const Duration(seconds: 1));
    tester.state<KeeperState<bool>>(find.byType(Keeper<bool>)).set(false);
    await tester.pumpAndSettle();
    expect(tester.takeAnnouncements(), isEmpty);
    semantics.dispose();
  });

  testWidgets('Nobody can hold a busy button either', (tester) async {
    final log = <String>[];
    for (final isBusy in [false, true]) {
      for (final button in [
        StyledButton(
          busy: isBusy,
          onPressed: () {},
          onLongPress: () => log.add('button'),
          child: const Text('Send'),
        ),
        StyledIconButton(
          busy: isBusy,
          onPressed: () {},
          onLongPress: () => log.add('icon button'),
          showTooltip: false,
          semanticLabel: 'Send',
          icon: icon,
        ),
      ]) {
        await tester.pumpWidget(app(button));
        await tester.longPress(find.byWidget(button));
      }
    }
    expect(log, ['button', 'icon button']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A busy button is not like one that is disabled', (tester) async {
    StyledButton button({required bool busy}) => StyledButton(
      busy: busy,
      onPressed: null,
      style: const Style(disabled: Style(margin: EdgeInsets.all(20))),
      child: const Text('Send'),
    );
    double space() =>
        tester.getSize(find.byType(StyledButton)).height -
        tester.getSize(find.byType(Part).first).height;
    await tester.pumpWidget(app(button(busy: false)));
    final disabled = space();
    await tester.pumpWidget(app(button(busy: true)));
    await tester.pump(const Duration(seconds: 1));
    expect(space(), disabled - 40);
  });

  testWidgets('The line has the shape of a work mark', (tester) async {
    const shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(5)),
    );
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(workMark: Style(shape: shape)),
        const StyledButton(busy: true, onPressed: null, child: Text('Send')),
      ),
    );
    final sign = find.descendant(
      of: find.byType(BusySign),
      matching: find.byType(WorkBox),
    );
    expect(tester.widget<WorkBox>(sign).look.shape, shape);
  });

  testWidgets('The line is as large as the icon was', (tester) async {
    const icon = Icon(IconData(0x41));
    for (final fontSize in [null, 12.0, 26.0]) {
      for (final letters in [1.0, 2.0]) {
        final style = Style(textStyle: TextStyle(fontSize: fontSize));
        for (final button in [
          (bool busy) => StyledButton(
            busy: busy,
            onPressed: () {},
            style: style,
            icon: icon,
            child: const Text('Send'),
          ),
          (bool busy) => StyledButton.floating(
            busy: busy,
            onPressed: () {},
            style: style,
            icon: icon,
            semanticLabel: 'Send',
          ),
          (bool busy) => StyledIconButton(
            busy: busy,
            onPressed: () {},
            style: style,
            icon: icon,
            semanticLabel: 'Send',
          ),
        ]) {
          await tester.pumpWidget(app(textScale: letters, button(false)));
          final before = tester.getRect(find.byType(Icon));
          await tester.pumpWidget(app(textScale: letters, button(true)));
          await tester.pump(const Duration(seconds: 1));
          final after = tester.getRect(find.byType(BusySign));
          expect(after, rectMoreOrLessEquals(before, epsilon: 0.1));
        }
      }
    }
  });

  testWidgets('With less motion, the line of a busy button stands still', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        disableAnimations: true,
        const StyledButton(busy: true, onPressed: null, child: Text('Send')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BusySign), findsOne);
  });
}
