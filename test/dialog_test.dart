import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  /// A page with a button that does something with its context.
  Widget page(
    void Function(BuildContext context) onPressed, {
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
  }) => app(
    theme: theme,
    direction: direction,
    textScale: textScale,
    Builder(
      builder: (context) => StyledButton(
        onPressed: () => onPressed(context),
        child: const Text('Open'),
      ),
    ),
  );

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  /// The box that has this [color].
  Finder box(Color color) => find.byWidgetPredicate(
    (widget) => widget is StyledContainer && widget.style.color == color,
  );

  group('showStyledDialog', () {
    testWidgets('gives back what it is closed with', (tester) async {
      final results = <String?>[];
      await tester.pumpWidget(
        page(
          (context) async => results.add(
            await showStyledDialog<String>(
              context: context,
              builder: (context) => StyledButton(
                onPressed: () => Navigator.pop(context, 'saved'),
                child: const Text('Save'),
              ),
            ),
          ),
        ),
      );
      await open(tester);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(results, ['saved']);
      expect(find.text('Save'), findsNothing);

      // Beside it, or by a key, there is no result.
      await open(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsNothing);
      await open(tester);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('Save'), findsNothing);
      expect(results, ['saved', null, null]);
    });

    testWidgets('can insist on an answer', (tester) async {
      await tester.pumpWidget(
        page(
          (context) => showStyledDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Text('Wait'),
          ),
        ),
      );
      await open(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Wait'), findsOne);
    });

    testWidgets('keeps the focus, and gives it back', (tester) async {
      await tester.pumpWidget(
        page(
          (context) => showStyledDialog<void>(
            context: context,
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledButton(onPressed: () {}, child: const Text('One')),
                StyledButton(onPressed: () {}, child: const Text('Two')),
              ],
            ),
          ),
        ),
      );
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('One'), findsOne);
      final page_ = find.ancestor(
        of: find.text('Open'),
        matching: find.byType(StyledButton),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.lookIn(page_).outline, isNull);
      }
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(tester.lookIn(page_).outline, isNotNull);
    });

    testWidgets('has the look of the page that opens it', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(dialog: Style(color: blue)),
          StyledTheme(
            data: const StyledThemeData(
              dialog: Style(padding: EdgeInsets.all(50)),
              button: Style(color: green),
            ),
            child: Builder(
              builder: (context) => StyledButton(
                onPressed: () => showStyledDialog<void>(
                  context: context,
                  builder: (context) =>
                      StyledButton(onPressed: () {}, child: const Text('Save')),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await open(tester);
      expect(box(blue), findsOne);
      expect(box(green), findsNWidgets(2));
      final gap =
          tester.getTopLeft(
            find.ancestor(
              of: find.text('Save'),
              matching: find.byType(StyledButton),
            ),
          ) -
          tester.getTopLeft(box(blue));
      expect(gap, const Offset(50, 50));
    });

    testWidgets('stays above the keyboard', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        page(
          (context) => showStyledDialog<void>(
            context: context,
            style: const Style(color: blue),
            builder: (context) => const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StyledTextField(labelText: 'Name'),
                SizedBox(height: 200),
                Text('the end'),
              ],
            ),
          ),
        ),
      );
      await open(tester);
      expect(tester.getRect(box(blue)).bottom, greaterThan(400));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(box(blue)).bottom, lessThanOrEqualTo(400));
      // Then there isn't enough space for all of it.
      tester.view.viewInsets = const FakeViewPadding(bottom: 500);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(box(blue)).bottom, lessThanOrEqualTo(200));
      expect(tester.getRect(box(blue)).top, greaterThanOrEqualTo(0));
    });

    testWidgets('stays away from a notch, also while it is long', (
      tester,
    ) async {
      tester.resize(const Size(400, 700));
      tester.view.padding = const FakeViewPadding(
        left: 10,
        top: 60,
        right: 20,
        bottom: 34,
      );
      await tester.pumpWidget(
        page(
          (context) => showStyledDialog<void>(
            context: context,
            style: const Style(color: blue, margin: EdgeInsets.all(24)),
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // What is in the dialog has no notch any more.
                Text('${MediaQuery.paddingOf(context)}'),
                const SizedBox(width: 600, height: 2000),
              ],
            ),
          ),
        ),
      );
      await open(tester);
      expect(
        tester.getRect(box(blue)),
        const Rect.fromLTRB(10 + 24, 60 + 24, 400 - 20 - 24, 700 - 34 - 24),
      );
      expect(find.text('${EdgeInsets.zero}'), findsOne);
    });

    testWidgets('scrolls if it is long', (tester) async {
      await tester.pumpWidget(
        page(
          (context) => showStyledDialog<void>(
            context: context,
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 60; i++)
                  SizedBox(height: 40, child: Text('Line $i')),
              ],
            ),
          ),
        ),
      );
      await open(tester);
      expect(tester.takeException(), isNull);
      await tester.dragUntilVisible(
        find.text('Line 59'),
        find.text('Line 5'),
        const Offset(0, -200),
      );
    });

    testWidgets('has a name for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        page(
          (context) => showStyledDialog<void>(
            context: context,
            semanticLabel: 'Rename',
            builder: (context) => const Text('A name'),
          ),
        ),
      );
      await open(tester);
      expect(
        tester.heard('Rename'),
        isSemantics(namesRoute: true, scopesRoute: true),
      );
      // What is behind it can't be reached.
      expect(find.semantics.byLabel('Open'), findsNothing);
      semantics.dispose();
    });

    /// An app that says nothing about its texts, so they are white.
    Widget bare(WidgetBuilder page) => WidgetsApp(
      color: ink,
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      home: Builder(builder: page),
    );

    testWidgets('looks like a page that sets its own texts', (tester) async {
      late BuildContext page;
      await tester.pumpWidget(
        bare((context) {
          page = context;
          return const ColoredBox(
            color: paper,
            child: DefaultTextStyle(
              style: TextStyle(color: ink, fontSize: 15),
              child: Text('page'),
            ),
          );
        }),
      );
      showStyledDialog<void>(
        context: page,
        builder: (context) => const Text('In front'),
      ).ignore();
      await tester.pumpAndSettle();
      expect(box(paper), findsOne);
      final style = tester.textStyleOf('In front');
      expect((style.color, style.fontSize), (ink, 15));
    });

    testWidgets('does not take a button for the page', (tester) async {
      final button = StyledButton(onPressed: () {}, child: const Text('Go'));
      const field = StyledField(
        labelText: 'Name',
        labelStyle: Style(textStyle: TextStyle(color: blue)),
        child: SizedBox(),
      );
      const texts = DefaultTextStyle(
        style: TextStyle(color: ink),
        child: Column(
          children: [
            Text('page'),
            DefaultTextStyle(
              style: TextStyle(color: red),
              child: Text('red'),
            ),
          ],
        ),
      );
      const others = DefaultTextStyle(
        style: TextStyle(color: green),
        child: Text('green'),
      );
      for (final (children, color) in [
        // Nothing says what the texts of the page are like, so they are white.
        ([button], paper),
        ([button, texts], ink),
        ([field, texts], ink),
        // The first texts are those of the page.
        ([texts, others], ink),
      ]) {
        late BuildContext page;
        await tester.pumpWidget(
          bare((context) {
            page = context;
            return Column(children: children);
          }),
        );
        showStyledDialog<void>(
          context: page,
          builder: (context) => const Text('In front'),
        ).ignore();
        await tester.pumpAndSettle();
        expect(tester.textStyleOf('In front').color, color);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('can be opened with the navigator of the app', (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        app(
          navigator: navigator,
          theme: const StyledThemeData(dialog: Style(color: blue)),
          const Text('page'),
        ),
      );
      showStyledDialog<void>(
        context: navigator.currentContext!,
        builder: (context) => const Text('Hello'),
      ).ignore();
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOne);
      expect(box(blue), findsOne);
    });
  });

  group('showStyledAlert', () {
    Future<bool?>? answer;
    Widget delete({TextDirection direction = TextDirection.ltr}) => page(
      direction: direction,
      theme: const StyledThemeData(errorColor: red, accentColor: blue),
      (context) => answer = showStyledAlert<bool>(
        context: context,
        title: 'Delete it?',
        message: 'This cannot be undone.',
        actions: const [
          StyledAlertAction('Keep it', value: false),
          StyledAlertAction('Delete', value: true, isDestructive: true),
        ],
      ),
    );

    testWidgets('gives back the value of an action', (tester) async {
      await tester.pumpWidget(delete());
      await open(tester);
      expect(find.text('This cannot be undone.'), findsOne);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
      await open(tester);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
    });

    testWidgets('waits for an answer, and does not delete by accident', (
      tester,
    ) async {
      await tester.pumpWidget(delete());
      await open(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Delete it?'), findsOne);
      // Whoever just presses a key gets the harmless answer.
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('Delete it?'), findsNothing);
      expect(await answer, isFalse);
    });

    testWidgets('leaves the focus to a text field in it', (tester) async {
      String? name;
      await tester.pumpWidget(
        page(
          (context) => showStyledAlert<void>(
            context: context,
            title: 'New name',
            content: StyledTextField(
              autofocus: true,
              onChanged: (text) => name = text,
            ),
            actions: const [
              StyledAlertAction('Cancel'),
              StyledAlertAction('OK'),
            ],
          ),
        ),
      );
      await open(tester);
      tester.testTextInput.enterText('Ada');
      await tester.pump();
      expect(name, 'Ada');
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('has a red button for something destructive', (tester) async {
      await tester.pumpWidget(delete());
      await open(tester);
      expect(
        find.ancestor(of: find.text('Delete'), matching: box(red)),
        findsOne,
      );
      expect(box(blue), findsOne);
      expect(
        find.ancestor(of: find.text('Keep it'), matching: box(blue)),
        findsNothing,
      );
    });

    for (final direction in TextDirection.values) {
      testWidgets('has its main action at the end, ${direction.name}', (
        tester,
      ) async {
        await tester.pumpWidget(delete(direction: direction));
        await open(tester);
        final keep = tester.getCenter(find.text('Keep it')).dx;
        final delete_ = tester.getCenter(find.text('Delete')).dx;
        expect(delete_ > keep, direction == TextDirection.ltr);
      });
    }

    testWidgets('is an alert for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(delete());
      await open(tester);
      final route = find.semantics.byPredicate(
        (node) => node.getSemanticsData().flagsCollection.scopesRoute,
      );
      expect(route.evaluate().last.getSemanticsData().role.name, 'alertDialog');
      semantics.dispose();
    });

    testWidgets('has a heading for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(delete());
      await open(tester);
      expect(tester.heard('Delete it?'), isSemantics(isHeader: true));
      semantics.dispose();
    });

    testWidgets('can be read with the keyboard if it is long', (tester) async {
      await tester.pumpWidget(
        page(
          (context) => showStyledAlert<void>(
            context: context,
            title: 'What is new',
            message: [for (var i = 1; i <= 80; i++) 'Line $i'].join('\n'),
            actions: const [StyledAlertAction('Close')],
          ),
        ),
      );
      await open(tester);
      final title = find.text('What is new');
      double top() => tester.getTopLeft(title).dy;
      final start = top();
      // The button has the focus, but it isn't in the text.
      await tester.pressKey(LogicalKeyboardKey.pageDown);
      expect(top(), lessThan(start - 150));
      expect(find.text('Close').hitTestable(), findsOne);
      await tester.pressKey(LogicalKeyboardKey.pageUp);
      expect(top(), start);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(title, findsNothing);
    });

    testWidgets('fits on a small phone with large texts', (tester) async {
      tester.resize(const Size(320, 480));
      await tester.pumpWidget(
        page(
          textScale: 2.5,
          (context) => showStyledAlert<void>(
            context: context,
            title: 'Delete all of the selected photographs?',
            message: 'They will be gone on all of your devices. ' * 5,
            actions: const [
              StyledAlertAction('Keep the photographs'),
              StyledAlertAction('Hide the photographs'),
              StyledAlertAction('Delete the photographs'),
            ],
            style: const Style(color: blue),
          ),
        ),
      );
      await open(tester);
      expect(tester.takeException(), isNull);
      // Even the buttons need more space than there is, so they scroll, too.
      final all = tester.getRect(box(blue)).deflate(20);
      for (final action in ['Keep', 'Delete', 'Hide', 'Delete']) {
        final text = find.text('$action the photographs');
        await tester.ensureVisible(text);
        await tester.pumpAndSettle();
        expect(all.expandToInclude(tester.getRect(text)), all, reason: action);
      }
      await tester.tap(find.text('Delete the photographs'));
      await tester.pumpAndSettle();
      expect(find.text('Delete the photographs'), findsNothing);
    });
  });

  testWidgets('Something dangerous has a red text if it is not the last one', (
    tester,
  ) async {
    await tester.pumpWidget(
      page(
        theme: const StyledThemeData(errorColor: red),
        (context) => showStyledAlert<void>(
          context: context,
          title: 'Keep it?',
          actions: const [
            StyledAlertAction('Delete', isDestructive: true),
            StyledAlertAction('Keep'),
          ],
        ),
      ),
    );
    await open(tester);
    expect(tester.textStyleOf('Delete').color, red);
    expect(tester.textStyleOf('Keep').color, isNot(red));
  });

  group('showStyledSheet', () {
    Widget sheet({
      List<double>? heightFractions,
      bool enableDrag = true,
      Widget Function(BuildContext context)? builder,
    }) => page(
      (context) => showStyledSheet<String>(
        context: context,
        heightFractions: heightFractions,
        enableDrag: enableDrag,
        style: const Style(color: blue),
        semanticLabel: 'Options',
        builder:
            builder ??
            (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 200, child: Text('In the sheet')),
                StyledButton(
                  onPressed: () => Navigator.pop(context, 'done'),
                  child: const Text('Done'),
                ),
              ],
            ),
      ),
    );

    testWidgets('only closes with a tap beside it', (tester) async {
      await tester.pumpWidget(sheet());
      await open(tester);
      final place = tester.getRect(box(blue));
      await tester.tapAt(place.bottomLeft + const Offset(30, -30));
      await tester.pumpAndSettle();
      expect(find.text('In the sheet'), findsOne);
      await tester.tapAt(place.topLeft + const Offset(30, -30));
      await tester.pumpAndSettle();
      expect(find.text('In the sheet'), findsNothing);
    });

    testWidgets('comes from below, and is as high as its content', (
      tester,
    ) async {
      await tester.pumpWidget(sheet());
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final early = tester.getRect(box(blue)).top;
      await tester.pumpAndSettle();
      final late = tester.getRect(box(blue));
      expect(late.top, lessThan(early));
      expect(late.bottom, greaterThanOrEqualTo(600));
      expect(late.top, greaterThan(200));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('In the sheet'), findsNothing);
    });

    testWidgets('closes if it is pulled down', (tester) async {
      await tester.pumpWidget(sheet());
      await open(tester);
      await tester.fling(find.text('In the sheet'), const Offset(0, 200), 1500);
      await tester.pumpAndSettle();
      expect(find.text('In the sheet'), findsNothing);

      // Not far enough, so it comes back.
      await open(tester);
      final top = tester.getRect(box(blue)).top;
      final finger = await tester.startGesture(
        tester.getCenter(find.text('In the sheet')),
      );
      await finger.moveBy(const Offset(0, 20));
      await finger.moveBy(const Offset(0, 20));
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(box(blue)).top, closeTo(top, 0.5));
    });

    testWidgets('only needs its content', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 180);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        page(
          (context) => showStyledSheet<void>(
            context: context,
            style: const Style(color: blue),
            builder: (context) =>
                const SizedBox(height: 2000, child: Text('In the sheet')),
          ),
        ),
      );
      await open(tester);
      // It leaves out the top of the screen, where the time is.
      expect(tester.getRect(box(blue)).top, greaterThanOrEqualTo(60));
      // And it can be pulled down.
      await tester.flingFrom(
        const Offset(400, 300),
        const Offset(0, 200),
        1500,
      );
      await tester.pumpAndSettle();
      expect(find.text('In the sheet'), findsNothing);
    });

    testWidgets('stays where it is without a drag', (tester) async {
      await tester.pumpWidget(sheet(enableDrag: false));
      await open(tester);
      await tester.fling(find.text('In the sheet'), const Offset(0, 200), 1500);
      await tester.pumpAndSettle();
      expect(find.text('In the sheet'), findsOne);
      await tester.tapAt(const Offset(400, 20));
      await tester.pumpAndSettle();
      expect(find.text('In the sheet'), findsNothing);
    });

    testWidgets('can rest at several heights', (tester) async {
      await tester.pumpWidget(
        sheet(
          heightFractions: const [0.4, 0.9],
          builder: (context) => Column(
            children: [
              for (var i = 0; i < 40; i++)
                SizedBox(height: 40, child: Text('Song $i')),
            ],
          ),
        ),
      );
      await open(tester);
      double height() => 600 - tester.getRect(box(blue)).top;
      // Including the margin above it, which is 16.
      expect(height(), closeTo(600 * 0.4 - 16, 0.5));
      await tester.fling(find.text('Song 1'), const Offset(0, -100), 1500);
      await tester.pumpAndSettle();
      expect(height(), closeTo(600 * 0.9 - 16, 0.5));
      // Now the content scrolls.
      final before = tester.getTopLeft(find.text('Song 2')).dy;
      await tester.drag(find.text('Song 5'), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(height(), closeTo(600 * 0.9 - 16, 0.5));
      expect(tester.getTopLeft(find.text('Song 2')).dy, lessThan(before - 50));
    });

    testWidgets('can have several lists', (tester) async {
      await tester.pumpWidget(
        page(
          (context) => showStyledSheet<void>(
            context: context,
            isScrollable: false,
            builder: (context) => Row(
              children: [
                for (final name in ['Hour', 'Minute'])
                  Expanded(
                    child: ListView(
                      children: [for (var i = 0; i < 60; i++) Text('$name $i')],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await open(tester);
      // On a computer, a scrollbar appears then.
      await tester.drag(find.text('Minute 3'), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.text('Hour 0').hitTestable(), findsOne);
      expect(find.text('Minute 0').hitTestable(), findsNothing);
      await tester.drag(find.text('Hour 3'), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(find.text('Hour 0').hitTestable(), findsNothing);
    }, variant: TargetPlatformVariant.all());

    testWidgets('has a handle that can be used without a finger', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(sheet());
      await open(tester);
      expect(
        tester.heard('Options'),
        isSemantics(namesRoute: true, scopesRoute: true),
      );
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('In the sheet'), findsNothing);
      semantics.dispose();
    });

    testWidgets('is above the keyboard', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        sheet(builder: (context) => const StyledTextField(labelText: 'Name')),
      );
      await open(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(StyledTextField)).bottom,
        lessThanOrEqualTo(400),
      );
    });
  });

  group('If the app turns dark,', () {
    final kinds = <String, void Function(BuildContext context)>{
      'a dialog': (context) => showStyledDialog<void>(
        context: context,
        builder: (context) => const Text('In front'),
      ).ignore(),
      'an alert': (context) => showStyledAlert<void>(
        context: context,
        title: 'In front',
        actions: const [StyledAlertAction('OK')],
      ).ignore(),
      'a sheet': (context) => showStyledSheet<void>(
        context: context,
        builder: (context) => const Text('In front'),
      ).ignore(),
      'a toast': (context) => showStyledToast(
        context: context,
        message: 'In front',
        duration: null,
      ),
    };
    for (final MapEntry(key: name, value: show) in kinds.entries) {
      testWidgets('$name does so, too', (tester) async {
        // The page itself says what it looks like, as those of Material do.
        Widget view({required bool isDark, required Color accent}) => app(
          StyledTheme(
            data: StyledThemeData(
              accentColor: accent,
              dialog: Style(side: BorderSide(color: accent)),
              sheet: Style(side: BorderSide(color: accent)),
              toast: Style(side: BorderSide(color: accent)),
            ),
            child: ColoredBox(
              color: isDark ? const Color(0xFF121214) : paper,
              child: DefaultTextStyle(
                style: TextStyle(color: isDark ? paper : ink, fontSize: 14),
                child: const Text('page'),
              ),
            ),
          ),
        );
        Color color(String text) => tester.textStyleOf(text).color!;
        Finder outline(Color color) => find.byWidgetPredicate(
          (it) => it is StyledContainer && it.style.side?.color == color,
        );

        await tester.pumpWidget(view(isDark: false, accent: blue));
        show(tester.element(find.text('page')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final before = color('In front');
        expect(outline(blue), findsOne);
        await tester.pumpWidget(view(isDark: true, accent: yellow));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(color('page'), paper);
        final after = color('In front');
        // A toast has the opposite colors.
        final isLight = after.computeLuminance() > 0.5;
        expect(before.computeLuminance() > 0.5, !isLight);
        expect(isLight, name != 'a toast');
        expect(outline(yellow), findsOne);
        expect(outline(blue), findsNothing);
      });
    }
  });
}
