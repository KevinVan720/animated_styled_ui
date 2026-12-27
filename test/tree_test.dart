import 'dart:math' show max, min;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

/// Folders, and what is in them.
const _folders = {
  'Files': ['Notes', 'Maps'],
  'Notes': ['June', 'July'],
  'Shared': ['Photos'],
};

void main() {
  /// What somebody has tapped, and what was open after each change.
  final taps = <String>[];
  final changes = <Set<String>>[];
  setUp(() {
    taps.clear();
    changes.clear();
  });

  /// The tree alone, without an app around it.
  StyledTree<String> treeOf({
    Map<String, List<String>> folders = _folders,
    List<String> roots = const ['Files', 'Shared', 'Trash'],
    Set<String>? expanded,
    Set<String> initiallyExpanded = const {},
    String? selected,
    bool canActivate = true,
    double indent = 16,
    Style? itemStyle,
    String? semanticLabel,
  }) => StyledTree<String>(
    roots: roots,
    childrenOf: (item) => folders[item] ?? const [],
    labelOf: (item) => item,
    expanded: expanded,
    initiallyExpanded: initiallyExpanded,
    onExpansionChanged: changes.add,
    selected: selected,
    onActivate: canActivate ? taps.add : null,
    indent: indent,
    itemStyle: itemStyle,
    semanticLabel: semanticLabel,
  );

  Widget show(
    Widget tree, {
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    StyledThemeData? theme,
  }) => app(
    direction: direction,
    textScale: textScale,
    theme: theme,
    SizedBox(width: 300, child: tree),
  );

  final tree = find.byType(StyledTree<String>);

  /// Everything that somebody can see, from top to bottom.
  List<String> shown(WidgetTester tester) {
    final texts = find.descendant(of: tree, matching: find.byType(Text));
    final places = {
      for (final text in texts.hitTestable().evaluate())
        (text.widget as Text).data!: tester
            .getCenter(find.byWidget(text.widget))
            .dy,
    };
    return places.keys.toList()
      ..sort((a, b) => places[a]!.compareTo(places[b]!));
  }

  double placeOf(WidgetTester tester, String name) =>
      tester.getTopLeft(find.text(name)).dy - tester.getTopLeft(tree).dy;

  Finder arrowOf(String name) => find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(Row)).first,
    matching: find.byWidgetPredicate(
      (widget) => widget is StyledGlyph && widget.role == RawGlyph.expand,
    ),
  );

  /// The style of the box around something. It may still be on its way there.
  Style boxAround(WidgetTester tester, Finder finder) => tester
      .widget<StyledContainer>(
        find.ancestor(of: finder, matching: find.byType(StyledContainer)).first,
      )
      .style;

  /// The same for the box of an item.
  Style itemOf(WidgetTester tester, String name) =>
      boxAround(tester, find.text(name));

  /// The name of the item with the focus.
  String? focused() {
    final context = FocusManager.instance.primaryFocus?.context;
    String? name;
    void look(Element element) {
      if (element.widget case Text(:final data?)) name ??= data;
      element.visitChildren(look);
    }

    if (context != null &&
        context.findAncestorWidgetOfExactType<Row>() == null) {
      if (context.findAncestorWidgetOfExactType<StyledTree<String>>() != null) {
        (context as Element).visitChildren(look);
      }
    }
    return name;
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  testWidgets('A tap on a branch opens and closes it', (tester) async {
    await tester.pumpWidget(show(treeOf()));
    expect(shown(tester), ['Files', 'Shared', 'Trash']);
    await tester.tap(find.text('Files'));
    await tester.pumpAndSettle();
    expect(shown(tester), ['Files', 'Notes', 'Maps', 'Shared', 'Trash']);
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('June'));
    await tester.pumpAndSettle();
    expect(shown(tester), [
      ...['Files', 'Notes', 'June', 'July', 'Maps', 'Shared', 'Trash'],
    ]);
    // What was open in it is still open after that.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();
      expect(shown(tester), hasLength(i == 0 ? 3 : 7));
    }
    expect(taps, ['Files', 'Notes', 'June', 'Files', 'Files']);
    expect(changes, [
      {'Files'},
      {'Files', 'Notes'},
      {'Notes'},
      {'Files', 'Notes'},
    ]);
  });

  testWidgets('A tap on the arrow only opens or closes a branch', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      changes.clear();
      await tester.pumpWidget(show(treeOf(), direction: direction));
      final side = direction == TextDirection.ltr ? 1.0 : -1.0;
      Offset cornerOf(String name) {
        final row = tester.getRect(
          find.ancestor(of: find.text(name), matching: find.byType(Row)).first,
        );
        return side > 0 ? row.topLeft : row.topRight;
      }

      await tester.tap(arrowOf('Files'));
      await tester.pumpAndSettle();
      expect(changes, [
        {'Files'},
      ]);
      // A finger can also be beside it, up to the edges of the item.
      await tester.tapAt(cornerOf('Notes') + Offset(side * -7, -5));
      await tester.pumpAndSettle();
      expect(changes.last, {'Files', 'Notes'});
      expect(taps, isEmpty);
      // The space before that belongs to the whole item, like the name.
      await tester.tapAt(cornerOf('Notes') + Offset(side * -20, 0));
      await tester.pumpAndSettle();
      expect(changes.last, {'Files'});
      expect(taps, ['Notes']);
      // There is no arrow here.
      await tester.tapAt(cornerOf('Maps') + Offset(side * 5, 5));
      expect(taps, ['Notes', 'Maps']);
      taps.clear();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('A branch opens smoothly, and its arrow turns', (tester) async {
    await showFilmed(tester, treeOf());
    double turns() => boxAround(tester, arrowOf('Files')).turns!;
    expect(turns(), -0.25);
    for (final isOpen in [true, false]) {
      final before = placeOf(tester, 'Shared');
      var last = before;
      final change = await film(
        tester,
        () => tester.tap(find.text('Files')),
        onFrame: (_) {
          final place = placeOf(tester, 'Shared');
          expect(
            (place - last) * (isOpen ? 1 : -1),
            inInclusiveRange(-0.01, 20),
          );
          last = place;
        },
      );
      expectSmooth(change, isOpen ? 'It opens' : 'It closes');
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Shared') - before, isOpen ? 80 : -80);
      expect(turns(), isOpen ? 0 : -0.25);
    }
  });

  testWidgets('The arrow keys go through the items', (tester) async {
    await tester.pumpWidget(show(treeOf()));
    await press(tester, LogicalKeyboardKey.tab);
    expect(focused(), 'Files');
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(), 'Shared');
    await press(tester, LogicalKeyboardKey.end);
    expect(focused(), 'Trash');
    // There is nothing below it, and nothing in it.
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(focused(), 'Trash');
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focused(), 'Files');
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(shown(tester), ['Files', 'Notes', 'Maps', 'Shared', 'Trash']);
    expect(focused(), 'Files');
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focused(), 'Notes');
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(), 'Maps');
    // First back to the branch, then that closes.
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(focused(), 'Files');
    expect(shown(tester), hasLength(5));
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(shown(tester), hasLength(3));
    expect(focused(), 'Files');
    expect(taps, isEmpty);
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.space);
    expect(taps, ['Files', 'Files']);
    expect(shown(tester), hasLength(3));
    // All of its neighbors open, too.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit8, character: '*');
    await tester.pumpAndSettle();
    expect(shown(tester), [
      ...['Files', 'Notes', 'Maps', 'Shared', 'Photos', 'Trash'],
    ]);
  });

  testWidgets('From right to left, the arrow keys are the other way around', (
    tester,
  ) async {
    await tester.pumpWidget(show(treeOf(), direction: TextDirection.rtl));
    await press(tester, LogicalKeyboardKey.tab);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(shown(tester), hasLength(3));
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(shown(tester), hasLength(5));
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(focused(), 'Notes');
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focused(), 'Files');
    // Both start at the right.
    final all = tester.getRect(tree);
    expect(tester.getTopRight(arrowOf('Files')).dx, all.right - 8);
    expect(tester.getTopRight(arrowOf('Notes')).dx, all.right - 8 - 16);
  });

  testWidgets('Quick keys', (tester) async {
    await tester.pumpWidget(show(treeOf()));
    await press(tester, LogicalKeyboardKey.tab);
    // The second one is there before the next frame.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(shown(tester), hasLength(5));
    expect(focused(), 'Notes');
    // A key that stays down goes on and on.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
    for (final name in ['Maps', 'Shared', 'Trash']) {
      await tester.pump();
      expect(focused(), name);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(focused(), 'Trash');
  });

  testWidgets('Keys with Alt, Control or Command belong to the app', (
    tester,
  ) async {
    final keys = <LogicalKeyboardKey>[];
    var isTaken = true;
    await tester.pumpWidget(
      Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          keys.add(event.logicalKey);
          return isTaken ? KeyEventResult.handled : KeyEventResult.ignored;
        },
        child: show(treeOf(initiallyExpanded: const {'Files'})),
      ),
    );
    await press(tester, LogicalKeyboardKey.tab);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(), 'Notes');
    for (final key in [
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.metaLeft,
    ]) {
      await tester.sendKeyDownEvent(key);
      keys.clear();
      for (isTaken in [true, false]) {
        // If the app doesn't take it, a browser gets it.
        for (final other in [
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.end,
          LogicalKeyboardKey.enter,
        ]) {
          expect(await tester.sendKeyDownEvent(other), isTaken);
          await tester.sendKeyUpEvent(other);
          expect(keys.removeLast(), other);
        }
      }
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
      expect(focused(), 'Notes');
      expect(shown(tester), hasLength(5));
      expect(taps, isEmpty);
    }
  });

  testWidgets('For the tab key, the tree is one thing', (tester) async {
    final before = FocusNode(), after = FocusNode();
    addTearDown(before.dispose);
    addTearDown(after.dispose);
    Widget page({String? selected}) => app(
      Column(
        children: [
          Focus(focusNode: before, child: const Text('before')),
          SizedBox(
            width: 300,
            child: treeOf(
              selected: selected,
              initiallyExpanded: const {'Files', 'Shared'},
            ),
          ),
          Focus(focusNode: after, child: const Text('after')),
        ],
      ),
    );
    await tester.pumpWidget(page());
    before.requestFocus();
    await press(tester, LogicalKeyboardKey.tab);
    expect(focused(), 'Files');
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.tab);
    expect(after.hasPrimaryFocus, true);
    // Back to where somebody has been.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(tester, LogicalKeyboardKey.tab);
    expect(focused(), 'Maps');
    await press(tester, LogicalKeyboardKey.tab);
    expect(before.hasPrimaryFocus, true);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    // Or to the one that is chosen.
    await tester.pumpWidget(page(selected: 'Photos'));
    await press(tester, LogicalKeyboardKey.tab);
    expect(focused(), 'Photos');
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focused(), 'Shared');
    await press(tester, LogicalKeyboardKey.tab);
    expect(after.hasPrimaryFocus, true);
  });

  testWidgets('The tab key leaves the tree from everywhere', (tester) async {
    final before = FocusNode(), after = FocusNode();
    addTearDown(before.dispose);
    addTearDown(after.dispose);
    Widget page([List<String> roots = const ['Files', 'Shared', 'Trash']]) =>
        app(
          Column(
            children: [
              Focus(focusNode: before, child: const Text('before')),
              SizedBox(width: 300, child: treeOf(roots: roots)),
              Focus(focusNode: after, child: const Text('after')),
            ],
          ),
        );
    Future<void> leave() async {
      final name = focused();
      await press(tester, LogicalKeyboardKey.tab);
      expect(after.hasPrimaryFocus, true);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(tester, LogicalKeyboardKey.tab);
      expect(focused(), name);
      await press(tester, LogicalKeyboardKey.tab);
      expect(before.hasPrimaryFocus, true);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await press(tester, LogicalKeyboardKey.tab);
      expect(focused(), name);
    }

    await tester.pumpWidget(page());
    before.requestFocus();
    await press(tester, LogicalKeyboardKey.tab);
    await press(tester, LogicalKeyboardKey.end);
    expect(focused(), 'Trash');
    // It is gone, and the one before it has the focus instead.
    await tester.pumpWidget(page(const ['Files', 'Shared']));
    await tester.pumpAndSettle();
    expect(focused(), 'Shared');
    await leave();
    // A mouse has gone to another one, but not by a tap on its name.
    await tester.tap(arrowOf('Files'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(focused(), 'Files');
    await leave();
    final mouse = await tester.startGesture(
      tester.getCenter(find.text('Maps')),
      kind: PointerDeviceKind.mouse,
    );
    await mouse.moveBy(const Offset(0, 300));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(taps, isEmpty);
    expect(focused(), 'Maps');
    await leave();
  });

  testWidgets('The arrow keys go on where somebody has clicked', (
    tester,
  ) async {
    await tester.pumpWidget(show(treeOf()));
    await tester.tap(find.text('Shared'));
    await tester.pumpAndSettle();
    // A finger doesn't need that.
    expect(focused(), null);
    await tester.tap(find.text('Shared'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(focused(), 'Shared');
    expect(shown(tester), hasLength(3));
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(), 'Trash');
    await tester.tap(arrowOf('Files'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(focused(), 'Files');
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(), 'Notes');
  });

  testWidgets('An app can say what is open', (tester) async {
    await tester.pumpWidget(show(treeOf(expanded: const {'Files'})));
    expect(shown(tester), hasLength(5));
    await tester.tap(find.text('Shared'));
    await tester.pumpAndSettle();
    expect(shown(tester), hasLength(5));
    expect(changes, [
      {'Files', 'Shared'},
    ]);
    await tester.pumpWidget(
      show(treeOf(expanded: const {'Shared'}, selected: 'June')),
    );
    await tester.pumpAndSettle();
    expect(shown(tester), ['Files', 'Shared', 'Photos', 'Trash']);
    // It hears about many of them at once.
    changes.clear();
    await tester.pumpWidget(show(treeOf(expanded: const {})));
    await press(tester, LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit8, character: '*');
    expect(changes, [
      {'Files', 'Shared'},
    ]);
  });

  testWidgets('The branches around the chosen item open', (tester) async {
    Style lookOf(String name) => itemOf(tester, name);
    await tester.pumpWidget(show(treeOf(selected: 'Photos')));
    await tester.pumpAndSettle();
    expect(shown(tester), ['Files', 'Shared', 'Photos', 'Trash']);
    expect(lookOf('Photos').color!.a, moreOrLessEquals(0.12, epsilon: 0.01));
    expect(lookOf('Shared').color!.a, 0);
    // Somebody can still close them.
    await tester.tap(find.text('Shared'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(show(treeOf(selected: 'Photos')));
    await tester.pumpAndSettle();
    expect(shown(tester), hasLength(3));
    changes.clear();
    await tester.pumpWidget(show(treeOf(selected: 'July')));
    await tester.pumpAndSettle();
    expect(shown(tester), [
      ...['Files', 'Notes', 'June', 'July', 'Maps', 'Shared', 'Trash'],
    ]);
    expect(lookOf('July').color!.a, moreOrLessEquals(0.12, epsilon: 0.01));
    // Nobody has done that.
    expect(changes, isEmpty);
    // This one isn't there.
    await tester.pumpWidget(show(treeOf(selected: 'Music')));
    await tester.pumpAndSettle();
    expect(shown(tester), hasLength(7));
    expect(lookOf('July').color!.a, 0);
  });

  testWidgets('A tree can be without an end', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 300,
          child: StyledTree<int>(
            roots: const [1],
            childrenOf: (number) => [number * 2, number * 2 + 1],
            labelOf: (number) => '$number',
            selected: -1,
          ),
        ),
      ),
    );
    expect(find.text('1'), findsOne);
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('3').hitTestable(), findsOne);
  });

  /// A tree with 40 folders in a window that is 300 high.
  Widget long({
    required String? selected,
    ScrollController? controller,
    List<String> more = const [],
    double before = 0,
  }) => app(
    SizedBox(
      width: 300,
      height: 300,
      child: SingleChildScrollView(
        controller: controller,
        child: Column(
          children: [
            SizedBox(height: before),
            treeOf(
              roots: [for (var i = 0; i < 40; i++) '$i', ...more],
              folders: {
                for (var i = 0; i < 40; i++)
                  '$i': [for (var k = 0; k < 5; k++) '$i.$k'],
              },
              selected: selected,
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('The chosen item scrolls into view', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Future<void> choose(String? selected) =>
        tester.pumpWidget(long(selected: selected, controller: controller));

    // It goes there at the same time as its branch opens, and never jumps.
    Future<void> watch() async {
      var last = controller.offset;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((controller.offset - last).abs(), lessThan(280));
        last = controller.offset;
      }
      await tester.pumpAndSettle();
      expect(controller.offset, last);
    }

    await choose(null);
    await choose('20.2');
    await tester.pump();
    expect(controller.offset, 0);
    await tester.pump(const Duration(milliseconds: 32));
    expect(controller.offset, inExclusiveRange(0, 660));
    await watch();
    // It is at the bottom: it and 23 others are 960 high.
    expect(controller.offset, moreOrLessEquals(660, epsilon: 0.1));
    // Here, there is nothing below it yet when it starts.
    await choose('39.4');
    await watch();
    expect(controller.offset, controller.position.maxScrollExtent);
    expect(controller.position.extentAfter, 0);
    // One that somebody sees stays where it is.
    await choose('39.2');
    await watch();
    expect(controller.offset, controller.position.maxScrollExtent);
    // And up to one at the top.
    await choose('1.0');
    await watch();
    expect(controller.offset, moreOrLessEquals(80, epsilon: 0.1));
  });

  testWidgets('The arrow keys scroll', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(long(selected: null, controller: controller));
    await press(tester, LogicalKeyboardKey.tab);
    for (final (key, offset) in [
      for (var i = 1; i <= 9; i++)
        (LogicalKeyboardKey.arrowDown, max(0, (i + 1) * 40 - 300)),
      for (var i = 8; i >= 2; i--)
        (LogicalKeyboardKey.arrowUp, min(100, i * 40)),
      (LogicalKeyboardKey.end, 40 * 40 - 300),
      (LogicalKeyboardKey.home, 0),
    ]) {
      await press(tester, key);
      expect(controller.offset, offset);
    }
  });

  testWidgets('A finger that scrolls wins against the chosen item', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(long(selected: null, controller: controller));
    await tester.pumpWidget(long(selected: '30.0', controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(SingleChildScrollView)),
    );
    await finger.moveBy(const Offset(0, -30));
    await finger.moveBy(const Offset(0, -10));
    await tester.pump();
    final place = controller.offset;
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(controller.offset, place);
    await finger.up();
    await tester.pumpAndSettle();
    // So does a mouse wheel.
    controller.jumpTo(0);
    await tester.pumpWidget(long(selected: '31.0', controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    final mouse = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(tester.getCenter(find.byType(SingleChildScrollView)));
    final before = controller.offset;
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -40)));
    expect(controller.offset, before - 40);
    await tester.pumpAndSettle();
    expect(controller.offset, before - 40);
  });

  testWidgets('Nothing scrolls while nobody sees the tree', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      long(selected: null, controller: controller, before: 400),
    );
    await tester.pumpWidget(
      long(selected: '3.0', controller: controller, before: 400),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    // It is there as soon as the page has another size.
    controller.jumpTo(300);
    await tester.pumpWidget(
      long(selected: '7.0', controller: controller, before: 400),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(400));
  });

  /// Everything that a screen reader says, from top to bottom.
  List<String> read(WidgetTester tester) => [
    for (final node in tester.semantics.simulatedAccessibilityTraversal())
      [
        node.label,
        node.hint,
        if (node.getSemanticsData().flagsCollection case final flags) ...[
          if (flags.isButton) 'button',
          if (flags.isExpanded.toBoolOrNull() case final isOpen?)
            isOpen ? 'open' : 'closed',
          if (flags.isSelected.toBoolOrNull() ?? false) 'selected',
        ],
      ].join(', '),
  ];

  testWidgets('A screen reader knows what is in what', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      show(
        treeOf(
          initiallyExpanded: const {'Files'},
          selected: 'Maps',
          semanticLabel: 'Folders',
        ),
      ),
    );
    expect(find.semantics.byLabel('Folders'), findsOne);
    // A browser has a role for a tree.
    final (expand, collapse) = kIsWeb ? ('', '') : (' Expand,', ' Collapse,');
    expect(read(tester).where((text) => !text.startsWith('Folders')), [
      'Files,$collapse level 1, 1 of 3, button, open',
      'Notes,$expand level 2, 1 of 2, button, closed',
      'Maps, level 2, 2 of 2, button, selected',
      'Shared,$expand level 1, 2 of 3, button, closed',
      'Trash, level 1, 3 of 3, button',
    ]);
    // It is a tap, and what is in the branch is gone at once.
    tester.semantics.tap(find.semantics.byLabel(RegExp('^Files')));
    await tester.pump();
    expect(taps, ['Files']);
    expect(read(tester), hasLength(4));
    expect(find.semantics.byLabel(RegExp('^Notes')), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Notes'), findsNothing);
    handle.dispose();
  });

  testWidgets('Without anything to do, only a branch answers', (tester) async {
    await tester.pumpWidget(show(treeOf(canActivate: false)));
    await tester.tap(find.text('Trash'));
    await tester.pumpAndSettle();
    expect(shown(tester), hasLength(3));
    // Somebody can still get to all of them, and see that.
    await press(tester, LogicalKeyboardKey.tab);
    await press(tester, LogicalKeyboardKey.end);
    expect(focused(), 'Trash');
    expect(itemOf(tester, 'Trash').side!.width, 2);
    await press(tester, LogicalKeyboardKey.home);
    expect(itemOf(tester, 'Trash').side?.width ?? 0, 0);
    await press(tester, LogicalKeyboardKey.enter);
    expect(shown(tester), hasLength(5));
    MouseCursor? cursor() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    final mouse = await tester.hover(find.text('Trash'));
    expect(itemOf(tester, 'Trash').overlayColor, null);
    expect(cursor(), SystemMouseCursors.basic);
    await mouse.moveTo(tester.getCenter(find.text('Files')));
    await tester.pumpAndSettle();
    expect(itemOf(tester, 'Files').overlayColor, isNotNull);
    expect(cursor(), SystemMouseCursors.click);
  });

  testWidgets(
    'Some screen readers need more words',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(show(treeOf(initiallyExpanded: const {'Files'})));
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(tester.heard('Files, Collapse').hint, 'level 1, 1 of 3');
        expect(tester.heard('Shared, Expand').hint, 'level 1, 2 of 3');
        expect(tester.heard('Trash').hint, 'level 1, 3 of 3');
      } else {
        expect(tester.heard(RegExp('Maps')).label, 'Maps, level 2, 2 of 2');
      }
      handle.dispose();
    },
    // A browser has a role for a tree.
    skip: kIsWeb,
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('Items come, go and move smoothly', (tester) async {
    final folders = ValueNotifier(_folders);
    final roots = ValueNotifier(['Files', 'Shared', 'Trash']);
    addTearDown(folders.dispose);
    addTearDown(roots.dispose);
    await showFilmed(
      tester,
      ListenableBuilder(
        listenable: Listenable.merge([folders, roots]),
        builder: (context, _) => treeOf(
          initiallyExpanded: const {'Files', 'Trash'},
          folders: folders.value,
          roots: roots.value,
        ),
      ),
    );
    for (final (what, change, now) in [
      (
        'A new item',
        () => folders.value = {
          ..._folders,
          'Files': ['Letters', 'Notes', 'Maps'],
        },
        ['Files', 'Letters', 'Notes', 'Maps', 'Shared', 'Trash'],
      ),
      (
        'Another order',
        () => folders.value = {
          ..._folders,
          'Files': ['Maps', 'Letters', 'Notes'],
        },
        ['Files', 'Maps', 'Letters', 'Notes', 'Shared', 'Trash'],
      ),
      (
        'Something that goes away',
        () => folders.value = _folders,
        ['Files', 'Notes', 'Maps', 'Shared', 'Trash'],
      ),
      (
        'A whole branch at another place',
        () => roots.value = ['Trash', 'Shared', 'Files'],
        ['Trash', 'Shared', 'Files', 'Notes', 'Maps'],
      ),
      (
        'The first thing in a branch that was open once',
        () => folders.value = {
          ..._folders,
          'Trash': ['Old plan'],
        },
        ['Trash', 'Old plan', 'Shared', 'Files', 'Notes', 'Maps'],
      ),
    ]) {
      expectSmooth(await film(tester, () async => change()), what);
      await tester.pumpAndSettle();
      expect(shown(tester), now, reason: what);
    }
  });

  testWidgets('A finger gets what is under it, also while that moves', (
    tester,
  ) async {
    await tester.pumpWidget(show(treeOf()));
    await tester.tap(find.text('Files'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // The next item is on its way down over what opens above it.
    final place = placeOf(tester, 'Shared');
    expect(place, inExclusiveRange(50, 110));
    taps.clear();
    await tester.tap(find.text('Shared'));
    await tester.pump();
    expect(taps, ['Shared']);
    // Here, somebody already sees the first thing in the branch.
    await tester.tapAt(
      tester.getTopLeft(tree) + Offset(150, placeOf(tester, 'Files') + 40),
    );
    expect(taps, ['Shared', 'Notes']);
    await tester.pumpAndSettle();
    expect(shown(tester), [
      ...['Files', 'Notes', 'June', 'July', 'Maps', 'Shared', 'Photos'],
      'Trash',
    ]);
  });

  testWidgets('A branch can turn around while it opens or closes', (
    tester,
  ) async {
    await showFilmed(tester, treeOf());
    for (final isOpen in [false, true]) {
      final before = placeOf(tester, 'Shared');
      var last = before, furthest = 0.0;
      final change = await film(
        tester,
        () => tester.tap(find.text('Files')),
        next: () => tester.tap(find.text('Files')),
        onFrame: (_) {
          final place = placeOf(tester, 'Shared');
          expect((place - last).abs(), lessThan(20));
          last = place;
          furthest = max(furthest, (place - before).abs());
        },
      );
      expectSmooth(change, 'It turns around');
      expect(furthest, inExclusiveRange(10, 75));
      await tester.pumpAndSettle();
      expect(placeOf(tester, 'Shared'), before);
      expect(shown(tester), hasLength(isOpen ? 5 : 3));
      await tester.tap(find.text('Files'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Many changes at the same time', (tester) async {
    await showFilmed(tester, treeOf(initiallyExpanded: const {'Notes'}));
    final change = await film(
      tester,
      () => tester.tap(find.text('Files')),
      next: () async {
        // One closes in another one that is still opening, and one below it
        // opens.
        await tester.tap(find.text('Notes'));
        await tester.tap(find.text('Shared'));
      },
    );
    expectSmooth(change, 'Two branches');
    await tester.pumpAndSettle();
    expect(shown(tester), [
      ...['Files', 'Notes', 'Maps', 'Shared', 'Photos', 'Trash'],
    ]);
    final all = tester.getRect(tree);
    expect(all.height, 6 * 40);
    for (final (index, name) in shown(tester).indexed) {
      expect(tester.getCenter(find.text(name)).dy, all.top + index * 40 + 20);
    }
  });

  testWidgets('The focus goes on if its item is gone', (tester) async {
    Widget page({
      List<String> roots = const ['Files', 'Shared', 'Trash'],
      Map<String, List<String>> folders = _folders,
      Set<String> open = const {'Files', 'Notes', 'Shared'},
    }) => show(treeOf(roots: roots, folders: folders, expanded: open));
    Future<void> change(Widget page) async {
      await tester.pumpWidget(page);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(page());
    await press(tester, LogicalKeyboardKey.tab);
    for (var i = 0; i < 2; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(focused(), 'June');
    // The next one is in its place.
    var folders = {
      ..._folders,
      'Notes': ['July'],
    };
    await change(page(folders: folders));
    expect(focused(), 'July');
    // The branch around it is closed.
    await change(page(folders: folders, open: const {'Files'}));
    expect(focused(), 'Notes');
    // That is gone as well, and nothing is left in the one around it.
    folders = {..._folders, 'Files': []};
    await change(page(folders: folders));
    expect(focused(), 'Files');
    await press(tester, LogicalKeyboardKey.end);
    expect(focused(), 'Trash');
    // It was the last one.
    await change(page(roots: const ['Files', 'Shared']));
    expect(focused(), 'Shared');
    await change(page(roots: const []));
    expect(focused(), null);
    expect(tester.takeException(), null);
    await change(page());
    await press(tester, LogicalKeyboardKey.tab);
    expect(focused(), 'Shared');
  });

  testWidgets('A finger that closes a branch takes the focus along', (
    tester,
  ) async {
    await tester.pumpWidget(
      show(treeOf(initiallyExpanded: const {'Files', 'Notes'})),
    );
    await press(tester, LogicalKeyboardKey.tab);
    for (var i = 0; i < 3; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(focused(), 'July');
    await tester.tap(find.text('Files'));
    await tester.pumpAndSettle();
    expect(focused(), 'Files');
  });

  testWidgets('An item can be in two branches', (tester) async {
    await tester.pumpWidget(
      show(
        treeOf(
          folders: const {
            'Files': ['Maps'],
            'Shared': ['Maps'],
            'Maps': ['Town'],
          },
          initiallyExpanded: const {'Files', 'Shared', 'Maps'},
        ),
      ),
    );
    expect(tester.takeException(), null);
    expect(find.text('Town').hitTestable(), findsExactly(2));
    await press(tester, LogicalKeyboardKey.tab);
    final names = [focused()];
    for (var i = 0; i < 6; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
      names.add(focused());
    }
    expect(names, [
      ...['Files', 'Maps', 'Town', 'Shared', 'Maps', 'Town', 'Trash'],
    ]);
  });

  testWidgets('A style changes each item, and how branches open', (
    tester,
  ) async {
    await tester.pumpWidget(
      show(
        treeOf(
          initiallyExpanded: const {'Files'},
          indent: 30,
          itemStyle: const Style(
            margin: EdgeInsets.only(bottom: 10),
            minHeight: 50,
            padding: EdgeInsetsDirectional.only(start: 5),
          ),
        ),
        theme: const StyledThemeData(
          treeItem: Style(
            color: yellow,
            minHeight: 20,
            motion: StyleMotion.none,
          ),
        ),
      ),
    );
    expect(itemOf(tester, 'Maps').color, yellow);
    expect(placeOf(tester, 'Maps') - placeOf(tester, 'Notes'), 60);
    final all = tester.getRect(tree);
    expect(tester.getTopLeft(arrowOf('Files')).dx, all.left + 5);
    expect(tester.getTopLeft(arrowOf('Notes')).dx, all.left + 35);
    // Nobody can tap between two of them.
    await tester.tapAt(all.topLeft + const Offset(100, 55));
    expect(taps, isEmpty);
    // Without a motion, it is open at once.
    await tester.tap(find.text('Shared'));
    await tester.pump();
    await tester.pump();
    expect(placeOf(tester, 'Trash') - placeOf(tester, 'Shared'), 120);
  });

  testWidgets('Whoever wants less motion only sees it fade', (tester) async {
    tester.wantLessMotion();
    await showFilmed(tester, treeOf(roots: const ['Files']));
    await expectToFade(
      tester,
      find.text('Notes'),
      () => tester.tap(find.text('Files')),
    );
    // What is below that is at its new place at once.
    await tester.pumpWidget(show(treeOf()));
    await tester.tap(find.text('Files'));
    await tester.pump();
    expect(placeOf(tester, 'Shared') - placeOf(tester, 'Files'), 120);
    await tester.pumpAndSettle();
    expect(placeOf(tester, 'Shared') - placeOf(tester, 'Files'), 120);
  });

  testWidgets('It can go away while it moves', (tester) async {
    await tester.pumpWidget(long(selected: null));
    await tester.pumpWidget(long(selected: '20.2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), null);
    await tester.pumpWidget(show(treeOf()));
    await press(tester, LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), null);
  });
}
