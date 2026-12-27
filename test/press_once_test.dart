import 'dart:async';
import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// A key that somebody holds presses something only once.
void main() {
  final log = <String>[];
  setUp(log.clear);

  final apps = <String, Widget Function(Widget child)>{
    'a StyledApp': (child) => StyledApp(home: Center(child: child)),
    'another app': app,
  };
  final keys = {
    'enter': LogicalKeyboardKey.enter,
    'space': LogicalKeyboardKey.space,
  };

  /// Holds a key for as long as somebody does who has forgotten to let it go.
  /// This is whether something has used the key also after the first time.
  Future<bool> hold(WidgetTester tester, LogicalKeyboardKey key) async {
    var isUsed = false;
    await tester.sendKeyDownEvent(key);
    await tester.pump(const Duration(milliseconds: 400));
    for (var times = 0; times < 20; times++) {
      if (await tester.sendKeyRepeatEvent(key)) isUsed = true;
      await tester.pump(const Duration(milliseconds: 33));
    }
    await tester.sendKeyUpEvent(key);
    await tester.pumpAndSettle();
    return isUsed;
  }

  List<StyledMenuItem> items() => [
    StyledMenuItem(label: 'Delete', onPressed: () => log.add('Delete')),
  ];
  Widget asking(Future<void> Function(BuildContext context) ask) => Builder(
    builder: (context) => StyledButton(
      onPressed: () {
        log.add('ask');
        unawaited(ask(context).whenComplete(() => log.add('answer')));
      },
      child: const Text('Ask'),
    ),
  );

  /// Each of them with what it says if a key presses it once. All of these are
  /// opened with the first or, for [StyledSplitButton], with the second stop.
  final all = <String, (Widget Function(), List<String>)>{
    'StyledButton': (
      () => StyledButton(
        onPressed: () => log.add('press'),
        child: const Text('Go'),
      ),
      ['press'],
    ),
    'StyledSwitch': (
      () => Keeper<bool>(
        false,
        builder: (value, onChanged) => StyledSwitch(
          value: value,
          onChanged: (value) {
            log.add('$value');
            onChanged(value);
          },
        ),
      ),
      ['true'],
    ),
    'StyledMenuButton': (
      () => StyledMenuButton(items: items(), child: const Text('More')),
      [],
    ),
    'StyledSplitButton': (
      () => StyledSplitButton(
        onPressed: () => log.add('main'),
        items: items(),
        child: const Text('Save'),
      ),
      [],
    ),
    'StyledMenuBar': (
      () => StyledMenuBar(
        menus: [StyledMenu(label: 'File', items: items())],
      ),
      [],
    ),
    'StyledSelect': (
      () => StyledSelect<int>(
        options: const {1: 'One', 2: 'Two'},
        value: 1,
        onChanged: (value) => log.add('$value'),
      ),
      [],
    ),
    'StyledPopover': (
      () => StyledPopover(
        builder: (context, close) => StyledButton(
          onPressed: () => log.add('inside'),
          child: const Text('Inside'),
        ),
        child: const Text('More'),
      ),
      [],
    ),
    'showStyledAlert': (
      () => asking(
        (context) => showStyledAlert<void>(
          context: context,
          title: 'Delete it?',
          actions: const [StyledAlertAction(label: 'Cancel')],
        ),
      ),
      ['ask'],
    ),
    'showStyledActionSheet': (
      () => asking(
        (context) => showStyledActionSheet<void>(
          context: context,
          actions: const [StyledAlertAction(label: 'Copy')],
        ),
      ),
      ['ask'],
    ),
  };

  for (final MapEntry(key: place, value: around) in apps.entries) {
    group('In $place, a held key presses it once:', () {
      for (final MapEntry(key: name, value: (build, expected)) in all.entries) {
        for (final MapEntry(key: keyName, value: key) in keys.entries) {
          testWidgets('$name, with $keyName', (tester) async {
            await tester.pumpWidget(around(build()));
            await tester.pressKey(LogicalKeyboardKey.tab);
            if (name == 'StyledSplitButton') {
              await tester.pressKey(LogicalKeyboardKey.tab);
            }
            await hold(tester, key);
            expect(log, expected);
          });
        }
      }

      testWidgets('and each time that somebody presses it', (tester) async {
        await tester.pumpWidget(around(all['StyledButton']!.$1()));
        await tester.pressKey(LogicalKeyboardKey.tab);
        for (var times = 1; times < 4; times++) {
          await tester.pressKey(LogicalKeyboardKey.enter);
          expect(log, hasLength(times));
        }
      });

      testWidgets('but where there is nothing to press, others get the key', (
        tester,
      ) async {
        final node = FocusNode();
        addTearDown(node.dispose);
        final events = <String>[];
        await tester.pumpWidget(
          Focus(
            onKeyEvent: (_, event) {
              events.add('${event.runtimeType}');
              return KeyEventResult.ignored;
            },
            child: around(Focus(focusNode: node, child: const Text('page'))),
          ),
        );
        node.requestFocus();
        await tester.pump();
        await hold(tester, LogicalKeyboardKey.space);
        expect(events, hasLength(22));
      });

      testWidgets('and somebody can still write with it', (tester) async {
        final controller = TextEditingController(text: 'a');
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          around(StyledTextField(controller: controller, maxLines: 3)),
        );
        await tester.showKeyboard(find.byType(EditableText));
        await tester.pump();
        // The keys go on to the device, which writes with them.
        for (final key in keys.values) {
          expect(await hold(tester, key), isFalse);
        }
      });
    });
  }

  group('Without a StyledApp, this is around everything to press in', () {
    for (final group in groups.values) {
      for (final MapEntry(key: name, value: build) in group.onPage.entries) {
        testWidgets(name, (tester) async {
          tester.resize(Size(group.size.width, max(300, group.size.height)));
          await tester.pumpWidget(app(build()));
          await tester.pumpAndSettle();
          final seen = <FocusNode?>{};
          for (var i = 0; i < 6; i++) {
            await tester.pressKey(LogicalKeyboardKey.tab);
            final focused = FocusManager.instance.primaryFocus!;
            if (!seen.add(focused)) break;
            final place = focused.context!;
            if (Actions.maybeFind<ActivateIntent>(place) == null ||
                place.findAncestorWidgetOfExactType<EditableText>() != null) {
              continue;
            }
            expect(
              place.findAncestorWidgetOfExactType<PressOnce>(),
              isNotNull,
              reason: 'stop ${i + 1}',
            );
          }
        });
      }
    }
  });
}
