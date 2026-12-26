@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/film.dart';
import 'support/fonts.dart';

/// Something that changes a component, and what changes it back.
typedef _Action = Future<void> Function(WidgetTester tester);

/// Nothing may jump from one look to another one.
void main() {
  setUpAll(loadFonts);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    StyledThemeData? theme,
    bool isDark = false,
  }) async {
    tester.resize(const Size(420, 420));
    await tester.pumpWidget(
      filmed(
        app(
          isDark: isDark,
          theme: theme,
          fontFamily: 'Roboto',
          Padding(padding: const EdgeInsets.all(40), child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectSmooth(Film film, String what) {
    // Something has to happen, but never most of it at once.
    expect(film.change, greaterThan(2), reason: '$what: nothing happens');
    expect(
      film.biggestStep,
      lessThan(0.4),
      reason: '$what: ${film.changes.map((c) => c.round()).toList()}',
    );
  }

  /// Taps on something, for 100 ms.
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tapAt(tester.getCenter(finder));
  }

  _Action tapOn(String text) =>
      (tester) => tap(tester, find.text(text).last);

  final cases = <String, (Widget Function(), _Action, _Action)>{
    'A toggle': (components['toggle']!, tapOn('Bold'), tapOn('Bold')),
    'A checkbox': (components['checkbox']!, tapOn('News'), tapOn('News')),
    'Radios': (components['radios']!, tapOn('Large'), tapOn('Small')),
    'A switch': (components['switch']!, tapOn('WiFi'), tapOn('WiFi')),
    'A segmented button': (
      components['segmented button']!,
      tapOn('Week'),
      tapOn('Day'),
    ),
    'A segmented button for several': (
      components['segmented button for several']!,
      tapOn('Week'),
      tapOn('Week'),
    ),
    'Tabs': (components['tabs']!, tapOn('Albums'), tapOn('Songs')),
    'Vertical tabs': (
      components['vertical tabs']!,
      tapOn('Albums'),
      tapOn('Songs'),
    ),
    'A navigation bar': (
      components['navigation bar']!,
      tapOn('Search'),
      tapOn('Home'),
    ),
    'A slider': (
      components['slider']!,
      (tester) => tester.tapAt(const Offset(330, 210)),
      (tester) => tester.tapAt(const Offset(80, 210)),
    ),
    'A slider for a range': (
      components['range slider']!,
      (tester) => tester.tapAt(const Offset(60, 210)),
      (tester) => tester.tapAt(const Offset(360, 210)),
    ),
    'An accordion': (
      components['accordion']!,
      tapOn('Who made it?'),
      tapOn('Who made it?'),
    ),
    'A menu': (
      components['menu button']!,
      tapOn('More'),
      (tester) => tester.tapAt(const Offset(5, 5)),
    ),
    'A popover': (
      components['popover']!,
      tapOn('Filter'),
      (tester) => tester.tapAt(const Offset(5, 5)),
    ),
    'A select': (
      components['select']!,
      tapOn('Small'),
      (tester) => tester.tapAt(const Offset(5, 5)),
    ),
  };

  for (final MapEntry(key: name, value: (build, there, back))
      in cases.entries) {
    testWidgets('$name moves smoothly', (tester) async {
      await show(tester, build());
      expectSmooth(await film(tester, () => there(tester)), 'there');
      await tester.pumpAndSettle();
      expectSmooth(await film(tester, () => back(tester)), 'back');
      await tester.pumpAndSettle();
      // Also if somebody changes their mind on the way.
      final both = await film(
        tester,
        () => there(tester),
        next: () => back(tester),
      );
      expect(both.jump, lessThan(4), reason: '${both.changes}');
      await tester.pumpAndSettle();
    });
  }

  final buttons = {
    'A button': 'button',
    'A secondary button': 'secondary button',
    'A toggle': 'toggle',
    'A menu button': 'menu button',
    'A text field': 'text field',
    'A select': 'select',
    'A segment': 'segmented button',
    'A tab': 'tabs',
    'A title of an accordion': 'accordion',
  };
  for (final MapEntry(key: name, value: component) in buttons.entries) {
    testWidgets('$name answers smoothly to a mouse and a key', (tester) async {
      await show(tester, components[component]!());
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      final center = switch (component) {
        'segmented button' => tester.getCenter(find.text('Week')),
        'tabs' => tester.getCenter(find.text('Albums')),
        'accordion' => tester.getCenter(find.text('Who made it?')),
        'text field' => tester.getCenter(find.byType(EditableText)),
        'select' => tester.getCenter(find.text('Small')),
        _ => const Offset(210, 210),
      };
      expectSmooth(await film(tester, () => mouse.moveTo(center)), 'hover');
      expectSmooth(await film(tester, () => mouse.moveTo(Offset.zero)), 'exit');
      await mouse.removePointer();
      if (component == 'text field') return;
      expectSmooth(
        await film(tester, () async {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        }),
        'focus',
      );
    });
  }

  testWidgets('A field shows and hides an error smoothly', (tester) async {
    await show(
      tester,
      Keeper<String?>(
        null,
        builder: (error, _) => StyledTextField(
          labelText: 'Email',
          helperText: error == null ? null : 'unused',
          errorText: error,
        ),
      ),
    );
    final field = tester.state<KeeperState<String?>>(
      find.byType(Keeper<String?>),
    );
    expectSmooth(
      await film(tester, () async => field.set('This has no @.')),
      'error',
    );
    expectSmooth(await film(tester, () async => field.set(null)), 'fine');
  });

  testWidgets('Something is enabled and disabled smoothly', (tester) async {
    await show(
      tester,
      Keeper(
        true,
        builder: (isEnabled, _) => Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            StyledButton(
              onPressed: isEnabled ? () {} : null,
              child: const Text('Save'),
            ),
            StyledCheckbox(
              value: true,
              onChanged: isEnabled ? (_) {} : null,
              label: const Text('News'),
            ),
            StyledSwitch(
              value: true,
              onChanged: isEnabled ? (_) {} : null,
              label: const Text('WiFi'),
            ),
            StyledSlider(value: 0.5, onChanged: isEnabled ? (_) {} : null),
            StyledRangeSlider(
              values: const RawRangeValues(0.2, 0.6),
              onChanged: isEnabled ? (_) {} : null,
            ),
            StyledTextField(initialValue: 'Ada', enabled: isEnabled),
          ],
        ),
      ),
    );
    final page = tester.state<KeeperState<bool>>(find.byType(Keeper<bool>));
    expectSmooth(await film(tester, () async => page.set(false)), 'disabled');
    expectSmooth(await film(tester, () async => page.set(true)), 'enabled');
  });

  testWidgets('A progress bar moves smoothly', (tester) async {
    await show(
      tester,
      Keeper<double?>(
        0.2,
        builder: (value, _) => StyledProgressBar(value: value),
      ),
    );
    final bar = tester.state<KeeperState<double?>>(
      find.byType(Keeper<double?>),
    );
    expectSmooth(await film(tester, () async => bar.set(0.9)), 'forward');
    expectSmooth(await film(tester, () async => bar.set(0.1)), 'back');
    final busy = await film(tester, () async => bar.set(null));
    expect(busy.jump, lessThan(4), reason: '${busy.changes}');
    final done = await film(tester, () async => bar.set(1));
    expect(done.jump, lessThan(4), reason: '${done.changes}');
  });

  final surfaces = <String, void Function(BuildContext context)>{
    'A dialog': (context) => showStyledDialog<void>(
      context: context,
      builder: (context) => const Text('In front of the page'),
    ).ignore(),
    'An alert': (context) => showStyledAlert<void>(
      context: context,
      title: 'Delete it?',
      message: 'This cannot be undone.',
      actions: const [StyledAlertAction('Cancel'), StyledAlertAction('Yes')],
      barrierDismissible: true,
    ).ignore(),
    'A sheet': (context) => showStyledSheet<void>(
      context: context,
      builder: (context) =>
          const SizedBox(height: 120, child: Text('In front of the page')),
    ).ignore(),
  };
  for (final MapEntry(key: name, value: open) in surfaces.entries) {
    testWidgets('$name opens and closes smoothly', (tester) async {
      await show(tester, const Text('page'));
      final page = tester.element(find.text('page'));
      expectSmooth(await film(tester, () async => open(page)), 'open');
      await tester.pumpAndSettle();
      expectSmooth(
        await film(tester, () => tester.tapAt(const Offset(4, 4))),
        'close',
      );
      await tester.pumpAndSettle();
      expect(find.byType(StyledContainer), findsNothing);
    });
  }

  testWidgets('A toast comes and goes smoothly', (tester) async {
    await show(tester, const Text('page'));
    late StyledToastController toast;
    expectSmooth(
      await film(tester, () async {
        toast = showStyledToast(
          context: tester.element(find.text('page')),
          message: 'Saved',
          duration: null,
        );
      }),
      'shown',
    );
    expectSmooth(await film(tester, () async => toast.close()), 'closed');
    await tester.pumpAndSettle();
  });

  testWidgets('A new theme comes smoothly', (tester) async {
    const themes = [
      StyledThemeData(accentColor: blue, cornerRadius: 4),
      StyledThemeData(
        accentColor: green,
        cornerRadius: 20,
        button: Style(minHeight: 60, textStyle: TextStyle(fontSize: 20)),
      ),
    ];
    tester.resize(const Size(420, 420));
    Widget page(int index) => filmed(
      app(
        theme: themes[index],
        fontFamily: 'Roboto',
        Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            StyledButton(onPressed: () {}, child: const Text('Save')),
            StyledCheckbox(value: true, onChanged: (_) {}),
            StyledSwitch(value: true, onChanged: (_) {}),
            StyledProgressBar(value: 0.5),
          ],
        ),
      ),
    );
    await tester.pumpWidget(page(0));
    await tester.pumpAndSettle();
    expectSmooth(await film(tester, () => tester.pumpWidget(page(1))), 'new');
    expectSmooth(await film(tester, () => tester.pumpWidget(page(0))), 'old');
  });

  testWidgets('A thumb turns around without a stop', (tester) async {
    await show(
      tester,
      components['switch without a label']!(),
      theme: const StyledThemeData(
        motion: StyleMotion.spring(duration: Duration(milliseconds: 600)),
        switchTrack: Style(width: 300),
        switchThumb: Style(color: green),
      ),
    );
    final thumb = find.byWidgetPredicate(
      (widget) => widget is StyledContainer && widget.style.color == green,
    );
    final track = tester.getCenter(find.byType(StyledSwitch));
    final places = <double>[];
    for (int frame = 0; frame < 50; frame++) {
      if (frame == 0 || frame == 10) await tester.tapAt(track);
      await tester.pump(const Duration(milliseconds: 16));
      places.add(tester.getCenter(thumb).dx);
    }
    final steps = [
      for (int i = 1; i < places.length; i++) places[i] - places[i - 1],
    ];
    expect(steps.map((step) => step.abs()).reduce(max), greaterThan(12));
    for (int i = 1; i < steps.length; i++) {
      expect(steps[i] - steps[i - 1], inInclusiveRange(-9, 9), reason: '$i');
    }
    await tester.pumpAndSettle();
  });

  testWidgets('A thumb keeps its speed when it moves in another way', (
    tester,
  ) async {
    await show(
      tester,
      components['switch without a label']!(),
      theme: const StyledThemeData(
        // It goes there with a spring, and back with the same speed all the way.
        switchTrack: Style(
          width: 300,
          motion: StyleMotion.curve(Duration(milliseconds: 400), Curves.linear),
          selected: Style(
            motion: StyleMotion.spring(duration: Duration(seconds: 1)),
          ),
        ),
        switchThumb: Style(color: green),
      ),
    );
    final thumb = find.byWidgetPredicate(
      (widget) => widget is StyledContainer && widget.style.color == green,
    );
    final track = tester.getCenter(find.byType(StyledSwitch));
    await tester.tapAt(track);
    await tester.pumpAndSettle();
    await tester.tapAt(track);
    final places = <double>[];
    for (int frame = 0; frame < 30; frame++) {
      if (frame == 12) await tester.tapAt(track);
      await tester.pump(const Duration(milliseconds: 16));
      places.add(tester.getCenter(thumb).dx);
    }
    final steps = [
      for (int i = 1; i < places.length; i++) places[i] - places[i - 1],
    ];
    expect(steps[8], lessThan(-8), reason: 'It is on its way back');
    expect(steps.last, greaterThan(2), reason: 'It has turned around');
    for (int i = 6; i < steps.length; i++) {
      expect(steps[i] - steps[i - 1], inInclusiveRange(-1, 5), reason: '$i');
    }
    await tester.pumpAndSettle();
  });

  /// A text in everything that opens in front of the page.
  const texts = {
    'menu': 'Rename',
    'list of a select': 'Large',
    'popover': 'Done',
    'tooltip': 'Undo the last change',
    'dialog': 'Save',
    'alert': 'Delete',
    'sheet': 'Name',
    'toast': 'Deleted',
  };

  /// The box with this look in a component.
  Finder boxOf(Style style) => find.byWidgetPredicate(
    (widget) =>
        widget is StyledContainer &&
        !widget.hidden &&
        widget.style.color == style.color,
  );
  const colorful = Style(color: green);
  final moving = <String, (StyledThemeData, _Action)>{
    'switch': (const StyledThemeData(switchThumb: colorful), tapOn('WiFi')),
    'slider': (
      const StyledThemeData(sliderThumb: colorful),
      (tester) => tester.tapAt(const Offset(330, 210)),
    ),
    'segmented button': (
      const StyledThemeData(segmentIndicator: colorful),
      tapOn('Week'),
    ),
    'tabs': (const StyledThemeData(tabIndicator: colorful), tapOn('Albums')),
    'navigation bar': (
      const StyledThemeData(navigationIndicator: colorful),
      tapOn('Search'),
    ),
  };

  group('With a bounce in the theme,', () {
    const grow = Style(hidden: Style(scale: 0.5));
    StyledThemeData themeWith(double bounce) => StyledThemeData(
      motion: StyleMotion.spring(
        duration: const Duration(milliseconds: 300),
        bounce: bounce,
      ),
      menu: grow,
      popover: grow,
      tooltip: grow,
      dialog: grow,
      sheet: grow,
      toast: grow,
    );

    /// How far something is after each frame, from 0 at the start of its way to
    /// 1 at the end.
    Future<List<double>> way(
      WidgetTester tester,
      double Function() place,
    ) async {
      final places = <double>[];
      for (var frame = 0; frame < 90; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        places.add(place());
      }
      final start = places.first, end = places.last;
      return [for (final place in places) (place - start) / (end - start)];
    }

    for (final MapEntry(key: name, value: open) in inFront.entries) {
      testWidgets('a $name grows a little too large first', (tester) async {
        for (final bounce in [0.0, 0.5]) {
          await show(
            tester,
            theme: themeWith(bounce),
            KeyedSubtree(
              key: behind,
              child: openerOf(name) ?? const Text('page'),
            ),
          );
          await open(tester);
          final text = find.text(texts[name]!);
          for (var i = 0; i < 40 && !tester.any(text); i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          final most = (await way(
            tester,
            () => tester.getRect(text).width,
          )).reduce(max);
          expect(most, bounce == 0 ? lessThan(1.01) : greaterThan(1.03));
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        }
      });
    }

    for (final MapEntry(key: name, value: (theme, move)) in moving.entries) {
      testWidgets('what moves in a $name goes a little too far first', (
        tester,
      ) async {
        for (final bounce in [0.0, 0.5]) {
          await show(
            tester,
            StyledTheme(data: theme, child: components[name]!()),
            theme: themeWith(bounce),
          );
          await move(tester);
          final most = (await way(
            tester,
            () => tester.getCenter(boxOf(colorful)).dx,
          )).reduce(max);
          expect(most, bounce == 0 ? lessThan(1.01) : greaterThan(1.03));
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });

  group('For somebody who wants less motion,', () {
    // Everything would come from far away, and from another size.
    const far = Style(
      hidden: Style(offset: Offset(0, 90), scale: 0.5, height: 20),
    );
    const theme = StyledThemeData(
      button: far,
      menu: far,
      popover: far,
      tooltip: far,
      dialog: far,
      sheet: far,
      toast: far,
      accordionBody: Style(hidden: Style(offset: Offset(0, 90))),
      fieldHelper: Style(hidden: Style(offset: Offset(0, 90))),
    );

    /// Something changes slowly, but the [text] is always at the same place.
    Future<void> expectToFade(
      WidgetTester tester,
      Finder text,
      Future<void> Function() action,
    ) async {
      final places = <Rect>{};
      final change = await film(
        tester,
        action,
        // Something can still look for its place before anybody can see it.
        onFrame: (frame) {
          if (frame > 1 && tester.any(text)) places.add(tester.getRect(text));
        },
      );
      expect(places, hasLength(1));
      expect(change.change, greaterThan(20));
      expect(change.biggestStep, lessThan(0.5), reason: '${change.changes}');
      await tester.pumpAndSettle();
    }

    for (final MapEntry(key: name, value: open) in inFront.entries) {
      testWidgets('a $name only fades', (tester) async {
        tester.wantLessMotion();
        await show(
          tester,
          theme: theme,
          KeyedSubtree(
            key: behind,
            child: openerOf(name) ?? const Text('page'),
          ),
        );
        final text = find.text(texts[name]!);
        await expectToFade(tester, text, () => open(tester));
        await expectToFade(
          tester,
          text,
          () => name == 'toast'
              ? tester.tap(find.text('Undo'))
              : tester.sendKeyEvent(LogicalKeyboardKey.escape),
        );
        expect(text, findsNothing);
      });
    }

    testWidgets('a button only fades when it appears', (tester) async {
      tester.wantLessMotion();
      await show(tester, const SizedBox());
      await expectToFade(
        tester,
        find.text('Save'),
        () => tester.pumpWidget(
          filmed(app(theme: theme, components['button']!())),
        ),
      );
    });

    testWidgets('nothing bounces, also if only the app wants that', (
      tester,
    ) async {
      for (final mode in [RawMotionMode.full, RawMotionMode.reduced]) {
        await show(
          tester,
          RawMotionScope(mode: mode, child: components['toggle']!()),
          theme: const StyledThemeData(
            toggle: Style(
              selected: Style(width: 200),
              motion: StyleMotion.spring(bounce: 0.6),
            ),
          ),
        );
        double most = 0;
        for (int i = 0; i < 2; i++) {
          await tapOn('Bold')(tester);
          for (int frame = 0; frame < 60; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            most = max(most, tester.getSize(find.byType(StyledToggle)).width);
          }
        }
        expect(
          most,
          mode == RawMotionMode.full ? greaterThan(205) : closeTo(200, 0.1),
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('nothing slides below something that opens', (tester) async {
      tester.wantLessMotion();
      Future<void> expectNoWay(
        String text,
        Future<void> Function() action,
      ) async {
        final places = {tester.getTopLeft(find.text(text))};
        await film(
          tester,
          action,
          onFrame: (_) => places.add(tester.getTopLeft(find.text(text))),
        );
        expect(places, hasLength(2), reason: 'Only where it was, and is now');
        await tester.pumpAndSettle();
      }

      await show(tester, components['accordion']!(), theme: theme);
      for (int i = 0; i < 2; i++) {
        await expectNoWay(
          'Who made it?',
          () => tapOn('What does it cost?')(tester),
        );
      }

      final error = ValueNotifier<String?>(null);
      addTearDown(error.dispose);
      await show(
        tester,
        theme: theme,
        ValueListenableBuilder(
          valueListenable: error,
          builder: (context, error, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StyledTextField(labelText: 'Name', errorText: error),
              const Text('Below'),
            ],
          ),
        ),
      );
      for (final text in ['Please enter a name.', null]) {
        await expectNoWay('Below', () async => error.value = text);
      }
    });

    for (final MapEntry(key: name, value: (theme, move)) in moving.entries) {
      testWidgets('what moves in a $name is there at once', (tester) async {
        tester.wantLessMotion();
        await show(tester, components[name]!(), theme: theme);
        final before = tester.getCenter(boxOf(colorful));
        await move(tester);
        await tester.pump();
        final after = tester.getCenter(boxOf(colorful));
        expect((after.dx - before.dx).abs(), greaterThan(10));
        await tester.pumpAndSettle();
        expect(tester.getCenter(boxOf(colorful)), after);
      });
    }
  });
}
