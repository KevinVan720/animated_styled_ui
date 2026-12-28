import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/moving_list.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/group.dart';

void main() {
  final log = <String>[];
  setUp(log.clear);

  StyledCommand command(
    String label, {
    String? group,
    String? detail,
    List<String> keywords = const [],
    bool enabled = true,
  }) => StyledCommand(
    label: label,
    group: group,
    detail: detail,
    keywords: keywords,
    onPressed: enabled ? () => log.add(label) : null,
  );

  final some = [
    command('New note'),
    command('Remove', enabled: false),
    command('Settings', keywords: ['preferences']),
    command('Weekly report', detail: 'Marketing'),
  ];

  Widget page({
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    StyledThemeData? theme,
    bool disableAnimations = false,
  }) => app(
    direction: direction,
    textScale: textScale,
    theme: theme,
    disableAnimations: disableAnimations,
    StyledButton(
      key: behind,
      onPressed: () => log.add('the page'),
      child: const Text('page'),
    ),
  );

  final field = find.byType(EditableText);
  final surface = find.byType(Surface);

  Future<void> open(
    WidgetTester tester,
    List<StyledCommand> commands, {
    Widget? on,
    String? hintText,
    String? emptyText,
    String? semanticLabel,
    Style? style,
    Style? fieldStyle,
    Style? groupStyle,
    Style? itemStyle,
  }) async {
    await tester.pumpWidget(on ?? page());
    unawaited(
      showStyledCommandPalette(
        context: pageIn(tester),
        commands: commands,
        hintText: hintText,
        emptyText: emptyText,
        semanticLabel: semanticLabel,
        style: style,
        fieldStyle: fieldStyle,
        groupStyle: groupStyle,
        itemStyle: itemStyle,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  /// All rows and titles, from the top to the bottom.
  List<String> rows(WidgetTester tester) {
    final texts = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Text),
    );
    return [for (final text in tester.widgetList<Text>(texts)) text.data!];
  }

  /// The box of a command.
  Part rowOf(WidgetTester tester, String label) => tester.widget<Part>(
    find.ancestor(of: find.text(label), matching: find.byType(Part)).first,
  );

  /// The command that the enter key would do.
  String? active(WidgetTester tester) {
    final found = {
      for (final label in rows(tester).reversed)
        if (rowOf(tester, label) case final row
            when row.states.contains(WidgetState.focused))
          row: label,
    };
    expect(found.length, lessThan(2));
    return found.values.singleOrNull;
  }

  /// Looks at every frame.
  Future<void> watch(
    WidgetTester tester,
    void Function() look, {
    required Future<void> Function() during,
  }) async {
    await during();
    await tester.pump();
    look();
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 8));
      look();
    }
  }

  double top(WidgetTester tester, String label) =>
      tester.getTopLeft(find.text(label)).dy;

  group('It finds a command', () {
    testWidgets('while somebody types, and does it', (tester) async {
      await open(tester, some);
      // The field has the focus already.
      expect(tester.testTextInput.isVisible, isTrue);
      expect(rows(tester), [
        'New note',
        'Remove',
        'Settings',
        'Weekly report',
        'Marketing',
      ]);
      expect(active(tester), 'New note');
      await type(tester, 'set');
      expect(rows(tester), ['Settings']);
      expect(active(tester), 'Settings');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['Settings']);
      expect(surface, findsNothing);
    });

    testWidgets('by other words, too', (tester) async {
      await open(tester, [...some, command('Dark mode', group: 'Look')]);
      for (final (text, label) in [
        ('pref', 'Settings'),
        ('marketing', 'Weekly report'),
        ('look', 'Dark mode'),
      ]) {
        await type(tester, text);
        expect(active(tester), label);
      }
    });

    testWidgets('or says that there is none', (tester) async {
      await open(tester, some);
      await type(tester, 'xyz');
      expect(find.text('No results'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(surface, findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);

      await open(tester, some, emptyText: 'Nothing there');
      expect(find.text('Nothing there'), findsNothing);
      await type(tester, 'xyz');
      expect(find.text('Nothing there'), findsOne);
      await type(tester, 'new');
      expect(find.text('Nothing there'), findsNothing);
      expect(active(tester), 'New note');
    });

    testWidgets('with the action key of a phone', (tester) async {
      await open(tester, some);
      await type(tester, 'set');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(log, ['Settings']);
    });

    testWidgets('but not with the key that ends a word of an input method', (
      tester,
    ) async {
      await open(tester, [command('日本語')]);
      Future<void> write(String text, TextRange composing) {
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
            composing: composing,
          ),
        );
        return tester.pumpAndSettle();
      }

      await write('日本', const TextRange(start: 0, end: 2));
      expect(active(tester), '日本語');
      for (final enter in [
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.numpadEnter,
      ]) {
        // The input method still gets it.
        expect(await tester.sendKeyEvent(enter), isFalse);
        await tester.pumpAndSettle();
        expect(log, isEmpty);
      }
      await write('日本', TextRange.empty);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['日本語']);
    });
  });

  testWidgets('The arrow keys go through what can be done', (tester) async {
    await open(tester, some);
    for (final (key, label) in [
      (LogicalKeyboardKey.arrowDown, 'Settings'),
      (LogicalKeyboardKey.arrowDown, 'Weekly report'),
      (LogicalKeyboardKey.arrowDown, 'New note'),
      (LogicalKeyboardKey.arrowUp, 'Weekly report'),
    ]) {
      await tester.pressKey(key);
      expect(active(tester), label);
    }
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['Weekly report']);
  });

  testWidgets('A mouse and a finger work, too', (tester) async {
    await open(tester, some);
    await tester.tap(find.text('Remove'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(log, isEmpty);
    // The keys still work after that.
    expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
    final mouse = await tester.hover(find.text('Settings'));
    await mouse.moveBy(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(active(tester), 'Settings');
    await tester.tap(find.text('Weekly report'));
    await tester.pumpAndSettle();
    expect(log, ['Weekly report']);
  });

  testWidgets('It closes before the command does something', (tester) async {
    final isCurrent = <bool>[];
    await tester.pumpWidget(page());
    final context = pageIn(tester);
    unawaited(
      showStyledCommandPalette(
        context: context,
        commands: [
          StyledCommand(
            label: 'Go',
            onPressed: () => isCurrent.add(ModalRoute.of(context)!.isCurrent),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    // Somebody holds the key for too long.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(isCurrent, [true]);
    expect(find.text('page'), findsOne);
  });

  testWidgets('It closes without doing anything', (tester) async {
    for (final close in [
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      () => tester.tapAt(const Offset(5, 5)),
    ]) {
      await tester.pumpWidget(page());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await open(tester, some);
      await close();
      await tester.pumpAndSettle();
      expect(surface, findsNothing);
      expect(log, isEmpty);
      // The focus is back where it was.
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['the page']);
      log.clear();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Its groups have a title', (tester) async {
    await open(tester, [
      command('Search'),
      command('Alpha', group: 'Letters'),
      command('One', group: 'Numbers'),
      command('Beta', group: 'Letters'),
    ]);
    expect(rows(tester), [
      'Search',
      'Letters',
      'Alpha',
      'Beta',
      'Numbers',
      'One',
    ]);
    await type(tester, 'one');
    expect(rows(tester), ['Numbers', 'One']);
  });

  testWidgets('Two commands can have the same text', (tester) async {
    await open(tester, [
      command('Report', detail: 'One'),
      command('Report', detail: 'Two'),
    ]);
    await type(tester, 'report');
    expect(find.text('Report'), findsNWidgets(2));
    await type(tester, 'two');
    expect(rows(tester), ['Report', 'Two']);
  });

  group('Everything moves to its place', () {
    final letters = [
      for (final letter in 'abcdefgh'.split('')) command('$letter$letter'),
    ];

    /// Lets this happen, and looks at each frame.
    double height(WidgetTester tester) => tester.getSize(surface).height;

    testWidgets('if there are fewer rows, and again if there are more', (
      tester,
    ) async {
      await open(tester, letters);
      final (first, last) = (top(tester, 'aa'), top(tester, 'gg'));
      final all = height(tester);
      expect(last - first, greaterThan(200));

      for (final (text, start, end, isLower) in [
        ('g', last, first, true),
        ('', first, last, false),
      ]) {
        final places = <double>[], heights = <double>[];
        await watch(tester, during: () => tester.enterText(field, text), () {
          places.add(top(tester, 'gg'));
          heights.add(height(tester));
        });
        expect(places.first, moreOrLessEquals(start));
        expect(places.last, moreOrLessEquals(end));
        expect(heights.first, moreOrLessEquals(isLower ? all : heights.first));
        for (final numbers in [places, heights]) {
          for (var i = 1; i < numbers.length; i++) {
            final step = numbers[i] - numbers[i - 1];
            expect(isLower ? -step : step, inInclusiveRange(-0.01, 45));
          }
        }
        // The field never moves.
        expect(tester.getTopLeft(surface).dy, 90);
      }
      expect(height(tester), all);
    });

    testWidgets('also if somebody is still typing', (tester) async {
      await open(tester, letters);
      await tester.enterText(field, 'g');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final before = (top(tester, 'gg'), height(tester));
      await tester.enterText(field, '');
      await tester.pump();
      expect(top(tester, 'gg'), moreOrLessEquals(before.$1));
      expect(height(tester), moreOrLessEquals(before.$2));
      await tester.pumpAndSettle();
    });

    testWidgets('and what is new fades in', (tester) async {
      bool fadesIn(String label) => tester
          .widget<StyledContainer>(
            find
                .descendant(
                  of: find.ancestor(
                    of: find.text(label),
                    matching: find.byType(MovingListRow),
                  ),
                  matching: find.byType(StyledContainer),
                )
                .first,
          )
          .startsHidden;
      await open(tester, [
        for (var i = 0; i < 40; i++) command('Row $i'),
        command('Last'),
      ]);
      // At the start, everything opens together.
      expect(fadesIn('Row 0'), isFalse);
      // Whoever scrolls sees them at once.
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
      expect(fadesIn('Row 14'), isFalse);
      await tester.pumpAndSettle();
      await type(tester, 'last');
      await tester.enterText(field, '');
      await tester.pump();
      expect(fadesIn('Row 0'), isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('and a finger gets what is below it', (tester) async {
      await open(tester, letters);
      final first = tester.getCenter(find.text('aa'));
      await tester.enterText(field, 'g');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final way = tester.getCenter(find.text('gg'));
      expect(way.dy, greaterThan(first.dy + 40));
      // It isn't there yet.
      await tester.tapAt(first);
      expect(log, isEmpty);
      await tester.tapAt(way);
      await tester.pumpAndSettle();
      expect(log, ['gg']);
    });

    testWidgets('but not for whoever wants less motion', (tester) async {
      tester.wantLessMotion();
      await open(tester, letters);
      final first = top(tester, 'aa');
      await tester.enterText(field, 'g');
      await tester.pump();
      expect(top(tester, 'gg'), first);
      final low = height(tester);
      await tester.pumpAndSettle();
      expect(height(tester), low);
    });

    testWidgets('from the top of the list, if it was scrolled', (tester) async {
      final many = [
        for (var i = 0; i < 60; i++) command('Row $i', keywords: ['all']),
        command('Last'),
      ];
      await open(tester, many);
      // To the last one.
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(active(tester), 'Last');
      expect(find.text('Row 0'), findsNothing);
      final before = top(tester, 'Row 59');
      final places = <double>[];
      await watch(
        tester,
        during: () => tester.enterText(field, 'row'),
        () => places.add(top(tester, 'Row 0')),
      );
      // It is new, so it is there at once, and stays there.
      expect(places.toSet(), {places.last});
      expect(before, greaterThan(places.last));
      expect(active(tester), 'Row 0');
    });
  });

  testWidgets('Each part has a style of its own', (tester) async {
    await open(
      tester,
      [command('Alpha', group: 'Letters')],
      on: page(
        theme: const StyledThemeData(
          commandPalette: Style(color: yellow, maxWidth: 300),
          commandField: Style(minHeight: 70),
          commandGroup: Style(textStyle: TextStyle(color: red)),
          menuItem: Style(minHeight: 60),
        ),
      ),
      style: const Style(
        color: blue,
        textStyle: TextStyle(color: paper),
      ),
      fieldStyle: const Style(color: green),
      groupStyle: const Style(textStyle: TextStyle(fontSize: 20)),
      itemStyle: const Style(color: red),
    );
    expect(tester.widget<Surface>(surface).look.color, blue);
    expect(tester.getSize(surface).width, 300);
    final box = tester.widget<Part>(
      find.ancestor(of: field, matching: find.byType(Part)).first,
    );
    expect((box.look.color, box.look.minHeight), (green, 70));
    final title = tester.textStyleOf('Letters');
    expect((title.color, title.fontSize), (red, 20));
    final row = rowOf(tester, 'Alpha').look;
    expect((row.color, row.minHeight), (red, 60));
  });

  testWidgets('It is easy to read on any color', (tester) async {
    for (final color in [paper, ink, blue, yellow, green, red]) {
      await open(
        tester,
        [command('Report', detail: 'Marketing', group: 'Tasks')],
        style: Style(color: color),
        hintText: 'Find something',
      );
      for (final text in ['Report', 'Marketing', 'Tasks', 'Find something']) {
        final written = Color.alphaBlend(
          tester.textStyleOf(text).color!,
          color,
        );
        expect(
          contrast(written, color),
          greaterThanOrEqualTo(4.4),
          reason: '$text on $color',
        );
      }
      await tester.pressKey(LogicalKeyboardKey.escape);
    }
  });

  for (final direction in TextDirection.values) {
    testWidgets('With large letters, the detail is below, ${direction.name}', (
      tester,
    ) async {
      tester.resize(const Size(320, 700));
      await open(tester, [
        command('Weekly report', detail: 'Marketing'),
      ], on: page(direction: direction, textScale: 2));
      final label = tester.getRect(find.text('Weekly report'));
      final detail = tester.getRect(find.text('Marketing'));
      expect(detail.top, greaterThanOrEqualTo(label.bottom));
      direction == TextDirection.ltr
          ? expect(detail.left, label.left)
          : expect(detail.right, label.right);
    });
  }

  testWidgets('It stays above the keyboard of a phone', (tester) async {
    tester.resize(const Size(400, 800));
    await open(tester, [for (var i = 0; i < 30; i++) command('Row $i')]);
    expect(tester.getTopLeft(surface).dy, 120);
    expect(tester.getSize(surface).height, 440);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 400 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(surface).dy, 60);
    expect(tester.getBottomLeft(surface).dy, 384);
  });

  testWidgets('A screen reader knows what everything is', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, [
      StyledCommand(
        label: 'New note',
        group: 'Notes',
        shortcut: const SingleActivator(LogicalKeyboardKey.keyN, control: true),
        onPressed: () => log.add('new'),
      ),
      command('Remove', group: 'Notes', enabled: false),
    ], hintText: 'What do you want to do?');
    expect(find.semantics.byLabel('Commands'), findsOne);
    expect(
      tester.heard('What do you want to do?'),
      isSemantics(isTextField: true, isFocused: true),
    );
    expect(tester.heard('Notes'), isSemantics(isHeader: true));
    final row = tester.heard(RegExp('^New note'));
    expect(
      row,
      isSemantics(
        label: 'New note\nCtrl+N',
        isButton: true,
        isSelected: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(tester.heard('Remove'), isSemantics(isEnabled: false));
    // The page behind it is out of reach.
    expect(find.semantics.byLabel('page'), findsNothing);
    tester.semantics.tap(find.semantics.byLabel(RegExp('^New note')));
    await tester.pumpAndSettle();
    expect(log, ['new']);

    await open(tester, some, semanticLabel: 'Actions');
    expect(find.semantics.byLabel('Actions'), findsOne);
    expect(find.semantics.byLabel('Commands'), findsNothing);
    semantics.dispose();
  });

  group('It can also be', () {
    testWidgets('in a sheet', (tester) async {
      await tester.pumpWidget(page());
      unawaited(
        showStyledBottomSheet<void>(
          context: pageIn(tester),
          isScrollable: false,
          builder: (context) => StyledCommandPalette(
            commands: some,
            autofocus: true,
            onSelected: (command) {
              Navigator.pop(context);
              command.onPressed!();
              log.add('chosen');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await type(tester, 'set');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['Settings', 'chosen']);
      expect(surface, findsNothing);
    });

    testWidgets('on a page, where it does something at once', (tester) async {
      await tester.pumpWidget(
        app(
          SingleChildScrollView(
            child: StyledCommandPalette(commands: some, semanticLabel: 'Tools'),
          ),
        ),
      );
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(log, ['Settings']);
      await type(tester, 'new');
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['Settings', 'New note']);
      // It is still there.
      expect(rows(tester), ['New note']);
    });

    testWidgets('on a page that changes', (tester) async {
      Widget build(List<String> labels) => app(
        StyledCommandPalette(
          commands: [for (final label in labels) command(label)],
        ),
      );
      await tester.pumpWidget(build(['Alpha', 'Beta', 'Gamma']));
      final row = tester.element(find.text('Gamma'));
      final before = tester.getTopLeft(find.text('Gamma')).dy;
      // The same ones again.
      await tester.pumpWidget(build(['Alpha', 'Beta', 'Gamma']));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(build(['Gamma', 'Delta']));
      expect(tester.element(find.text('Gamma')), same(row));
      expect(tester.getTopLeft(find.text('Gamma')).dy, before);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Gamma')).dy, lessThan(before));
      expect(rows(tester), ['Gamma', 'Delta']);
      await tester.pumpWidget(build(const []));
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOne);
      await tester.pumpWidget(build(['Alpha']));
      await tester.pumpAndSettle();
      expect(rows(tester), ['Alpha']);
    });

    testWidgets('where there is no limit', (tester) async {
      final palette = StyledCommandPalette(commands: some);
      for (final page in [
        Row(children: [palette]),
        IntrinsicWidth(child: palette),
        IntrinsicHeight(child: Row(children: [palette])),
        Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          children: [
            TableRow(children: [palette]),
          ],
        ),
      ]) {
        await tester.pumpWidget(app(page));
        expect(tester.getSize(find.byType(StyledCommandPalette)).width, 240);
        // Every command can be seen.
        expect(rows(tester), hasLength(5));
        final list = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        );
        expect(tester.state<ScrollableState>(list).position.maxScrollExtent, 0);
      }
    });
  });

  group('If the app changes its commands', () {
    Widget build(List<StyledCommand> commands) => app(
      SizedBox(
        height: 300,
        child: StyledCommandPalette(commands: commands, autofocus: true),
      ),
    );
    Future<void> show(WidgetTester tester, List<StyledCommand> commands) async {
      await tester.pumpWidget(build(commands));
      await tester.pumpAndSettle();
    }

    testWidgets('there is always one for the enter key', (tester) async {
      final off = command('Beta', enabled: false);
      final [a, b, c, d] = [
        for (final label in ['Alpha', 'Beta', 'Gamma', 'Delta']) command(label),
      ];
      for (final (before, last, after, active_) in [
        // There are fewer.
        ([a, b, c, d], 'Delta', [a, b], 'Beta'),
        ([a, b, c, d], 'Beta', [a, c, d], 'Gamma'),
        ([a, b, c, d], 'Delta', [off, d], 'Delta'),
        // It is still there, but not at the same place.
        ([a, b, c], 'Beta', [c, a, b], 'Beta'),
        // It can't be used any more.
        ([a, b, c], 'Beta', [a, off, c], 'Gamma'),
        ([a, b], 'Beta', [a, off], 'Alpha'),
        // It is the same one.
        ([a, b, c], 'Beta', [a, b, c, d], 'Beta'),
        ([a, b, c], 'Beta', [a, b], 'Beta'),
        ([off, c], 'Gamma', [b, c], 'Gamma'),
        // The first ones come later.
        (<StyledCommand>[], null, [off, c], 'Gamma'),
      ]) {
        final what = '$before, $last, $after';
        log.clear();
        await tester.pumpWidget(const SizedBox());
        await show(tester, before);
        while (active(tester) != last) {
          await tester.pressKey(LogicalKeyboardKey.arrowDown);
        }
        await show(tester, after);
        expect(active(tester), active_, reason: what);
        await tester.pressKey(LogicalKeyboardKey.enter);
        expect(log, [active_], reason: what);
      }
    });

    testWidgets('the list goes along with it, and nothing jumps', (
      tester,
    ) async {
      List<StyledCommand> rows(int first, int last) => [
        for (var i = first; i <= last; i++) command('Row $i'),
      ];
      final row = find.textContaining('Row ');
      final before = rows(0, 59);
      for (final (last, after, active_, stays) in [
        // There are fewer after it, or before it.
        (59, rows(0, 57), 57, false),
        (9, rows(4, 59), 9, false),
        // Others come before it. The list scrolls by as much.
        (6, [...rows(100, 103), ...before], 6, true),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await show(tester, before);
        if (last == 59) await tester.pressKey(LogicalKeyboardKey.arrowUp);
        while (active(tester) != 'Row $last') {
          await tester.pressKey(LogicalKeyboardKey.arrowDown);
        }
        final list = tester.getRect(find.byType(ListView));
        Map<String, double> places() => {
          for (final text in tester.widgetList<Text>(row))
            if (tester.getRect(find.byWidget(text)) case final rect
                when list.overlaps(rect))
              text.data!: rect.top,
        };
        var now = places();
        final atFirst = now;
        await watch(tester, during: () => tester.pumpWidget(build(after)), () {
          final next = places();
          for (final MapEntry(key: row, value: top) in next.entries) {
            expect(top, closeTo(now[row] ?? top, 20), reason: row);
          }
          now = next;
        });
        expect(active(tester), 'Row $active_');
        final its = tester.getRect(find.text('Row $active_'));
        expect(list.expandToInclude(its), list);
        expect(mapEquals(now, atFirst), stays);
      }
    });

    testWidgets('the list stays where somebody has scrolled it', (
      tester,
    ) async {
      List<StyledCommand> rows(int count) => [
        for (var i = 0; i < count; i++) command('Row $i'),
      ];
      await show(tester, rows(60));
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(find.text('Row 0'), findsNothing);
      final row = find.textContaining('Row').first;
      final name = tester.widget<Text>(row).data!;
      final before = top(tester, name);
      for (final count in [60, 61]) {
        await show(tester, rows(count));
        expect(top(tester, name), before);
      }
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(active(tester), 'Row 1');
    });
  });

  group('A shortcut opens it', () {
    Widget build({
      List<ShortcutActivator>? shortcuts,
      FutureOr<void> Function()? onOpen,
      Widget child = const Text('page', key: behind),
      bool isWholeApp = true,
    }) {
      final page = Builder(
        builder: (context) {
          FutureOr<void> open() =>
              showStyledCommandPalette(context: context, commands: some);
          return shortcuts == null
              ? StyledCommandShortcut(onOpen: onOpen ?? open, child: child)
              : StyledCommandShortcut(
                  shortcuts: shortcuts,
                  onOpen: onOpen ?? open,
                  child: child,
                );
        },
      );
      return isWholeApp ? app(page) : page;
    }

    Future<void> press(
      WidgetTester tester,
      LogicalKeyboardKey first,
      LogicalKeyboardKey second,
    ) async {
      await tester.sendKeyDownEvent(first);
      await tester.sendKeyEvent(second);
      await tester.sendKeyUpEvent(first);
      await tester.pumpAndSettle();
    }

    testWidgets('wherever the focus is, but only once', (tester) async {
      await tester.pumpWidget(build());
      for (final key in [
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.metaLeft,
      ]) {
        await press(tester, key, LogicalKeyboardKey.keyK);
        expect(surface, findsOne);
        await press(tester, key, LogicalKeyboardKey.keyK);
        expect(surface, findsOne);
        await tester.pressKey(LogicalKeyboardKey.escape);
        expect(surface, findsNothing);
      }
      await tester.pressKey(LogicalKeyboardKey.keyK);
      expect(surface, findsNothing);
    });

    testWidgets('but not behind a dialog', (tester) async {
      await tester.pumpWidget(build());
      unawaited(
        showStyledDialog<void>(
          context: pageIn(tester),
          builder: (context) => const Text('a dialog'),
        ),
      );
      await tester.pumpAndSettle();
      await press(
        tester,
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.keyK,
      );
      expect(surface, findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(surface, findsNothing);
    });

    testWidgets('also not behind one that is in front of all pages', (
      tester,
    ) async {
      // Here, the page is in a part of the app that has pages of its own.
      final around = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        app(
          navigator: around,
          isCentered: false,
          Navigator(
            onGenerateRoute: (settings) => StyledPageRoute<void>(
              settings: settings,
              builder: (context) => build(isWholeApp: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> pressShortcut() => press(
        tester,
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.keyK,
      );
      await pressShortcut();
      expect(surface, findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(surface, findsNothing);

      unawaited(
        showStyledDialog<void>(
          context: around.currentContext!,
          builder: (context) => const Text('a dialog'),
        ),
      );
      await tester.pumpAndSettle();
      await pressShortcut();
      expect(surface, findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(surface, findsNothing);
      await pressShortcut();
      expect(surface, findsOne);
    });

    testWidgets('and not in a part of the app that is hidden', (tester) async {
      final log = <String>[];
      Widget page(int index) => app(
        isCentered: false,
        StyledAppShell.branches(
          selectedIndex: index,
          onDestinationSelected: (_) {},
          destinations: const [
            StyledDestination(label: 'One', icon: SizedBox(width: 20)),
            StyledDestination(label: 'Two', icon: SizedBox(width: 20)),
          ],
          branches: [
            for (final name in ['one', 'two'])
              (context) => StyledCommandShortcut(
                onOpen: () => log.add(name),
                child: Text(name),
              ),
          ],
        ),
      );
      Future<void> pressShortcut() => press(
        tester,
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.keyK,
      );
      await tester.pumpWidget(page(0));
      await tester.pumpAndSettle();
      await pressShortcut();
      expect(log, ['one']);
      // Now both of them are there, but only the second one can be seen.
      await tester.pumpWidget(page(1));
      await tester.pumpAndSettle();
      await pressShortcut();
      expect(log, ['one', 'two']);
      await tester.pumpWidget(page(0));
      await tester.pumpAndSettle();
      await pressShortcut();
      expect(log, ['one', 'two', 'one']);
    });

    testWidgets('also another one', (tester) async {
      var count = 0;
      await tester.pumpWidget(
        build(
          shortcuts: const [
            SingleActivator(LogicalKeyboardKey.keyP, control: true),
          ],
          // This doesn't say when it is done.
          onOpen: () => count++,
        ),
      );
      await press(
        tester,
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.keyK,
      );
      expect(count, 0);
      for (var times = 1; times < 3; times++) {
        await press(
          tester,
          LogicalKeyboardKey.controlLeft,
          LogicalKeyboardKey.keyP,
        );
        expect(count, times);
      }
      // It listens no more.
      await tester.pumpWidget(app(const Text('gone')));
      await press(
        tester,
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.keyP,
      );
      expect(count, 2);
    });

    testWidgets('unless a text field needs the same keys', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await tester.pumpWidget(
        build(child: const StyledTextField(initialValue: 'some text')),
      );
      await tester.showKeyboard(field);
      await press(tester, LogicalKeyboardKey.metaLeft, LogicalKeyboardKey.keyK);
      expect(surface, findsOne);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
