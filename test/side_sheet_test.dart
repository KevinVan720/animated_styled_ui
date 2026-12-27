import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  const height = 600.0, width = 800.0;

  final sheet = find.byWidgetPredicate(
    (widget) => widget is StyledContainer && widget.style.color == blue,
  );

  /// A page with a button that opens a sheet.
  Widget page({
    String? title = 'Filters',
    bool isAtEnd = true,
    Style style = const Style(),
    String? semanticLabel,
    bool isScrollable = true,
    bool enableDrag = true,
    bool barrierDismissible = true,
    ValueChanged<String?>? onClosed,
    TextDirection direction = TextDirection.ltr,
    StyledThemeData? theme,
    WidgetBuilder? builder,
  }) => app(
    direction: direction,
    theme: theme,
    Builder(
      builder: (context) => StyledButton(
        onPressed: () async {
          final result = await showStyledSideSheet<String>(
            context: context,
            title: title,
            isAtEnd: isAtEnd,
            style: const Style(color: blue).merge(style),
            semanticLabel: semanticLabel,
            isScrollable: isScrollable,
            enableDrag: enableDrag,
            barrierDismissible: barrierDismissible,
            builder: builder ?? (context) => const Text('In the sheet'),
          );
          onClosed?.call(result);
        },
        child: const Text('Open'),
      ),
    ),
  );

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('gives back what it is closed with', (tester) async {
    final results = <String?>[];
    await tester.pumpWidget(
      page(
        onClosed: results.add,
        builder: (context) => StyledButton(
          onPressed: () => Navigator.pop(context, 'green'),
          child: const Text('Green'),
        ),
      ),
    );
    await open(tester);
    await tester.tap(find.text('Green'));
    await tester.pumpAndSettle();
    expect(results, ['green']);
    expect(find.text('Green'), findsNothing);

    // Beside it, by a key or with its own button, there is no result.
    for (final (index, close) in <Future<void> Function()>[
      () => tester.tapAt(const Offset(10, 300)),
      () => tester.pressKey(LogicalKeyboardKey.escape),
      () => tester.tap(find.bySemanticsLabel('Close')),
    ].indexed) {
      await open(tester);
      expect(find.text('Green'), findsOne);
      await close();
      await tester.pumpAndSettle();
      expect(find.text('Green'), findsNothing);
      expect(results, hasLength(index + 2));
      expect(results.last, isNull);
    }
  });

  testWidgets('can stay until somebody has chosen something', (tester) async {
    await tester.pumpWidget(page(barrierDismissible: false));
    await open(tester);
    await tester.tapAt(const Offset(10, 300));
    await tester.pumpAndSettle();
    expect(sheet, findsOne);
  });

  for (final direction in TextDirection.values) {
    for (final isAtEnd in [true, false]) {
      final isRight = isAtEnd == (direction == TextDirection.ltr);
      testWidgets('comes from the ${isRight ? 'right' : 'left'} if it is '
          '${isAtEnd ? '' : 'not '}at the end, ${direction.name}', (
        tester,
      ) async {
        await tester.pumpWidget(page(isAtEnd: isAtEnd, direction: direction));
        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        final early = tester.getRect(sheet);
        await tester.pumpAndSettle();
        final late = tester.getRect(sheet);
        expect(late, Rect.fromLTWH(isRight ? width - 360 : 0, 0, 360, height));
        expect(early.left, isRight ? greaterThan(late.left) : lessThan(0));

        // The corners at the edge of the screen aren't round.
        final shape = tester.widget<StyledContainer>(sheet).style.shape!;
        final corners = (shape as RoundedRectangleBorder).borderRadius.resolve(
          direction,
        );
        expect(corners.topLeft == Radius.zero, !isRight);
        expect(corners.topRight == Radius.zero, isRight);

        // Its button is in the corner that is at the end of the title.
        final title = tester.getRect(find.text('Filters'));
        final button = tester.getRect(find.byType(StyledIconButton));
        final isMirrored = direction == TextDirection.rtl;
        expect(button.center.dx < title.center.dx, isMirrored);
        expect(button.center.dy, closeTo(title.center.dy, 1));
        // The cross is as far from the edges as the texts are.
        final cross = tester.getCenter(find.byType(StyledIconButton));
        expect(cross.dy - late.top, 24 + 10);
        expect(
          isMirrored ? cross.dx - late.left : late.right - cross.dx,
          24 + 10,
        );
        expect(
          isMirrored ? late.right - title.right : title.left - late.left,
          24,
        );
      });
    }
  }

  testWidgets('is as wide as its style says, but never covers a page', (
    tester,
  ) async {
    await tester.pumpWidget(page(style: const Style(width: 500)));
    await open(tester);
    expect(tester.getRect(sheet).width, 500);
    tester.resize(const Size(320, 600));
    await tester.pumpAndSettle();
    expect(tester.getRect(sheet), const Rect.fromLTRB(56, 0, 320, 600));
  });

  testWidgets('can have some space around it', (tester) async {
    await tester.pumpWidget(
      page(
        style: const Style(
          width: 300,
          margin: EdgeInsets.fromLTRB(20, 10, 12, 8),
        ),
      ),
    );
    await open(tester);
    expect(
      tester.getRect(sheet),
      const Rect.fromLTRB(width - 12 - 300, 10, width - 12, height - 8),
    );
    // What is around it belongs to the page, or to nobody.
    await tester.tapAt(const Offset(100, 100));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('moves to another width, and stays at its edge', (tester) async {
    Widget view(double width) => page(
      theme: StyledThemeData(
        motion: const StyleMotion.curve(
          Duration(milliseconds: 200),
          Curves.linear,
        ),
        sideSheet: Style(width: width),
      ),
    );
    await tester.pumpWidget(view(300));
    await open(tester);
    await tester.pumpWidget(view(400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(sheet).right, width);
    expect(tester.getRect(sheet).width, closeTo(350, 20));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(sheet),
      const Rect.fromLTRB(width - 400, 0, width, height),
    );

    // A finger still moves it as far as it goes itself.
    final finger = await tester.startGesture(const Offset(600, 400));
    await finger.moveBy(const Offset(30, 0));
    await tester.pump();
    final start = tester.getRect(sheet).left;
    await finger.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(tester.getRect(sheet).left, closeTo(start + 50, 0.1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(sheet).left, width - 400);
  });

  testWidgets('closes if a finger pushes it away', (tester) async {
    await tester.pumpWidget(page());
    await open(tester);
    await tester.fling(find.text('In the sheet'), const Offset(100, 0), 1500);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);

    await tester.pumpWidget(page(enableDrag: false));
    await open(tester);
    await tester.fling(find.text('In the sheet'), const Offset(100, 0), 1500);
    await tester.pumpAndSettle();
    expect(sheet, findsOne);
  });

  testWidgets('has no gap beside it if it bounces', (tester) async {
    await tester.pumpWidget(
      page(
        theme: const StyledThemeData(
          motion: StyleMotion.spring(
            duration: Duration(milliseconds: 300),
            bounce: 0.6,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (!tester.any(sheet)) continue;
      expect(tester.getRect(sheet).right, greaterThanOrEqualTo(width - 0.01));
    }
    await tester.pumpAndSettle();
    expect(tester.getRect(sheet).right, width);
  });

  testWidgets('leaves out a notch, but not with its color', (tester) async {
    tester.resize(const Size(width, height));
    tester.view.padding = const FakeViewPadding(
      left: 44,
      top: 50,
      right: 30,
      bottom: 20,
    );
    for (final title in ['Filters', null]) {
      for (final isAtEnd in [true, false]) {
        await tester.pumpWidget(
          page(
            title: title,
            isAtEnd: isAtEnd,
            isScrollable: false,
            builder: (context) => const SizedBox.expand(child: Text('all')),
          ),
        );
        await open(tester);
        final all = tester.getRect(sheet);
        expect((all.top, all.bottom, all.width), (0, height, 360));
        final content = tester.getRect(find.text('all'));
        expect(content.left - all.left, isAtEnd ? 24 : 44 + 24);
        expect(all.right - content.right, isAtEnd ? 30 + 24 : 24);
        expect(content.bottom, height - 20 - 24);
        if (title == null) {
          expect(content.top, 50 + 24);
        } else {
          final text = tester.getRect(find.text(title));
          expect(text.center.dy, 50 + 24 + 10);
          expect(text.left, content.left);
          expect(content.top, greaterThan(text.bottom));
        }
        await tester.pressKey(LogicalKeyboardKey.escape);
      }
    }
  });

  testWidgets('is above the keyboard', (tester) async {
    tester.resize(const Size(400, 700));
    await tester.pumpWidget(
      page(
        builder: (context) => const Column(
          children: [
            SizedBox(height: 500),
            StyledTextField(labelText: 'Price'),
          ],
        ),
      ),
    );
    await open(tester);
    await tester.tap(find.byType(StyledTextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(StyledTextField)).bottom,
      lessThanOrEqualTo(400),
    );
    expect(find.text('Filters').hitTestable(), findsOne);
  });

  testWidgets('gives a list all of its height', (tester) async {
    await tester.pumpWidget(
      page(
        isScrollable: false,
        builder: (context) => Column(
          children: [
            Expanded(
              child: ListView(
                children: [for (var i = 0; i < 60; i++) Text('Song $i')],
              ),
            ),
            StyledButton(onPressed: () {}, child: const Text('Shuffle')),
          ],
        ),
      ),
    );
    await open(tester);
    expect(
      tester.getRect(find.widgetWithText(StyledButton, 'Shuffle')).bottom,
      height - 24,
    );
    await tester.drag(find.text('Song 5'), const Offset(0, -200));
    await tester.pump();
    expect(find.text('Song 0').hitTestable(), findsNothing);
    expect(find.text('Shuffle').hitTestable(), findsOne);
  });

  testWidgets('keeps the focus, and gives it back', (tester) async {
    await tester.pumpWidget(
      page(
        builder: (context) =>
            StyledButton(onPressed: () {}, child: const Text('Apply')),
      ),
    );
    final button = find.widgetWithText(StyledButton, 'Open');
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(sheet, findsOne);
    for (var i = 0; i < 4; i++) {
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(button).outline, isNull);
    }
    // The keys can also reach what closes it.
    final cross = find.byType(StyledIconButton);
    while (tester.lookIn(cross).outline == null) {
      await tester.pressKey(LogicalKeyboardKey.tab);
    }
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(sheet, findsNothing);
    expect(tester.lookIn(button).outline, isNotNull);
  });

  testWidgets('has a name and a heading for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    SemanticsNode route() => find.semantics
        .byPredicate(
          (node) => node.getSemanticsData().flagsCollection.scopesRoute,
        )
        .evaluate()
        .last;
    await tester.pumpWidget(page());
    await open(tester);
    expect(
      route(),
      isSemantics(label: 'Filters', namesRoute: true, scopesRoute: true),
    );
    expect(
      find.semantics
          .byLabel('Filters')
          .evaluate()
          .where((node) => node.getSemanticsData().flagsCollection.isHeader),
      hasLength(1),
    );
    expect(tester.heard('Close'), isSemantics(isButton: true));
    expect(find.semantics.byLabel('Open'), findsNothing);
    await tester.pressKey(LogicalKeyboardKey.escape);

    // It can have another name than the one that everybody sees.
    await tester.pumpWidget(page(semanticLabel: 'Filters for all shoes'));
    await open(tester);
    expect(route().label, 'Filters for all shoes');
    await tester.pressKey(LogicalKeyboardKey.escape);

    // Without a title, all of it is for the content.
    await tester.pumpWidget(page(title: null, semanticLabel: 'Filters'));
    await open(tester);
    expect(tester.heard('Filters'), isSemantics(scopesRoute: true));
    expect(find.byType(StyledIconButton), findsNothing);
    expect(
      tester.getTopLeft(find.text('In the sheet')) - tester.getTopLeft(sheet),
      const Offset(24, 24),
    );
    semantics.dispose();
  });

  testWidgets('has the look of the page that opens it', (tester) async {
    await tester.pumpWidget(
      app(
        StyledTheme(
          data: const StyledThemeData(
            sideSheet: Style(color: blue, padding: EdgeInsets.all(40)),
            dialogTitle: Style(textStyle: TextStyle(color: yellow)),
            iconButton: Style(color: green),
          ),
          child: Builder(
            builder: (context) => StyledButton(
              onPressed: () => showStyledSideSheet<void>(
                context: context,
                title: 'Filters',
                titleStyle: const Style(textStyle: TextStyle(fontSize: 30)),
                builder: (context) => const Text('In the sheet'),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await open(tester);
    expect(tester.lookIn(find.byType(StyledIconButton)).color, green);
    final title = tester.textStyleOf('Filters');
    expect((title.color, title.fontSize), (yellow, 30));
    expect(
      tester.getTopLeft(find.text('Filters')).dx,
      tester.getTopLeft(sheet).dx + 40,
    );
  });
}
