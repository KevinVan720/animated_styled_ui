@TestOn('vm')
library;

import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// Somebody uses an app with a screen reader. What it does isn't the same on a
/// phone and on a computer. (A browser has its own ways, on both of them.)
void main() {
  final phones = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  final android = TargetPlatformVariant.only(TargetPlatform.android);
  final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);
  final computers = TargetPlatformVariant.desktop();

  /// Everything that the cursor of a screen reader stops at, in its order.
  List<SemanticsNode> stops(WidgetTester tester) =>
      tester.semantics.simulatedAccessibilityTraversal().toList();

  List<String> names(WidgetTester tester) => [
    for (final node in stops(tester)) node.getSemanticsData().label,
  ];

  /// Does what a screen reader does with something that has this name.
  Future<void> act(
    WidgetTester tester,
    String name, [
    SemanticsAction action = SemanticsAction.tap,
  ]) async {
    // If it can't do that itself, then what it is in may be able to.
    SemanticsNode? node = stops(tester)
        .firstWhere((node) => node.getSemanticsData().label == name);
    while (node != null && !node.getSemanticsData().hasAction(action)) {
      node = node.parent;
    }
    if (node == null) return;
    tester.binding.performSemanticsAction(
      SemanticsActionEvent(
        type: action,
        viewId: tester.view.viewId,
        nodeId: node.id,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The names of everything that an app puts the cursor on, from now on.
  List<String> cursorOf(WidgetTester tester) {
    final found = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        if (message case {'type': 'focus', 'nodeId': final int id}) {
          found.add(
            stops(tester)
                .firstWhere((node) => node.id == id)
                .getSemanticsData()
                .label,
          );
        }
        return null;
      },
    );
    addTearDown(
      () => messenger.setMockDecodedMessageHandler<Object?>(
        SystemChannels.accessibility,
        null,
      ),
    );
    return found;
  }

  for (final (name, opener, choice) in [
    ('menu button', 'More', 'Rename'),
    ('popover', 'Filter', 'Done'),
    ('select', 'Size', 'Large'),
  ]) {
    testWidgets('The cursor goes back to a $name', variant: phones, (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(componentNamed(name)));
      final cursor = cursorOf(tester);
      await act(tester, opener);
      expect(names(tester), contains(choice));
      cursor.clear();
      await act(tester, choice);
      expect(names(tester), isNot(contains(choice)));
      expect(cursor, [opener]);
      semantics.dispose();
    });
  }

  testWidgets('An iPhone says which segment is chosen', variant: iPhone, (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        StyledSegmentedButton(
          options: const {1: Text('Day'), 2: Text('Week')},
          value: 1,
          onChanged: (_) {},
        ),
      ),
    );
    // It doesn't know the state of a radio button.
    expect(tester.heard('Day'), isSemantics(isSelected: true));
    expect(
      tester.heard('Week'),
      isSemantics(hasSelectedState: true, isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('The items of a menu are buttons where nobody knows a menu', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(componentNamed('menu button')));
    await act(tester, 'More');
    expect(
      tester.heard('Rename'),
      isSemantics(
        isButton: defaultTargetPlatform != TargetPlatform.android,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  }, variant: TargetPlatformVariant({...phones.values, ...computers.values}));

  testWidgets('An iPhone says how to open an item', variant: iPhone, (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const StyledAccordion(
          children: [StyledDisclosure(title: 'Costs', child: Text('Nothing.'))],
        ),
      ),
    );
    final closed = tester.heard('Costs').getSemanticsData().hint;
    await act(tester, 'Costs');
    final open = tester.heard('Costs').getSemanticsData().hint;
    expect(closed, isNotEmpty);
    expect(open, isNotEmpty);
    expect(open, isNot(closed));
    // Its title isn't read again for what is below it.
    expect(names(tester), ['Costs', 'Nothing.']);
    semantics.dispose();
  });

  testWidgets(
    'A computer says what is wrong with a field',
    variant: computers,
    (tester) async {
      final semantics = tester.ensureSemantics();
      Widget field(String? error) => app(
        StyledTextField(
          labelText: 'Email',
          helperText: 'You get a link.',
          errorText: error,
        ),
      );
      // There, a hint isn't read.
      await tester.pumpWidget(field(null));
      expect(names(tester), contains('You get a link.'));
      await tester.pumpWidget(field('It needs an @.'));
      await tester.pumpAndSettle();
      expect(names(tester), contains('It needs an @.'));
      semantics.dispose();
    },
  );

  testWidgets('A phone says it together with the field', variant: phones, (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(const StyledTextField(labelText: 'Email', helperText: 'For a link.')),
    );
    expect(names(tester), ['Email']);
    expect(tester.heard('Email').getSemanticsData().hint, 'For a link.');
    semantics.dispose();
  });

  testWidgets('A control can have a name that nobody sees', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StyledTextField(semanticLabel: 'Search', hintText: 'A name'),
            StyledField(semanticLabel: 'Code', child: StyledTextField()),
          ],
        ),
      ),
    );
    expect(tester.heard(RegExp('^Search')), isSemantics(isTextField: true));
    expect(tester.heard('Code'), isSemantics(isTextField: true));
    expect(find.text('Search'), findsNothing);
    expect(find.text('Code'), findsNothing);
    semantics.dispose();
  });

  group('TalkBack', () {
    /// Everything on the page, also if the cursor doesn't stop there.
    Iterable<SemanticsData> all(WidgetTester tester) => find.semantics
        .byPredicate((_) => true)
        .evaluate()
        .map((node) => node.getSemanticsData());

    /// What it reads as soon as that is there or changes.
    List<String> live(WidgetTester tester) => [
      for (final data in all(tester))
        if (data.flagsCollection.isLiveRegion) data.label,
    ];

    /// An app can't announce anything on Android.
    void beSilent(WidgetTester tester) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    for (final name in [...components.keys, ...inFront.keys]) {
      testWidgets('knows the titles, and what is open: $name', (tester) async {
        final semantics = tester.ensureSemantics();
        await showComponent(tester, name, app);
        for (final data in all(tester)) {
          final SemanticsData(flagsCollection: flags, :label) = data;
          // A title without a level is a text like any other. That is fine for
          // the names of columns.
          if (flags.isHeader && label.isNotEmpty && !name.endsWith('table')) {
            expect(data.headingLevel, isPositive, reason: label);
          }
          // It only says whether something is open if it can change that. The
          // items of a tree say it in their name, and in a field, the list just
          // opens. The buttons of a menu bar come from ui_core.
          if (flags.isEnabled == Tristate.isFalse) continue;
          if (flags.isTextField || name == 'menu bar') continue;
          final (action, word) = switch (flags.isExpanded) {
            Tristate.isTrue => (SemanticsAction.collapse, 'Collapse'),
            Tristate.isFalse => (SemanticsAction.expand, 'Expand'),
            Tristate.none => (null, ''),
          };
          expect(
            action == null || data.hasAction(action) || label.contains(word),
            true,
            reason: '$label: $action',
          );
        }
        semantics.dispose();
      }, variant: android);
    }

    testWidgets('opens and closes something', variant: android, (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(const StyledDisclosure(title: 'Costs', child: Text('Nothing.'))),
      );
      await act(tester, 'Costs', SemanticsAction.expand);
      expect(names(tester), ['Costs', 'Nothing.']);
      await act(tester, 'Costs', SemanticsAction.collapse);
      expect(names(tester), ['Costs']);
      await tester.pumpWidget(app(componentNamed('menu button')));
      await act(tester, 'More', SemanticsAction.expand);
      expect(names(tester), contains('Rename'));
      semantics.dispose();
    });

    testWidgets('says where an item is now', variant: android, (tester) async {
      beSilent(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Keeper(
            const ['Ada', 'Ben', 'Cleo'],
            builder: (names, onChanged) => StyledReorderableList<String>(
              items: names,
              labelOf: (name) => name,
              onReorder: (from, to) => onChanged(
                [...names]
                  ..removeAt(from)
                  ..insert(to, names[from]),
              ),
              itemBuilder: (context, name, grip) => Text(name),
            ),
          ),
        ),
      );
      tester.semantics.customAction(
        find.semantics.byLabel('Ada'),
        const CustomSemanticsAction(label: 'Move down'),
      );
      await tester.pump();
      const message = 'Moved Ada to position 2 of 3';
      expect(live(tester), [message]);
      // The cursor doesn't stop there, and it is gone after a moment.
      expect(
        all(tester)
            .singleWhere((data) => data.label == message)
            .flagsCollection
            .isAccessibilityFocusBlocked,
        true,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(live(tester), isEmpty);
      await tester.pumpAndSettle();
      expect(names(tester), ['Ben', 'Ada', 'Cleo']);
      semantics.dispose();
    });

    testWidgets('says that a list is new', variant: android, (tester) async {
      beSilent(tester);
      final semantics = tester.ensureSemantics();
      final done = Completer<void>();
      await tester.pumpWidget(
        app(
          StyledRefreshIndicator(
            onRefresh: () => done.future,
            child: ListView(children: const [Text('Milk')]),
          ),
        ),
      );
      const refresh = CustomSemanticsAction(label: 'Refresh');
      final id = CustomSemanticsAction.getIdentifier(refresh);
      tester.semantics.customAction(
        find.semantics.byPredicate(
          (node) =>
              node.getSemanticsData().customSemanticsActionIds?.contains(id) ??
              false,
        ),
        refresh,
      );
      await tester.pump();
      expect(live(tester), ['Refreshing']);
      await tester.pump(const Duration(milliseconds: 500));
      done.complete();
      await tester.pump();
      expect(live(tester), ['Refreshed']);
      await tester.pump(const Duration(seconds: 1));
      expect(live(tester), isEmpty);
      semantics.dispose();
    });

    testWidgets('reads each step of a tour', variant: android, (tester) async {
      beSilent(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(componentNamed('tour')));
      final cursor = cursorOf(tester);
      await act(tester, 'Show me');
      expect(live(tester), ['Your first trip, Step 1 of 2']);
      await tester.pump(const Duration(seconds: 1));
      expect(live(tester), isEmpty);
      expect(cursor, ['Your first trip']);
      // It only hears this once, although the title changes, too.
      await act(tester, 'Next');
      expect(live(tester), ['All set, Step 2 of 2']);
      expect(cursor, ['Your first trip']);
      semantics.dispose();
    });
  });

  for (final (name, variant, hasFound) in [
    ('TalkBack has found it', android, true),
    ('it is VoiceOver', iPhone, false),
  ]) {
    testWidgets('A tour does not move the cursor if $name', variant: variant, (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(componentNamed('tour')));
      final cursor = cursorOf(tester);
      await tester.tap(find.text('Show me'));
      for (var frame = 0; frame < 5; frame++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      if (hasFound) {
        tester.binding.performSemanticsAction(
          SemanticsActionEvent(
            type: SemanticsAction.didGainAccessibilityFocus,
            viewId: tester.view.viewId,
            nodeId: tester.heard('Your first trip').id,
          ),
        );
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(cursor, isEmpty);
      semantics.dispose();
    });
  }

  testWidgets('An app says something itself where it can', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(supportsAnnounce: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final semantics = tester.ensureSemantics();
    final list = GlobalKey<StyledRefreshIndicatorState>();
    await tester.pumpWidget(
      app(
        StyledRefreshIndicator(
          key: list,
          onRefresh: () async {},
          child: ListView(children: const [Text('Milk')]),
        ),
      ),
    );
    await list.currentState!.refresh();
    await tester.pump();
    expect(
      tester.takeAnnouncements().map((announcement) => announcement.message),
      ['Refreshing', 'Refreshed'],
    );
    expect(find.semantics.byLabel(RegExp('^Refresh')), findsNothing);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  group('A sheet', () {
    late BuildContext page;

    Future<void> open(
      WidgetTester tester, {
      bool showDragHandle = true,
      List<double>? heightFractions,
      Widget child = const SizedBox(height: 200, child: Text('Hello')),
    }) async {
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) {
              page = context;
              return const Text('page');
            },
          ),
        ),
      );
      showStyledBottomSheet<void>(
        context: page,
        showDragHandle: showDragHandle,
        heightFractions: heightFractions,
        builder: (context) => child,
      ).ignore();
      await tester.pumpAndSettle();
    }

    for (final (kind, hasHandle, heights) in <(String, bool, List<double>?)>[
      ('with a handle', true, null),
      ('without a handle', false, null),
      ('with several heights', true, [0.5, 1]),
    ]) {
      testWidgets('$kind says how to close it', variant: phones, (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await open(tester, showDragHandle: hasHandle, heightFractions: heights);
        expect(
          names(tester).where((name) => name == 'Dismiss'),
          hasLength(1),
          reason: '${names(tester)}',
        );
        // It isn't what somebody hears first, unless it is the handle.
        if (!hasHandle) expect(names(tester).first, 'Hello');
        await act(tester, 'Dismiss');
        expect(find.text('Hello'), findsNothing);
        semantics.dispose();
      });

      testWidgets('$kind does not close if somebody only scrolls', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await open(tester, showDragHandle: hasHandle, heightFractions: heights);
        final place = tester.getRect(find.text('Hello'));
        await act(tester, 'Hello', SemanticsAction.scrollDown);
        await act(tester, 'Hello', SemanticsAction.scrollUp);
        expect(tester.getRect(find.text('Hello')), place);
        semantics.dispose();
      }, variant: phones);
    }

    testWidgets('has an outline that ends where the sheet begins', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.resize(const Size(400, 700));
      final height = ValueNotifier<double>(200);
      addTearDown(height.dispose);
      await open(
        tester,
        showDragHandle: false,
        child: ValueListenableBuilder(
          valueListenable: height,
          builder: (context, height, _) =>
              SizedBox(height: height, child: const Text('Hello')),
        ),
      );
      Rect placeOf(SemanticsNode node) {
        var rect = node.rect;
        for (SemanticsNode? at = node; at != null; at = at.parent) {
          if (at.transform case final transform?) {
            rect = MatrixUtils.transformRect(transform, rect);
          }
        }
        return rect;
      }

      for (final next in <double>[200, 300, 100]) {
        height.value = next;
        await tester.pumpAndSettle();
        // The padding above the text is 8 pixels high.
        final top = tester.getRect(find.text('Hello')).top - 8;
        expect(top, 700 - 24 - next - 8);
        expect(placeOf(tester.heard('Dismiss')), Rect.fromLTRB(0, 0, 400, top));
      }
      semantics.dispose();
    });
  });
}
