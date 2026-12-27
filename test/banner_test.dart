import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final banner = find.byType(StyledBanner);
  final below = find.text('below');
  final cross = find.byWidgetPredicate(
    (widget) => widget is StyledGlyph && widget.role == RawGlyph.close,
  );

  /// A page with something below the banner.
  Widget page(
    Widget? banner, {
    StyledThemeData? theme,
    bool disableAnimations = false,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
  }) => app(
    isCentered: false,
    theme: theme,
    disableAnimations: disableAnimations,
    direction: direction,
    textScale: textScale,
    Column(
      children: [
        ?banner,
        StyledButton(onPressed: () {}, child: const Text('below')),
      ],
    ),
  );

  double top(WidgetTester tester) => tester.getTopLeft(below).dy;

  /// Everything below goes to its new place without a jump. Returns how far
  /// that is.
  Future<double> move(WidgetTester tester) async {
    final first = top(tester);
    var last = first;
    var steps = 0;
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 8));
      expect((top(tester) - last).abs(), lessThan(12));
      if (top(tester) != last) steps++;
      last = top(tester);
    }
    expect(steps, isNot(inInclusiveRange(1, 9)));
    return last - first;
  }

  const offline = StyledBanner(
    tone: StyledTone.warning,
    title: 'Offline',
    message: 'Saved later',
  );

  group('It makes space for itself', () {
    testWidgets('if it is added to a page', (tester) async {
      await tester.pumpWidget(page(null));
      await tester.pumpWidget(page(offline));
      expect(await move(tester), greaterThan(50));
      expect(tester.getSize(banner).width, 800);
    });

    testWidgets('but is just there in a new page', (tester) async {
      await tester.pumpWidget(page(offline));
      final there = top(tester);
      expect(there, greaterThan(50));
      await tester.pumpAndSettle();
      expect(top(tester), there);
    });

    testWidgets('but is just there in a list', (tester) async {
      // Otherwise, everything would jump while somebody scrolls back to it.
      Widget list(List<Widget> children) => app(ListView(children: children));
      await tester.pumpWidget(list(const [Text('row')]));
      await tester.pumpWidget(list(const [offline, Text('row')]));
      final there = tester.getSize(banner);
      expect(there.height, greaterThan(50));
      await tester.pumpAndSettle();
      expect(tester.getSize(banner), there);
    });
  });

  testWidgets('It comes and goes', (tester) async {
    Widget build({required bool isShown}) =>
        page(StyledBanner(isShown: isShown, message: 'Offline'));
    await tester.pumpWidget(build(isShown: false));
    expect(find.text('Offline'), findsNothing);
    expect(tester.getSize(banner).height, 0);
    await tester.pumpWidget(build(isShown: true));
    final way = await move(tester);
    expect(way, greaterThan(40));
    await tester.pumpWidget(build(isShown: false));
    expect(find.text('Offline'), findsOne);
    expect(await move(tester), -way);
    expect(find.text('Offline'), findsNothing);

    // It can turn around on its way.
    await tester.pumpWidget(build(isShown: true));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    final there = top(tester);
    await tester.pumpWidget(build(isShown: false));
    expect(top(tester), moreOrLessEquals(there, epsilon: 4));
    expect(await move(tester), lessThan(0));
    expect(find.text('Offline'), findsNothing);
  });

  testWidgets('Without motion, there is no gap', (tester) async {
    Widget build({required bool isShown}) => page(
      StyledBanner(isShown: isShown, message: 'Offline'),
      disableAnimations: true,
    );
    await tester.pumpWidget(build(isShown: false));
    final alone = top(tester);
    await tester.pumpWidget(build(isShown: true));
    expect(top(tester), greaterThan(alone + 40));
    await tester.pumpWidget(build(isShown: false));
    expect(top(tester), alone);
    expect(find.text('Offline'), findsNothing);
  });

  group('Somebody can close it', () {
    /// An app that takes it away as soon as it hears about that.
    Widget dismissible(List<String> heard, {bool disableAnimations = false}) =>
        Keeper(
          true,
          builder: (isThere, onChanged) => page(
            disableAnimations: disableAnimations,
            isThere
                ? StyledBanner(
                    message: 'Offline',
                    onDismissed: () {
                      heard.add('dismissed');
                      onChanged(false);
                    },
                  )
                : null,
          ),
        );

    testWidgets('and then it goes away before the app hears it', (
      tester,
    ) async {
      final heard = <String>[];
      await tester.pumpWidget(dismissible(heard));
      await tester.tap(cross);
      expect(heard, isEmpty);
      // Nobody can do that twice.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tap(cross, warnIfMissed: false);
      expect(await move(tester), lessThan(-40));
      expect(heard, ['dismissed']);
      expect(banner, findsNothing);
    });

    testWidgets('and at once without motion', (tester) async {
      final heard = <String>[];
      await tester.pumpWidget(dismissible(heard, disableAnimations: true));
      await tester.tap(cross);
      await tester.pump();
      expect(heard, ['dismissed']);
      expect(banner, findsNothing);
    });

    testWidgets('and it can come back later', (tester) async {
      Widget build({required bool isShown}) => page(
        StyledBanner(isShown: isShown, message: 'Offline', onDismissed: () {}),
      );
      await tester.pumpWidget(build(isShown: true));
      await tester.tap(cross);
      await tester.pumpAndSettle();
      expect(find.text('Offline'), findsNothing);
      await tester.pumpWidget(build(isShown: false));
      await tester.pumpAndSettle();
      await tester.pumpWidget(build(isShown: true));
      expect(await move(tester), greaterThan(40));
      expect(find.text('Offline'), findsOne);
    });

    testWidgets('and a new message comes back', (tester) async {
      Widget build(String message) =>
          page(StyledBanner(message: message, onDismissed: () {}));
      await tester.pumpWidget(build('Offline'));
      final there = tester.getSize(banner);

      // The old one is still on its way out, and turns around.
      await tester.tap(cross);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final onItsWay = top(tester);
      await tester.pumpWidget(build('The payment has failed'));
      expect(top(tester), moreOrLessEquals(onItsWay, epsilon: 4));
      await tester.pumpAndSettle();
      expect(tester.getSize(banner), there);
      expect(find.text('The payment has failed'), findsOne);
      expect(find.text('Offline'), findsNothing);

      // The old one is gone.
      await tester.tap(cross);
      await tester.pumpAndSettle();
      expect(tester.getSize(banner).height, 0);
      await tester.pumpWidget(build('The payment has failed'));
      expect(await move(tester), 0);
      await tester.pumpWidget(build('Offline'));
      expect(await move(tester), greaterThan(40));
      expect(tester.getSize(banner), there);
    });

    testWidgets('with the keyboard, and go on from there', (tester) async {
      final heard = <String>[];
      await tester.pumpWidget(dismissible(heard));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(heard, ['dismissed']);
      expect(tester.lookIn(find.byType(StyledButton)).outline, isNotNull);
    });

    testWidgets('and leave the page in the meantime', (tester) async {
      final heard = <String>[];
      await tester.pumpWidget(dismissible(heard));
      await tester.tap(cross);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pumpWidget(app(const Text('Another page')));
      await tester.pumpAndSettle();
      expect(heard, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('It can go away because of a button in it', (tester) async {
    await tester.pumpWidget(
      Keeper(
        true,
        builder: (isShown, onChanged) => page(
          StyledBanner(
            isShown: isShown,
            message: 'Offline',
            actions: [
              StyledButton(
                onPressed: () => onChanged(false),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(find.text('Retry'), findsNothing);
    expect(
      tester.lookIn(find.widgetWithText(StyledButton, 'below')).outline,
      isNotNull,
    );
  });

  testWidgets('What it says is still there while it goes away', (tester) async {
    // An app often has no message any more.
    Widget build(String? message) => page(
      StyledBanner(
        isShown: message != null,
        tone: message == null ? StyledTone.neutral : StyledTone.error,
        message: message ?? '',
      ),
    );
    await tester.pumpWidget(build('Offline'));
    final color = tester.lookIn(banner).color;
    await tester.pumpWidget(build(null));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Offline'), findsOne);
    expect(find.text(''), findsNothing);
    expect(tester.lookIn(banner).color, color);
    await tester.pumpAndSettle();
    expect(find.text('Offline'), findsNothing);
    await tester.pumpWidget(build('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Back'), findsOne);
  });

  testWidgets('A longer text can come along with one more button', (
    tester,
  ) async {
    Widget build({required bool isLong}) => page(
      SizedBox(
        width: 500,
        child: StyledBanner(
          message: isLong ? 'The server can not be reached. ' * 6 : 'Wait',
          actions: [
            StyledButton(onPressed: () {}, child: const Text('Try again')),
            if (isLong)
              StyledButton(onPressed: () {}, child: const Text('Get help')),
          ],
        ),
      ),
    );
    await tester.pumpWidget(build(isLong: false));
    await tester.pumpWidget(build(isLong: true));
    expect(await move(tester), greaterThan(40));
    await tester.pumpWidget(build(isLong: false));
    expect(await move(tester), lessThan(-40));
  });

  testWidgets('What is in it can change without a jump', (tester) async {
    StyledButton button(String label) =>
        StyledButton(onPressed: () {}, child: Text(label));
    for (final next in [
      const StyledBanner(message: 'Offline'),
      const StyledBanner(title: 'Offline', message: 'Saved later'),
      StyledBanner(
        title: 'Offline',
        message: 'Everything is saved later. ' * 9,
      ),
      StyledBanner(
        tone: StyledTone.error,
        title: 'Offline',
        message: 'Everything is saved later. ' * 9,
        onDismissed: () {},
        actions: [button('Retry')],
      ),
      StyledBanner(tone: StyledTone.success, title: 'Back', onDismissed: () {}),
      const StyledBanner(title: 'Back'),
    ]) {
      await tester.pumpWidget(page(next));
      await move(tester);
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Back'), findsOne);
    expect(find.text('Retry'), findsNothing);
  });

  group('Everything is in line', () {
    const icon = SizedBox.square(key: ValueKey('icon'), dimension: 18);
    for (final direction in TextDirection.values) {
      for (final (name, title, message, textScale) in [
        ('one line', null, 'Offline', 1.0),
        ('two lines', 'Offline', 'Saved later', 1.0),
        ('large letters', 'Offline', 'Saved later', 2.0),
      ]) {
        testWidgets('with $name, ${direction.name}', (tester) async {
          await tester.pumpWidget(
            page(
              direction: direction,
              textScale: textScale,
              StyledBanner(
                icon: icon,
                title: title,
                message: message,
                onDismissed: () {},
              ),
            ),
          );
          final box = tester.getRect(
            find
                .byWidgetPredicate(
                  (widget) =>
                      widget is StyledContainer && widget.style.shape != null,
                )
                .first,
          );
          final text = tester.getRect(find.text('Offline'));
          final mark = tester.getRect(find.byWidget(icon));
          final close = tester.getRect(cross);
          expect(mark.center.dy, moreOrLessEquals(text.center.dy, epsilon: 3));
          expect(close.center.dy, moreOrLessEquals(mark.center.dy));
          final (start, end) = direction == TextDirection.ltr
              ? (mark.left - box.left, box.right - close.right)
              : (box.right - mark.right, close.left - box.left);
          expect(start, 16);
          expect(end, moreOrLessEquals(16, epsilon: 1));
          if (message == 'Offline') {
            expect(text.center.dy, moreOrLessEquals(box.center.dy, epsilon: 3));
          }
        });
      }
    }

    testWidgets('16 from the edges', (tester) async {
      await tester.pumpWidget(page(offline));
      final box = tester.getRect(banner);
      expect(tester.getTopLeft(find.text('Offline')).dy, box.top + 16);
      expect(
        tester.getBottomLeft(find.text('Saved later')).dy,
        box.bottom - 16,
      );
    });
  });

  testWidgets('Its buttons are below the texts if there is no space', (
    tester,
  ) async {
    tester.resize(const Size(800, 600));
    Widget build(TextDirection direction) => page(
      direction: direction,
      StyledBanner(
        message: 'Everything is saved later. ' * 6,
        actions: [
          for (final label in ['Retry', 'Later'])
            StyledButton(onPressed: () {}, child: Text(label)),
        ],
      ),
    );
    Rect text() => tester.getRect(find.textContaining('Everything'));
    Rect button(String label) =>
        tester.getRect(find.widgetWithText(StyledButton, label));
    await tester.pumpWidget(build(TextDirection.ltr));
    expect(button('Retry').left, greaterThan(text().right));
    expect(button('Later').right, 800 - 16);
    tester.resize(const Size(360, 600));
    await tester.pumpAndSettle();
    expect(button('Retry').top, greaterThan(text().bottom));
    expect(button('Retry').left, text().left);
    expect(tester.getRect(banner).bottom - button('Later').bottom, 16);
    await tester.pumpWidget(build(TextDirection.rtl));
    await tester.pumpAndSettle();
    expect(button('Retry').right, text().right);
  });

  testWidgets('It looks like what it means', (tester) async {
    Style look() => tester.lookIn(banner);
    final looks = <Color?>{};
    for (final tone in StyledTone.values) {
      await tester.pumpWidget(page(StyledBanner(tone: tone, message: 'Text')));
      looks.add(look().color);
    }
    // Without a theme, the accent is only darker.
    expect(looks, hasLength(StyledTone.values.length));

    // An icon of its own has that color, too.
    late Color? color;
    await tester.pumpWidget(
      page(
        theme: const StyledThemeData(errorColor: red),
        StyledBanner(
          tone: StyledTone.error,
          icon: Builder(
            builder: (context) {
              color = IconTheme.of(context).color;
              return const SizedBox();
            },
          ),
          message: 'Text',
        ),
      ),
    );
    expect(color, red);
  });

  testWidgets('It can look different', (tester) async {
    await tester.pumpWidget(page(null));
    final alone = top(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      page(
        theme: const StyledThemeData(
          banner: Style(color: yellow, padding: EdgeInsets.all(30)),
          bannerTitle: Style(textStyle: TextStyle(color: red, fontSize: 30)),
        ),
        const StyledBanner(
          title: 'Offline',
          message: 'Saved later',
          style: Style(color: blue, margin: EdgeInsets.all(10)),
          titleStyle: Style(textStyle: TextStyle(color: paper)),
        ),
      ),
    );
    expect(tester.lookIn(banner).color, blue);
    expect(tester.textStyleOf('Offline').color, paper);
    expect(tester.textStyleOf('Offline').fontSize, 30);
    expect(tester.getTopLeft(find.text('Offline')), const Offset(40, 40));
    // Its margin goes away along with it.
    await tester.pumpWidget(
      page(
        const StyledBanner(
          isShown: false,
          message: 'Saved later',
          style: Style(margin: EdgeInsets.all(10)),
        ),
      ),
    );
    await move(tester);
    expect(top(tester), alone);
  });

  testWidgets('It can move in another way', (tester) async {
    Widget build({required bool isShown}) => page(
      StyledBanner(
        isShown: isShown,
        message: 'Offline',
        style: const Style(
          motion: StyleMotion.curve(Duration(seconds: 1)),
          hidden: Style(offset: Offset(100, 0)),
        ),
      ),
    );
    await tester.pumpWidget(build(isShown: true));
    final there = tester.getTopLeft(find.text('Offline')).dx;
    expect(there, 16);
    await tester.pumpWidget(build(isShown: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final way = tester.getTopLeft(find.text('Offline')).dx - there;
    expect(way, inExclusiveRange(20, 90));
    await tester.pumpAndSettle();
  });

  testWidgets('It fits on a small phone with large letters', (tester) async {
    tester.resize(const Size(320, 700));
    await tester.pumpWidget(
      page(
        textScale: 2,
        StyledBanner(
          tone: StyledTone.warning,
          title: 'You are offline',
          message: 'Your changes are saved as soon as you are back.',
          actions: [
            StyledButton(onPressed: () {}, child: const Text('Try it again')),
          ],
          onDismissed: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  group('For a screen reader', () {
    testWidgets('it is one message with its buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget build({required bool isShown}) => page(
        StyledBanner(
          isShown: isShown,
          tone: StyledTone.warning,
          title: 'Offline',
          message: 'Saved later',
          actions: [StyledButton(onPressed: () {}, child: const Text('Retry'))],
          onDismissed: () {},
        ),
      );
      await tester.pumpWidget(build(isShown: true));
      expect(
        tester.heard('Offline\nSaved later'),
        isSemantics(isLiveRegion: true, hasTapAction: false),
      );
      for (final label in ['Retry', 'Close']) {
        expect(
          tester.heard(label),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
      }
      // Nobody hears it while it goes away.
      await tester.pumpWidget(build(isShown: false));
      await tester.pump();
      expect(find.semantics.byLabel(RegExp('Offline')), findsNothing);
      await tester.pumpAndSettle();
      semantics.dispose();
    });

    testWidgets(
      'it is said when it appears or changes, on every platform',
      (tester) async {
        final semantics = tester.ensureSemantics();
        List<String> said() => [
          for (final it in tester.takeAnnouncements()) it.message,
        ];
        final isPhone =
            defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS;
        await tester.pumpWidget(page(null));
        await tester.pumpWidget(page(offline));
        await tester.pumpAndSettle();
        // Phones say everything that is live.
        expect(said(), isPhone ? isEmpty : ['Offline\nSaved later']);
        await tester.pumpWidget(page(const StyledBanner(message: 'Back')));
        await tester.pumpAndSettle();
        expect(said(), isPhone ? isEmpty : ['Back']);
        // If all of the page is new, it is a part of that.
        await tester.pumpWidget(app(const Text('Another page')));
        await tester.pumpWidget(page(offline));
        await tester.pumpAndSettle();
        expect(said(), isEmpty);
        semantics.dispose();
      },
      variant: TargetPlatformVariant.all(excluding: {TargetPlatform.fuchsia}),
      skip: kIsWeb,
    );
  });
}
