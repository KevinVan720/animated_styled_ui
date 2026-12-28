@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core_test/ui_core_test.dart';

import 'support/app.dart';
import 'support/fonts.dart';

/// Every width of a phone with every size of the letters.
final _phones = [
  for (final width in [320.0, 360.0, 402.0])
    for (final textScale in [1.0, 1.5, 2.0]) (width, textScale),
];

void _ignore(Object? value) {}

void main() {
  setUpAll(loadFonts);

  final wide = <String, Widget Function()>{
    'text field': () => const StyledTextField(),
    'search field': () => const StyledSearchField(),
    'select': () => const StyledSelect<int>(
      options: {1: 'One'},
      value: 1,
      onChanged: _ignore,
    ),
    'slider': () => const StyledSlider(value: 0.5, onChanged: _ignore),
    'range slider': () => const StyledRangeSlider(
      values: RawRangeValues(0.3, 0.7),
      onChanged: _ignore,
    ),
    'ruler': () =>
        const StyledRulerPicker(value: 5, min: 0, max: 10, onChanged: _ignore),
    'progress bar': () => const StyledProgressBar(value: 0.5),
    'meter': () => const StyledMeter(value: 0.5),
    'sparkline': () => const StyledSparkline(values: [1, 3, 2]),
    'row of sound bars': () => const StyledSoundBars(
      levels: [0.2, 0.9, 0.4],
      position: Duration(seconds: 1),
      duration: Duration(seconds: 3),
    ),
    'separator': () => const StyledSeparator(),
    'banner': () => const StyledBanner(message: 'Saved'),
    'list tile': () => const StyledListTile(title: Text('Garden')),
    'code block': () => const StyledCodeBlock('flutter run'),
  };
  for (final MapEntry(key: name, value: part) in wide.entries) {
    testWidgets('A $name fills its width', (tester) async {
      final check = DesignFillWidthCheck(
        host: (child) => StyledApp(home: child),
        part: part,
      );
      expect(await check.check(tester), hasNoDesignProblems);
    });
  }

  for (final (name, lines) in [('box', 1), ('text', 3)]) {
    testWidgets('A skeleton of a $name does so, too', (tester) async {
      final check = DesignFillWidthCheck(
        host: (child) => StyledApp(home: child),
        part: () =>
            StyledSkeleton(height: lines == 1 ? 16 : null, lines: lines),
        // What isn't there yet can have another width.
        ofItsOwn: true,
        lines: lines,
      );
      expect(await check.check(tester), hasNoDesignProblems);
    });
  }

  testWidgets('What is only a bar also has a width in a table', (tester) async {
    for (final bar in <Widget>[
      const StyledSkeleton(height: 16),
      const StyledSkeleton(lines: 3),
      const StyledMeter(value: 0.5),
      const StyledProgressBar(value: 0.5),
      const StyledSparkline(values: [1, 3, 2]),
      const StyledSoundBars(
        levels: [0.2, 0.9, 0.4],
        position: Duration(seconds: 1),
        duration: Duration(seconds: 3),
      ),
    ]) {
      double width() => tester.getSize(find.byWidget(bar)).width;
      await tester.pumpWidget(app(Row(children: [bar])));
      final usual = width();
      expect(usual, greaterThan(90));
      await tester.pumpWidget(
        app(
          Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: [
              TableRow(children: [bar, const Text('Lisbon')]),
            ],
          ),
        ),
      );
      expect(width(), usual, reason: '$bar');
    }
  });

  testWidgets('The fonts of an app keep their names', (tester) async {
    TextStyle font(String name) => TextStyle(fontFamily: name);
    await tester.pumpWidget(
      StyledApp(
        theme: StyledThemeData(button: Style(textStyle: font('Of the theme'))),
        home: Column(
          children: [
            const Text(
              'Garden',
              style: TextStyle(
                fontFamily: 'Of a text',
                fontFamilyFallback: ['For other letters'],
              ),
            ),
            const Text(
              'House',
              style: TextStyle(fontFamily: 'Of a package', package: 'fonts'),
            ),
            StyledButton(
              onPressed: () {},
              style: Style(textStyle: font('Of a button')),
              child: const Text('Save'),
            ),
            StyledButton(onPressed: () {}, child: const Text('Close')),
            StyledTextField(
              initialValue: 'Tree',
              style: Style(textStyle: font('Of a field')),
            ),
          ],
        ),
      ),
    );
    const check = DesignFontFamilyCheck(
      families: [
        'Of the theme',
        'Of a text',
        'For other letters',
        'packages/fonts/Of a package',
        'Of a button',
        'Of a field',
      ],
    );
    expect(await tester.runDesignCheck(check), hasNoDesignProblems);
  });

  testWidgets('The buttons of an alert are in one row or in one column', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const names = ['Cancel', 'Discard changes', 'Save the changes'];
    for (final (width, textScale) in [..._phones, (500.0, 1.0)]) {
      tester.resize(Size(width, 900));
      await tester.pumpWidget(
        app(
          key: ValueKey((width, textScale)),
          textScale: textScale,
          fontFamily: 'Roboto',
          Builder(
            builder: (context) => StyledButton(
              onPressed: () => showStyledAlert<void>(
                context: context,
                title: 'Unsaved changes',
                actions: [
                  for (final name in names) StyledAlertAction(label: name),
                ],
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      const check = DesignDialogActionsCheck(actions: names);
      expect(
        await tester.runDesignCheck(check),
        hasNoDesignProblems,
        reason: '$width wide, with letters of $textScale',
      );
    }
    semantics.dispose();
  });

  final fields = <String, Widget Function({String? help, String? error})>{
    'text field': ({help, error}) =>
        StyledTextField(labelText: 'Name', helperText: help, errorText: error),
    'password field': ({help, error}) => StyledPasswordField(
      labelText: 'Password',
      helperText: help,
      errorText: error,
    ),
    'number field': ({help, error}) => StyledNumberField(
      value: 3,
      onChanged: _ignore,
      labelText: 'Guests',
      helperText: help,
      errorText: error,
    ),
    'code field': ({help, error}) =>
        StyledOtpField(labelText: 'Code', helperText: help, errorText: error),
    'combobox': ({help, error}) => StyledCombobox<int>(
      options: const {1: 'One'},
      value: null,
      onChanged: _ignore,
      labelText: 'Room',
      helperText: help,
      errorText: error,
    ),
    'multi-select': ({help, error}) => StyledMultiSelect<int>(
      options: const {1: 'One', 2: 'Two'},
      values: const {1},
      onChanged: _ignore,
      labelText: 'Rooms',
      helperText: help,
      errorText: error,
    ),
    'date field': ({help, error}) => StyledDatePicker(
      value: null,
      onChanged: _ignore,
      labelText: 'Day',
      helperText: help,
      errorText: error,
    ),
    'field with something of an app': ({help, error}) => StyledField(
      labelText: 'Name',
      helperText: help,
      errorText: error,
      child: const StyledTextField(),
    ),
  };
  for (final MapEntry(key: name, value: field) in fields.entries) {
    testWidgets('A $name says what is below it', (tester) async {
      final semantics = tester.ensureSemantics();
      const help = 'Everybody can see this', error = 'This is missing';
      for (final (text, child) in [
        (help, field(help: help)),
        (error, field(error: error)),
      ]) {
        await tester.pumpWidget(app(SizedBox(width: 360, child: child)));
        await tester.pump(const Duration(seconds: 1));
        expect(
          await tester.runDesignCheck(DesignFieldWordsCheck(words: [text])),
          hasNoDesignProblems,
        );
      }
      semantics.dispose();
    });
  }

  // In a browser, a new node would be a new input, and the next letters would
  // be lost.
  for (final MapEntry(key: name, value: field) in <String, Widget>{
    'text field': const StyledTextField(labelText: 'Name'),
    'search field': const StyledSearchField(),
    'password field': const StyledPasswordField(labelText: 'Password'),
    'number field': const StyledNumberField(
      value: null,
      onChanged: _ignore,
      labelText: 'Guests',
    ),
    'combobox': const StyledCombobox<int>(
      options: {1: 'One'},
      value: null,
      onChanged: _ignore,
      labelText: 'Room',
    ),
  }.entries) {
    testWidgets('A $name stays the same one while somebody types', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(SizedBox(width: 300, child: field)));
      await tester.pumpAndSettle();
      const check = DesignFieldNodesCheck();
      final page = tester.element(find.byWidget(field));
      final before = check.read(page);
      await tester.enterText(find.byType(EditableText), '1');
      await tester.pumpAndSettle();
      expect(check.check(before, page), hasNoDesignProblems);
      semantics.dispose();
    });
  }

  for (final (name, width) in [('rail', 800.0), ('drawer', 1300.0)]) {
    testWidgets('A screen reader finds the $name beside a new page', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.resize(Size(width, 700));
      final pages = GlobalKey<NavigatorState>();
      StyledPageRoute<void> page(String text) =>
          StyledPageRoute(builder: (context) => Text(text));
      await tester.pumpWidget(
        StyledApp(
          home: StyledAppShell(
            selectedIndex: 0,
            onDestinationSelected: _ignore,
            destinations: const [
              StyledDestination(label: 'Home', icon: Text('h')),
              StyledDestination(label: 'Saved', icon: Text('s')),
            ],
            body: Navigator(
              key: pages,
              onGenerateRoute: (_) => page('The first page'),
            ),
          ),
        ),
      );
      pages.currentState!.push(page('The new page')).ignore();
      await tester.pumpAndSettle();
      expect(find.text('The new page'), findsOneWidget);
      expect(
        const DesignNavigationCheck().check(
          tester.element(find.byType(StyledApp)),
          destinations: ['Home', 'Saved'],
        ),
        hasNoDesignProblems,
      );
      semantics.dispose();
    });
  }

  testWidgets('Everybody can see the dots of all pages', (tester) async {
    for (final brightness in Brightness.values) {
      for (final accent in [null, blue, yellow]) {
        await tester.pumpWidget(
          RepaintBoundary(
            child: StyledApp(
              key: ValueKey((brightness, accent)),
              brightness: brightness,
              theme: StyledThemeData(accentColor: accent),
              home: const Center(
                child: StyledPageDots(
                  page: 1,
                  pageCount: 5,
                  onPageChanged: _ignore,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final report = await tester.runDesignCheck(
          const DesignPageDotsCheck(dots: StyledPageDots),
        );
        final reason = '$brightness, $accent';
        expect(report, hasNoDesignProblems, reason: reason);
        expect(report.advisories, hasLength(5), reason: reason);
      }
    }
  });

  for (final direction in TextDirection.values) {
    for (final axis in Axis.values) {
      testWidgets('The arrow keys choose in a ${axis.name} radio group, '
          '${direction.name}', (tester) async {
        final semantics = tester.ensureSemantics();
        final before = FocusNode();
        addTearDown(before.dispose);
        const group = Key('group');
        await tester.pumpWidget(
          app(
            direction: direction,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Focus(focusNode: before, child: const Text('Before')),
                Keeper(
                  'c',
                  key: group,
                  builder: (value, onChanged) => StyledRadioGroup(
                    direction: axis,
                    options: const {'a': 'A', 'b': 'B', 'c': 'C', 'd': 'D'},
                    isOptionEnabled: (value) => value != 'b',
                    value: value,
                    onChanged: onChanged,
                  ),
                ),
                const Focus(child: Text('After')),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        final report = await const DesignRadioGroupCheck().check(
          tester.element(find.byKey(group)),
          before: before,
          sendKeyEvent: tester.sendKeyEvent,
          pump: tester.pump,
        );
        expect(report, hasNoDesignProblems);
        semantics.dispose();
      });
    }
  }

  testWidgets('Nobody takes a warning for an error', (tester) async {
    for (final brightness in Brightness.values) {
      late BaseLook base;
      await tester.pumpWidget(
        StyledApp(
          key: ValueKey(brightness),
          brightness: brightness,
          theme: const StyledThemeData(accentColor: blue),
          home: Builder(
            builder: (context) {
              base = BaseLook.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      const tones = [
        StyledTone.info,
        StyledTone.success,
        StyledTone.warning,
        StyledTone.error,
      ];
      DesignToneSet all(String name, Color Function(StyledTone tone) of) =>
          DesignToneSet(
            palette: name,
            brightness: brightness,
            tones: {for (final tone in tones) tone.name: of(tone)},
          );
      expect(
        const DesignToneCheck().check([
          all('boxes', base.toneColor),
          all('texts', base.toneText),
        ]),
        hasNoDesignProblems,
      );
    }
  });

  testWidgets('The field of the command palette stays where it is', (
    tester,
  ) async {
    tester.resize(const Size(1440, 900));
    await tester.pumpWidget(
      StyledApp(
        home: Center(
          child: Builder(
            builder: (context) => StyledButton(
              onPressed: () => showStyledCommandPalette(
                context: context,
                commands: [
                  for (var number = 0; number < 12; number++)
                    StyledCommand(label: 'Command $number', onPressed: () {}),
                ],
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(
      await tester.runDesignCheck(
        const DesignPaletteFieldCheck(queries: ['11', 'zzzz']),
      ),
      hasNoDesignProblems,
    );
  });

  testWidgets('Beside a drawer, there is always some of the page', (
    tester,
  ) async {
    const page = Key('page');
    for (final (width, textScale) in _phones) {
      tester.resize(Size(width, 800));
      await tester.pumpWidget(
        app(
          key: ValueKey((width, textScale)),
          textScale: textScale,
          fontFamily: 'Roboto',
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StyledNavigationDrawer(
                selectedIndex: 0,
                onDestinationSelected: _ignore,
                destinations: const [
                  StyledDestination(
                    label: 'Shared with everyone',
                    icon: Text('s'),
                  ),
                  StyledDestination(label: 'Notifications', icon: Text('n')),
                ],
              ),
              const Expanded(child: SizedBox.expand(key: page)),
            ],
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(page)).width,
        greaterThanOrEqualTo(56),
        reason: '$width wide, with letters of $textScale',
      );
    }
  });

  testWidgets('Beside a side sheet, there is enough space to close it', (
    tester,
  ) async {
    for (final (width, textScale) in _phones) {
      tester.resize(Size(width, 800));
      await tester.pumpWidget(
        app(
          key: ValueKey((width, textScale)),
          textScale: textScale,
          fontFamily: 'Roboto',
          Builder(
            builder: (context) => StyledButton(
              onPressed: () => showStyledSideSheet<void>(
                context: context,
                title: 'Details of the file',
                builder: (context) => const Text('Last change: yesterday'),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Last change: yesterday'), findsOneWidget);
      await tester.tapAt(const Offset(55, 400));
      await tester.pumpAndSettle();
      expect(
        find.text('Last change: yesterday'),
        findsNothing,
        reason: '$width wide, with letters of $textScale',
      );
    }
  });
}
