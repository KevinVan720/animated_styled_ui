import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  late BuildContext page;

  Widget show({Widget child = const Text('page'), StyledThemeData? theme}) =>
      app(
        theme: theme,
        isCentered: false,
        Builder(
          builder: (context) {
            page = context;
            return child;
          },
        ),
      );

  /// Waits until a message is there. The time of some of them is running.
  Future<void> appear(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// What is in front of the app while there are any messages.
  final layer = find.byWidgetPredicate(
    (widget) => '${widget.runtimeType}' == '_ToastLayer',
  );

  /// The box around a text.
  Finder box(Color color) => find.byWidgetPredicate(
    (widget) => widget is StyledContainer && widget.style.color == color,
  );

  testWidgets('A toast appears at the bottom, and goes away', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(show());
    final toast = showStyledToast(context: page, message: 'Saved');
    final reasons = <RawToastClosedReason>[];
    toast.closed.then(reasons.add).ignore();
    await appear(tester);
    final text = tester.getCenter(find.text('Saved'));
    expect(text.dx, closeTo(400, 1));
    expect(text.dy, greaterThan(500));
    expect(tester.heard('Saved'), isSemantics(isLiveRegion: true));
    // The page can still be used.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Saved'), findsOne);
    expect(layer, findsOne);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(reasons, [RawToastClosedReason.timeout]);
    // Nothing of it is left in the app.
    expect(layer, findsNothing);
    semantics.dispose();
  });

  testWidgets('It can be closed by code, and stays without an end', (
    tester,
  ) async {
    await tester.pumpWidget(show());
    final toast = showStyledToast(
      context: page,
      message: 'Uploading',
      duration: null,
    );
    await appear(tester);
    await tester.pump(const Duration(minutes: 5));
    expect(find.text('Uploading'), findsOne);
    toast.close();
    await tester.pumpAndSettle();
    expect(find.text('Uploading'), findsNothing);
    // Once more does nothing.
    toast.close();
    await tester.pumpAndSettle();
  });

  testWidgets('It can have an action', (tester) async {
    var count = 0;
    await tester.pumpWidget(show());
    final toast = showStyledToast(
      context: page,
      title: 'Deleted',
      message: 'It is in the bin.',
      actionLabel: 'Undo',
      onAction: () => count++,
    );
    final reasons = <RawToastClosedReason>[];
    toast.closed.then(reasons.add).ignore();
    await appear(tester);
    expect(find.text('Deleted'), findsOne);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(find.text('It is in the bin.'), findsNothing);
    expect(reasons, [RawToastClosedReason.action]);
  });

  testWidgets('It can have an icon that says how it went', (tester) async {
    await tester.pumpWidget(
      show(theme: const StyledThemeData(successColor: green)),
    );
    for (final (tone, icon, role) in [
      (StyledTone.neutral, null, null),
      (StyledTone.success, null, RawGlyph.success),
      (StyledTone.error, null, RawGlyph.error),
      (StyledTone.success, const Text('!'), null),
    ]) {
      final toast = showStyledToast(
        context: page,
        message: 'Sent',
        tone: tone,
        icon: icon,
      );
      await appear(tester);
      final glyphs = tester.widgetList<StyledGlyph>(find.byType(StyledGlyph));
      expect(glyphs.map((glyph) => glyph.role), [?role]);
      expect(find.text('!'), icon == null ? findsNothing : findsOne);
      toast.close();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Several are above each other', (tester) async {
    await tester.pumpWidget(show());
    for (final text in ['One', 'Two']) {
      showStyledToast(context: page, message: text);
      await appear(tester);
    }
    final one = tester.getRect(find.text('One'));
    final two = tester.getRect(find.text('Two'));
    expect(one.overlaps(two), isFalse);
    expect(two.top, greaterThan(one.top));
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('One'), findsNothing);
    expect(find.text('Two'), findsNothing);
  });

  testWidgets('They stay above the keyboard and a navigation bar', (
    tester,
  ) async {
    tester.resize(const Size(400, 800));
    await tester.pumpWidget(
      show(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: StyledNavigationBar(
            destinations: const [
              StyledDestination(label: 'Home', icon: Text('•')),
              StyledDestination(label: 'Search', icon: Text('•')),
            ],
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      ),
    );
    showStyledToast(context: page, message: 'Saved', duration: null);
    await tester.pump();
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.byType(StyledNavigationBar));
    expect(tester.getRect(find.text('Saved')).bottom, lessThan(bar.top));
    tester.view.viewInsets = const FakeViewPadding(bottom: 350);
    await tester.pumpAndSettle();
    // Right above the keyboard: there are 12 pixels below it, and 16 in it.
    expect(tester.getRect(find.text('Saved')).bottom, closeTo(450 - 28, 8));
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Saved')).bottom, greaterThan(600));
  });

  testWidgets('They stay above anything that asks for it', (tester) async {
    Widget bar(double height) => show(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: KeepToastsAbove(
          child: SizedBox(width: double.infinity, height: height),
        ),
      ),
    );
    await tester.pumpWidget(bar(100));
    showStyledToast(context: page, message: 'Saved', duration: null);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Saved')).bottom, lessThan(500));
    await tester.pumpWidget(bar(300));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Saved')).bottom, lessThan(300));
    await tester.pumpWidget(bar(0));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Saved')).bottom, greaterThan(500));
  });

  testWidgets('They have the look of the page that shows them', (tester) async {
    await tester.pumpWidget(
      app(
        theme: const StyledThemeData(toast: Style(color: green)),
        StyledTheme(
          data: const StyledThemeData(
            toast: Style(selfAlignment: Alignment.topCenter),
          ),
          child: Builder(
            builder: (context) {
              page = context;
              return const Text('page');
            },
          ),
        ),
      ),
    );
    showStyledToast(context: page, message: 'Saved', duration: null);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(box(green), findsOne);
    expect(tester.getRect(find.text('Saved')).top, lessThan(100));
  });

  testWidgets('It can be in a corner, and only takes its own space', (
    tester,
  ) async {
    await tester.pumpWidget(show());
    showStyledToast(
      context: page,
      message: 'Saved',
      duration: null,
      style: const Style(selfAlignment: AlignmentDirectional.topEnd),
    );
    await appear(tester);
    final box = tester.getRect(find.byType(Dismissible));
    expect(box.topRight, const Offset(800 - 16, 12));
    // The text has a padding of 16.
    expect(box.width, tester.getSize(find.text('Saved')).width + 2 * 16);
  });

  testWidgets('They can be shown after an await', (tester) async {
    await tester.pumpWidget(show());
    final context = page;
    // Such as for a page that is gone now.
    await tester.pumpWidget(show(child: const Text('another one')));
    if (context.mounted) showStyledToast(context: context, message: 'Saved');
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('They can be shown with the navigator of the app', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      app(
        navigator: navigator,
        theme: const StyledThemeData(toast: Style(color: blue)),
        const Text('page'),
      ),
    );
    showStyledToast(context: navigator.currentContext!, message: 'Saved');
    await appear(tester);
    expect(find.text('Saved'), findsOne);
    expect(box(blue), findsOne);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('The app can close while one is there', (tester) async {
    await tester.pumpWidget(show());
    final toast = showStyledToast(
      context: page,
      message: 'Saved',
      duration: null,
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    toast.close();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // And the next app starts from the beginning.
    await tester.pumpWidget(show());
    showStyledToast(context: page, message: 'Hello');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hello'), findsOne);
    expect(find.text('Saved'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('One that nobody has ever seen is over, too', (tester) async {
    await tester.pumpWidget(show());
    final toast = showStyledToast(context: page, message: 'Saved');
    RawToastClosedReason? reason;
    unawaited(toast.closed.then((why) => reason = why));
    // The app closes before the next frame.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(reason, RawToastClosedReason.cleared);
  });

  testWidgets('One is still there on the next page', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      app(
        navigator: navigator,
        Builder(
          builder: (context) {
            page = context;
            return const Text('page');
          },
        ),
      ),
    );
    showStyledToast(context: page, message: 'Saved', duration: null);
    await tester.pump();
    navigator.currentState!
        .push(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => const Text('next page'),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('next page'), findsOne);
    expect(find.text('Saved'), findsOne);
  });

  testWidgets('One from a small part of the screen is below all of it', (
    tester,
  ) async {
    final part = GlobalKey<NavigatorState>();
    Route<void> route(String text) => PageRouteBuilder(
      pageBuilder: (context, _, _) {
        page = context;
        return Text(text);
      },
    );
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 200,
          height: 200,
          child: Navigator(key: part, onGenerateRoute: (_) => route('first')),
        ),
      ),
    );
    showStyledToast(context: page, message: 'Saved', duration: null);
    await appear(tester);
    expect(tester.getCenter(find.text('Saved')).dy, greaterThan(500));
    part.currentState!.pushReplacement(route('second')).ignore();
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOne);
    expect(find.text('Saved'), findsOne);
  });

  testWidgets('A dialog can be used while one is there', (tester) async {
    await tester.pumpWidget(show());
    showStyledToast(
      context: page,
      message: 'Deleted',
      actionLabel: 'Undo',
      onAction: () {},
      duration: null,
    );
    await tester.pump();
    showStyledAlert<void>(
      context: page,
      title: 'Sure?',
      actions: const [StyledAlertAction(label: 'Yes')],
    ).ignore();
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(find.text('Sure?'), findsNothing);
    expect(find.text('Deleted'), findsOne);
  });

  testWidgets('A long text has several lines', (tester) async {
    tester.resize(const Size(320, 600));
    await tester.pumpWidget(show());
    showStyledToast(
      context: page,
      message: 'This is a long message that needs several lines. ' * 3,
      actionLabel: 'Undo it',
      onAction: () {},
      duration: null,
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final text = tester.getRect(find.textContaining('This is a long'));
    expect(text.left, greaterThan(0));
    expect(text.right, lessThan(320));
  });

  /// Shows a message with an action.
  void showUndo(VoidCallback onAction, {Duration? duration}) => showStyledToast(
    context: page,
    message: 'Deleted',
    actionLabel: 'Undo',
    onAction: onAction,
    duration: duration,
  );

  for (final (kind, open) in <(String, void Function(BuildContext context))>[
    (
      'dialog',
      (context) => showStyledDialog<void>(
        context: context,
        builder: (context) => const Text('Hello'),
      ).ignore(),
    ),
    (
      'sheet',
      (context) => showStyledBottomSheet<void>(
        context: context,
        builder: (context) => const SizedBox(height: 300, child: Text('Hello')),
      ).ignore(),
    ),
  ]) {
    testWidgets('It is in front of a $kind', (tester) async {
      await tester.pumpWidget(show());
      // One was there already.
      showStyledToast(context: page, message: 'Saved', duration: null);
      await appear(tester);
      open(page);
      await tester.pumpAndSettle();
      var count = 0;
      showUndo(() => count++);
      await appear(tester);
      expect(find.text('Saved').hitTestable(), findsOne);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(count, 1);
      expect(find.text('Hello'), findsOne);
      expect(find.text('Deleted'), findsNothing);
    });
  }

  for (final MapEntry(key: name, value: hide) in {
    'on another page of an IndexedStack': (Widget bar) => IndexedStack(
      sizing: StackFit.expand,
      children: [
        const Text('page'),
        Column(children: [const Spacer(), bar]),
      ],
    ),
    'hidden, but still there': (Widget bar) => Column(
      children: [
        const Spacer(),
        Visibility.maintain(visible: false, child: bar),
      ],
    ),
  }.entries) {
    testWidgets('It does not stay above a bar that is $name', (tester) async {
      const bar = KeepToastsAbove(
        child: SizedBox(height: 200, width: double.infinity),
      );
      double bottom() => tester.getRect(find.text('Saved')).bottom;
      await tester.pumpWidget(
        show(child: const Column(children: [Spacer(), bar])),
      );
      showStyledToast(context: page, message: 'Saved', duration: null);
      await appear(tester);
      expect(bottom(), lessThan(400));
      await tester.pumpWidget(show(child: hide(bar)));
      await tester.pumpAndSettle();
      expect(bottom(), greaterThan(550));
    });
  }

  testWidgets('It does not stay above a bar on the page behind', (
    tester,
  ) async {
    await tester.pumpWidget(
      show(
        child: const Column(
          children: [
            Spacer(),
            KeepToastsAbove(
              child: SizedBox(height: 200, width: double.infinity),
            ),
          ],
        ),
      ),
    );
    showStyledToast(context: page, message: 'Saved', duration: null);
    await appear(tester);
    double bottom() => tester.getRect(find.text('Saved')).bottom;
    expect(bottom(), lessThan(400));
    Navigator.of(page)
        .push(
          PageRouteBuilder<void>(
            pageBuilder: (context, _, _) => const Text('Another page'),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(bottom(), greaterThan(550));
    Navigator.of(page).pop();
    await tester.pumpAndSettle();
    expect(bottom(), lessThan(400));
  });

  testWidgets('The others make space for a new one', (tester) async {
    await tester.pumpWidget(show());
    double top() => tester.getRect(find.text('Saved')).top;
    showStyledToast(context: page, message: 'Saved', duration: null);
    await appear(tester);
    final alone = top();
    final other = showStyledToast(
      context: page,
      message: 'Sent',
      duration: null,
    );
    await tester.pump();
    await tester.pump();
    expect(top(), alone);
    await tester.pump(const Duration(milliseconds: 80));
    final onItsWay = top();
    await tester.pumpAndSettle();
    final above = top();
    expect(onItsWay, inExclusiveRange(above, alone));
    other.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(top(), inExclusiveRange(above, alone));
    await tester.pumpAndSettle();
    expect(top(), alone);
  });

  testWidgets('At most three are there at a time', (tester) async {
    await tester.pumpWidget(show());
    final toasts = [
      for (var i = 1; i <= 4; i++)
        showStyledToast(context: page, message: 'No. $i', duration: null),
    ];
    await appear(tester);
    expect(find.textContaining('No.'), findsNWidgets(3));
    expect(find.text('No. 4'), findsNothing);
    toasts.first.close();
    await tester.pumpAndSettle();
    expect(find.text('No. 1'), findsNothing);
    expect(find.text('No. 4'), findsOne);
  });

  testWidgets('With large letters, its action is below its text', (
    tester,
  ) async {
    tester.resize(const Size(360, 640));
    Future<(Rect, Rect)> look(double scale) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        app(
          key: ValueKey(scale),
          navigator: navigator,
          textScale: scale,
          const Text('page'),
        ),
      );
      showStyledToast(
        context: navigator.currentContext!,
        message: 'Not sent.',
        actionLabel: 'Again',
        onAction: () {},
        duration: null,
      );
      await appear(tester);
      return (
        tester.getRect(find.text('Not sent.')),
        tester.getRect(find.text('Again')),
      );
    }

    var (text, action) = await look(1);
    expect(action.left, greaterThan(text.right));
    expect(action.center.dy, closeTo(text.center.dy, 1));
    (text, action) = await look(2);
    expect(action.top, greaterThan(text.bottom));
    // At the end of the line, apart from the padding of the button.
    expect(action.right, closeTo(text.right - 12, 1));
  });

  testWidgets('Its time only runs while nobody is on it', (tester) async {
    await tester.pumpWidget(show());
    Future<void> wait() async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
    }

    showStyledToast(context: page, message: 'Saved');
    await appear(tester);
    final mouse = await tester.hover(find.text('Saved'));
    await wait();
    await wait();
    expect(find.text('Saved'), findsOne);
    await mouse.moveTo(Offset.zero);
    await wait();
    expect(find.text('Saved'), findsOne);
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Saved')),
    );
    await wait();
    await wait();
    expect(find.text('Saved'), findsOne);
    await finger.up();
    await wait();
    expect(find.text('Saved'), findsOne);
    await wait();
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('A finger that scrolls away does not hold it', (tester) async {
    await tester.pumpWidget(show());
    showStyledToast(context: page, message: 'Saved');
    await appear(tester);
    final place = tester.getCenter(find.text('Saved'));
    // In a browser, a finger also looks like a mouse.
    await tester.sendEventToBinding(
      PointerHoverEvent(position: place, kind: PointerDeviceKind.touch),
    );
    final finger = await tester.startGesture(place);
    await tester.pump();
    await finger.cancel();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('It does not wait for a mouse that was there before', (
    tester,
  ) async {
    await tester.pumpWidget(show());
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 570));
    showStyledToast(context: page, message: 'Saved');
    await appear(tester);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('It waits for a screen reader if it has an action', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(show());
    showStyledToast(context: page, message: 'Saved');
    showUndo(() {}, duration: const Duration(seconds: 4));
    await appear(tester);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(find.text('Undo'), findsOne);
  });

  testWidgets('A finger can push it away', (tester) async {
    await tester.pumpWidget(show());
    final toast = showStyledToast(
      context: page,
      message: 'Saved',
      duration: null,
    );
    final reasons = <RawToastClosedReason>[];
    toast.closed.then(reasons.add).ignore();
    await appear(tester);
    await tester.fling(find.text('Saved'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(reasons, [RawToastClosedReason.swiped]);
    expect(layer, findsNothing);
  });

  group('With a keyboard,', () {
    /// A page with a button that shows a message, and others beside it.
    Future<List<String>> open(
      WidgetTester tester, {
      bool canUndo = true,
    }) async {
      final done = <String>[];
      await tester.pumpWidget(
        show(
          child: Column(
            children: [
              StyledButton(
                autofocus: true,
                onPressed: () => canUndo
                    ? showUndo(
                        () => done.add('undo'),
                        duration: const Duration(seconds: 4),
                      )
                    : showStyledToast(context: page, message: 'Deleted'),
                child: const Text('Delete'),
              ),
              for (var i = 1; i <= 6; i++)
                StyledButton(
                  onPressed: () => done.add('$i'),
                  child: Text('No. $i'),
                ),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await appear(tester);
      return done;
    }

    testWidgets('F6 goes to it and back', (tester) async {
      final done = await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));
      // It waits as long as the focus is there.
      expect(find.text('Undo'), findsOne);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['1']);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['1', 'undo']);
      await tester.pumpAndSettle();
      // The focus is back where it was.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['1', 'undo', '1']);
    });

    testWidgets('the escape key closes it', (tester) async {
      final done = await open(tester, canUndo: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Deleted'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['1']);
    });

    testWidgets('it waits for somebody on the way to its action', (
      tester,
    ) async {
      final done = await open(tester);
      // Six other buttons are before it.
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(seconds: 3));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['undo']);
      await tester.pumpAndSettle();
      // The focus is back where it was.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['undo', '6']);
    });

    testWidgets('the tab key only goes there if there is an action', (
      tester,
    ) async {
      final done = await open(tester, canUndo: false);
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      // In a browser, this leaves the app, and otherwise, it starts again.
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.tab), !kIsWeb);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('the focus goes back to the page from any of them', (
      tester,
    ) async {
      final done = await open(tester);
      showStyledToast(
        context: page,
        message: 'Sent',
        actionLabel: 'Show',
        onAction: () => done.add('show'),
      );
      await appear(tester);
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pump();
      }

      // First to the newest, and then to the other one.
      await press(LogicalKeyboardKey.f6);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await press(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await press(LogicalKeyboardKey.enter);
      expect(done, ['undo']);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Sent'), findsOne);
      await press(LogicalKeyboardKey.tab);
      await press(LogicalKeyboardKey.enter);
      expect(done, ['undo', '1']);
    });

    testWidgets('the focus also goes back if a finger pushes it away', (
      tester,
    ) async {
      final done = await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      await tester.fling(find.text('Deleted'), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Deleted'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['1']);
    });

    testWidgets('it only waits if there is something to go to', (tester) async {
      await open(tester, canUndo: false);
      for (var i = 0; i < 2; i++) {
        await tester.pump(const Duration(seconds: 3));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.pumpAndSettle();
      expect(find.text('Deleted'), findsNothing);
    });

    testWidgets('F6 does nothing if there is no message', (tester) async {
      final done = await open(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Deleted'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['1']);
    });
  });

  testWidgets(
    'It is said once, on every platform',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(show());
      tester.takeAnnouncements();
      showStyledToast(
        context: page,
        title: 'Photos',
        message: 'Saved',
        duration: null,
      );
      await appear(tester);
      final said = [for (final it in tester.takeAnnouncements()) it.message];
      // Phones say everything that is live.
      expect(said, switch (defaultTargetPlatform) {
        TargetPlatform.android || TargetPlatform.iOS => isEmpty,
        _ => ['Photos\nSaved'],
      });
      semantics.dispose();
      // A browser also says everything that is live.
    },
    variant: TargetPlatformVariant.all(excluding: {TargetPlatform.fuchsia}),
    skip: kIsWeb,
  );

  testWidgets('It is over if another app takes the place of its own at once', (
    tester,
  ) async {
    await tester.pumpWidget(app(key: UniqueKey(), const Text('page')));
    final toast = showStyledToast(
      context: tester.element(find.text('page')),
      message: 'You are logged out.',
    );
    final reasons = <RawToastClosedReason>[];
    toast.closed.then(reasons.add).ignore();
    await tester.pumpWidget(app(key: UniqueKey(), const Text('login')));
    await tester.pump(const Duration(seconds: 1));
    expect(reasons, [RawToastClosedReason.cleared]);
  });

  group('In a toaster', () {
    late BuildContext list, letter;

    /// A list and what is open beside it, in a window of 1000 x 800.
    Future<void> open(
      WidgetTester tester, {
      double listWidth = 300,
      bool hasLetter = true,
      Widget bar = const SizedBox.shrink(),
      Widget Function(Widget panes)? around,
    }) async {
      tester.resize(const Size(1000, 800));
      Widget pane(ValueChanged<BuildContext> set, Widget child) =>
          StyledToaster(
            child: Builder(
              builder: (context) {
                set(context);
                return SizedBox.expand(child: child);
              },
            ),
          );
      final panes = Row(
        children: [
          SizedBox(
            width: listWidth,
            child: pane((it) => list = it, const Text('list')),
          ),
          Expanded(
            child: hasLetter
                ? pane(
                    (it) => letter = it,
                    Align(alignment: Alignment.bottomCenter, child: bar),
                  )
                : const Text('nothing'),
          ),
        ],
      );
      await tester.pumpWidget(
        show(child: around == null ? panes : around(panes)),
      );
    }

    double middleOf(WidgetTester tester, String text) =>
        tester.getCenter(find.text(text)).dx;

    testWidgets('they are in the middle of that part', (tester) async {
      await open(tester);
      showStyledToast(context: list, message: 'Deleted', duration: null);
      showStyledToast(context: letter, message: 'Saved', duration: null);
      showStyledToast(context: page, message: 'Offline', duration: null);
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Deleted'), closeTo(150, 1));
      expect(middleOf(tester, 'Saved'), closeTo(650, 1));
      expect(middleOf(tester, 'Offline'), closeTo(500, 1));
      // It is there from the start, and doesn't come from the middle.
      showStyledToast(context: list, message: 'Next', duration: null);
      await tester.pump();
      await tester.pump();
      expect(middleOf(tester, 'Next'), closeTo(150, 1));
    });

    testWidgets('they have the space of that part', (tester) async {
      await open(tester);
      final long = 'word ' * 40;
      showStyledToast(context: list, message: long, duration: null);
      await tester.pumpAndSettle();
      final box = tester.getRect(
        find.ancestor(of: find.text(long), matching: find.byType(Dismissible)),
      );
      expect(box.left, greaterThanOrEqualTo(16));
      expect(box.right, lessThanOrEqualTo(300 - 16));
    });

    testWidgets('its key is enough', (tester) async {
      final key = GlobalKey();
      tester.resize(const Size(1000, 800));
      await tester.pumpWidget(
        show(
          child: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 400,
              child: StyledToaster(key: key, child: const SizedBox.expand()),
            ),
          ),
        ),
      );
      showStyledToast(
        context: key.currentContext!,
        message: 'Saved',
        duration: null,
      );
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Saved'), closeTo(800, 1));
    });

    testWidgets('each part has space for three', (tester) async {
      await open(tester);
      for (var i = 1; i <= 5; i++) {
        showStyledToast(context: list, message: 'No. $i', duration: null);
      }
      showStyledToast(context: letter, message: 'Saved', duration: null);
      await tester.pumpAndSettle();
      expect(find.text('No. 3'), findsOne);
      expect(find.text('No. 4'), findsNothing);
      expect(find.text('Saved'), findsOne);
    });

    testWidgets('each part has its own alignment', (tester) async {
      await open(tester);
      showStyledToast(context: list, message: 'Deleted', duration: null);
      showStyledToast(
        context: letter,
        message: 'Saved',
        duration: null,
        style: const Style(selfAlignment: AlignmentDirectional.topEnd),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Deleted')).dy, greaterThan(700));
      expect(tester.getCenter(find.text('Saved')).dy, lessThan(100));
      expect(middleOf(tester, 'Saved'), greaterThan(850));
      expect(middleOf(tester, 'Deleted'), closeTo(150, 1));
    });

    testWidgets('they move with it', (tester) async {
      await open(tester);
      showStyledToast(context: letter, message: 'Saved', duration: null);
      await tester.pumpAndSettle();
      await open(tester, listWidth: 600);
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Saved'), closeTo(800, 1));
    });

    testWidgets('they stay above a bar in it, and only those', (tester) async {
      await open(tester);
      showStyledToast(context: list, message: 'Deleted', duration: null);
      showStyledToast(context: letter, message: 'Saved', duration: null);
      await tester.pumpAndSettle();
      final before = tester.getRect(find.text('Deleted'));
      await open(
        tester,
        bar: const KeepToastsAbove(
          child: SizedBox(width: double.infinity, height: 100),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Saved')).bottom, lessThan(700));
      expect(tester.getRect(find.text('Deleted')), before);
    });

    testWidgets('they stay above the keyboard', (tester) async {
      await open(
        tester,
        // It ends 200 pixels above the window.
        around: (panes) =>
            Padding(padding: const EdgeInsets.only(bottom: 200), child: panes),
      );
      showStyledToast(context: letter, message: 'Saved', duration: null);
      await tester.pumpAndSettle();
      final before = tester.getRect(find.text('Saved'));
      expect(before.bottom, closeTo(600 - 28, 8));
      tester.view.viewInsets = const FakeViewPadding(bottom: 150);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Saved')), before);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Saved')).bottom, closeTo(500 - 28, 8));
      expect(middleOf(tester, 'Saved'), closeTo(650, 1));
    });

    testWidgets('only the edges of the window have a camera', (tester) async {
      tester.view.padding = const FakeViewPadding(left: 60, right: 40);
      addTearDown(tester.view.resetPadding);
      await open(tester);
      final long = 'word ' * 60;
      for (final part in [list, letter]) {
        showStyledToast(
          context: part,
          message: long,
          duration: null,
          style: const Style(maxWidth: double.infinity),
        );
      }
      await tester.pumpAndSettle();
      final boxes = [
        for (final it in tester.widgetList(find.byType(Dismissible)))
          tester.getRect(find.byWidget(it)),
      ];
      expect(boxes.first.left, greaterThanOrEqualTo(60));
      expect(boxes.first.right, closeTo(300 - 16, 10));
      expect(boxes.last.left, closeTo(300 + 16, 10));
      expect(boxes.last.right, lessThanOrEqualTo(1000 - 40));
    });

    testWidgets('they go on without it', (tester) async {
      await open(tester);
      final done = <String>[];
      showStyledToast(
        context: letter,
        message: 'Deleted',
        actionLabel: 'Undo',
        onAction: () => done.add('undo'),
        duration: null,
      );
      await tester.pumpAndSettle();
      await open(tester, hasLetter: false);
      await tester.pump();
      // It doesn't appear a second time.
      expect(tester.hasRunningAnimations, isFalse);
      expect(middleOf(tester, 'Undo'), inInclusiveRange(400, 700));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(done, ['undo']);
      expect(find.text('Deleted'), findsNothing);
    });

    testWidgets('they go on if it is hidden or too small', (tester) async {
      Widget tabs(Widget panes, int shown) => IndexedStack(
        index: shown,
        sizing: StackFit.expand,
        children: [panes, const Text('another tab')],
      );
      await open(tester, around: (panes) => tabs(panes, 0));
      showStyledToast(context: letter, message: 'Saved', duration: null);
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Saved'), closeTo(650, 1));
      await open(tester, around: (panes) => tabs(panes, 1));
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Saved'), closeTo(500, 1));
      await open(tester, around: (panes) => tabs(panes, 0));
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Saved'), closeTo(650, 1));
      await open(tester, listWidth: 850, around: (panes) => tabs(panes, 0));
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Saved'), closeTo(500, 1));
    });

    testWidgets('one around the whole app changes nothing', (tester) async {
      tester.resize(const Size(1000, 800));
      late BuildContext page;
      await tester.pumpWidget(
        StyledApp(
          builder: (context, child) => Padding(
            padding: const EdgeInsets.only(left: 200),
            child: StyledToaster(child: child!),
          ),
          home: Builder(
            builder: (context) {
              page = context;
              return const Text('page');
            },
          ),
        ),
      );
      showStyledToast(context: page, message: 'Saved', duration: null);
      await tester.pumpAndSettle();
      expect(middleOf(tester, 'Saved'), closeTo(600, 1));
    });

    testWidgets('F6 goes to the newest of all', (tester) async {
      await open(tester);
      final done = <String>[];
      for (final (part, name) in [(letter, 'letter'), (list, 'list')]) {
        showStyledToast(
          context: part,
          message: 'About the $name',
          actionLabel: 'Undo $name',
          onAction: () => done.add(name),
          duration: null,
        );
      }
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(done, ['list']);
      await tester.pumpAndSettle();
      expect(find.text('About the list'), findsNothing);
      expect(find.text('About the letter'), findsOne);
    });

    testWidgets('a mouse only keeps those that it is on', (tester) async {
      await open(tester);
      showStyledToast(context: list, message: 'Deleted');
      showStyledToast(context: letter, message: 'Saved');
      await appear(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Saved')));
      await mouse.moveBy(const Offset(1, 0));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Deleted'), findsNothing);
      expect(find.text('Saved'), findsOne);
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
      expect(layer, findsNothing);
    });

    testWidgets('what is between them can be pressed', (tester) async {
      var presses = 0;
      await open(
        tester,
        around: (panes) => Stack(
          children: [
            panes,
            Positioned(
              left: 400,
              top: 100,
              child: StyledButton(
                onPressed: () => presses++,
                child: const Text('Press'),
              ),
            ),
          ],
        ),
      );
      showStyledToast(context: list, message: 'Deleted', duration: null);
      showStyledToast(context: letter, message: 'Saved', duration: null);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Press'));
      expect(presses, 1);
    });
  });
}
