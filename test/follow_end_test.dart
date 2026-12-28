import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart';

import 'support/app.dart';
import 'support/film.dart';

/// Where the list is on the page.
final _list = find.byType(ListView);

/// The box of the button that goes back to the end.
final Finder _button = find
    .descendant(
      of: find.byType(RawButton),
      matching: find.byType(LazyContainer),
    )
    .first;

/// The arrow in it. Its place is the one where it is really drawn, also while
/// the button is smaller or somewhere else.
final Finder _arrow = find.byType(StyledGlyph);

/// A list that stays at its end.
void main() {
  late ScrollController controller;
  late List<bool> told;
  late List<int> tapped;
  setUp(() {
    controller = ScrollController();
    told = [];
    tapped = [];
  });
  tearDown(() => controller.dispose());

  /// Some rows that are 30 high.
  Widget log({
    int rows = 20,
    int newCount = 0,
    Size? size = const Size(300, 200),
    Color? color,
    AlignmentGeometry alignment = Alignment.bottomCenter,
    String Function(int count)? newLabel,
    String? semanticLabel,
    Style? style,
  }) {
    final list = StyledFollowEnd(
      controller: controller,
      newCount: newCount,
      alignment: alignment,
      newLabel: newLabel,
      onFollowingChanged: told.add,
      semanticLabel: semanticLabel,
      style: style,
      child: ListView(
        controller: controller,
        padding: EdgeInsets.zero,
        children: [
          for (var row = 0; row < rows; row++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tapped.add(row),
              child: Container(height: 30, color: color, child: Text('r$row')),
            ),
        ],
      ),
    );
    return size == null ? list : SizedBox.fromSize(size: size, child: list);
  }

  /// Shows a page, and waits until everything has stopped.
  Future<void> show(
    WidgetTester tester,
    Widget page, {
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    bool isCentered = true,
    bool disableAnimations = false,
  }) async {
    await tester.pumpWidget(
      filmed(
        app(
          theme: theme,
          direction: direction,
          isCentered: isCentered,
          disableAnimations: disableAnimations,
          page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The same as if somebody scrolls up, so that the button comes.
  Future<void> scrollUp(WidgetTester tester) async {
    controller.jumpTo(controller.offset - 100);
    await tester.pumpAndSettle();
  }

  double below() => controller.position.extentAfter;

  group('The list', () {
    testWidgets('stays at its end while rows come in', (tester) async {
      await show(tester, log());
      expect(below(), 0);
      await tester.pumpWidget(filmed(app(log(rows: 23))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(below(), inExclusiveRange(0, 90));
      await tester.pumpAndSettle();
      expect(below(), 0);
      expect(find.byType(RawButton), findsNothing);
      expect(told, isEmpty);
    });

    testWidgets('stays where somebody reads, until they come back', (
      tester,
    ) async {
      await show(tester, log());
      await tester.drag(_list, const Offset(0, 100));
      await tester.pumpAndSettle();
      expect(told, [false]);
      final place = controller.offset;
      await show(tester, log(rows: 23));
      expect(controller.offset, place);
      await tester.drag(_list, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(told, [false, true]);
      expect(below(), 0);
      expect(find.byType(RawButton), findsNothing);
      await show(tester, log(rows: 25));
      expect(below(), 0);
    });

    testWidgets('goes on if there is nothing below it any more', (
      tester,
    ) async {
      await show(tester, log());
      await scrollUp(tester);
      expect(told, [false]);
      // The same as if the keyboard goes away.
      await show(tester, log(size: const Size(300, 400)));
      expect(below(), 0);
      expect(told, [false, true]);
      expect(find.byType(RawButton), findsNothing);
      await show(tester, log(rows: 25, size: const Size(300, 400)));
      expect(below(), 0);
      // Somebody clears it.
      await scrollUp(tester);
      await show(tester, log(rows: 0));
      expect(told, [false, true, false, true]);
      expect(find.byType(RawButton), findsNothing);
    });

    testWidgets('gets to its end with the motion of the button', (
      tester,
    ) async {
      await show(tester, log(style: const Style(motion: StyleMotion.none)));
      await scrollUp(tester);
      await tester.tap(_button);
      await tester.pump();
      expect(below(), 0);
      await tester.pump();
      await tester.pump();
      expect(find.byType(RawButton), findsNothing);
      // Without a style, it moves there.
      await show(tester, log());
      await scrollUp(tester);
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(below(), greaterThan(50));
    });

    testWidgets('stands still when the row is at the top that has to stay', (
      tester,
    ) async {
      final question = GlobalKey();
      Widget chat(double answer, {double height = 200}) => SizedBox(
        width: 300,
        height: height,
        child: StyledFollowEnd(
          controller: controller,
          keepInView: question,
          onFollowingChanged: told.add,
          child: ListView(
            controller: controller,
            padding: EdgeInsets.zero,
            children: [
              const SizedBox(height: 400),
              SizedBox(key: question, height: 30),
              SizedBox(height: answer),
            ],
          ),
        ),
      );
      double way() =>
          tester.getTopLeft(find.byKey(question)).dy -
          tester.getTopLeft(_list).dy;
      await show(tester, chat(20));
      expect(below(), 0);
      expect(told, isEmpty);
      await show(tester, chat(500));
      expect(way(), 0);
      expect(told, [false]);
      await tester.tap(_button);
      await tester.pumpAndSettle();
      expect(below(), 0);
      expect(told, [false, true]);

      // The end can also come to somebody who reads something older.
      await show(tester, const SizedBox());
      told.clear();
      await show(tester, chat(20));
      await scrollUp(tester);
      expect(told, [false]);
      await show(tester, chat(20, height: 320));
      expect(below(), 0);
      expect(told, [false, true]);
      await show(tester, chat(500, height: 320));
      expect(way(), 0);
      expect(told, [false, true, false]);
    });

    testWidgets('goes to what somebody has just sent, from anywhere', (
      tester,
    ) async {
      final sent = [GlobalKey()];
      Widget chat() => SizedBox(
        width: 300,
        height: 200,
        child: StyledFollowEnd(
          controller: controller,
          keepInView: sent.last,
          onFollowingChanged: told.add,
          child: ListView(
            controller: controller,
            padding: EdgeInsets.zero,
            children: [
              const SizedBox(height: 400),
              for (final key in sent) SizedBox(key: key, height: 30),
            ],
          ),
        ),
      );
      await show(tester, chat());
      await scrollUp(tester);
      final before = controller.offset;
      sent.add(GlobalKey());
      await tester.pumpWidget(filmed(app(chat())));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(controller.offset, greaterThan(before));
      expect(below(), greaterThan(0));
      await tester.pumpAndSettle();
      expect(below(), 0);
      expect(told, [false, true]);
      expect(find.byType(RawButton), findsNothing);
    });

    testWidgets('scrolls if a wheel or a finger moves on the button', (
      tester,
    ) async {
      await show(tester, log());
      await scrollUp(tester);
      final button = tester.getCenter(_button);
      var place = controller.offset;
      void expectToMove(double by) {
        expect(controller.offset, closeTo(place + by, 0.1));
        place = controller.offset;
      }

      // It would stop as soon as the button appears below the mouse.
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(button));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -40)));
      await tester.pumpAndSettle();
      expectToMove(-40);
      await tester.sendEventToBinding(mouse.removePointer());
      await tester.dragFrom(button, const Offset(0, 60));
      await tester.pumpAndSettle();
      expectToMove(-60 + kDragSlopDefault);
      final fingers = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      await fingers.panZoomStart(button);
      await fingers.panZoomUpdate(button, pan: const Offset(0, 30));
      await fingers.panZoomUpdate(button, pan: const Offset(0, 50));
      await fingers.panZoomEnd();
      await tester.pumpAndSettle();
      expect(controller.offset, lessThan(place));
      expect(tapped, isEmpty);
      // It still is a button.
      await tester.tapAt(button);
      await tester.pumpAndSettle();
      expect(below(), 0);
      expect(tapped, isEmpty);
    });

    testWidgets('is not seen at its start on the way to its end', (
      tester,
    ) async {
      final question = GlobalKey();

      /// Shows some rows, and finds out the color of the first one that can be
      /// seen in the next frame. The first ten are red.
      Future<Color> topOf(int rows, {bool hasQuestion = false}) async {
        await tester.pumpWidget(
          filmed(
            app(
              SizedBox(
                width: 300,
                height: 200,
                child: StyledFollowEnd(
                  controller: controller,
                  keepInView: hasQuestion ? question : null,
                  child: ListView(
                    controller: controller,
                    padding: EdgeInsets.zero,
                    children: [
                      for (var row = 0; row < rows; row++)
                        Container(
                          key: row == 0 ? question : null,
                          height: 30,
                          color: row < 10 ? red : blue,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        return colorAt(tester, const Offset(400, 205));
      }

      final page = await topOf(0);
      expect(page, isNot(red));
      // All rows come at once, a little later or right at the start.
      expect(await topOf(40), page);
      expect(await topOf(40), blue);
      await tester.pumpWidget(const SizedBox());
      expect(await topOf(40), page);
      expect(await topOf(40), blue);
      // It glides to a new row that is just below its end.
      await tester.pumpWidget(const SizedBox());
      expect(await topOf(3), red);
      expect(await topOf(9), red);
      // It never leaves a question that has to stay at the top.
      await tester.pumpWidget(const SizedBox());
      expect(await topOf(1, hasQuestion: true), red);
      expect(await topOf(40, hasQuestion: true), red);
      await tester.pumpAndSettle();
      expect(await topOf(40, hasQuestion: true), red);
    });

    testWidgets('also scrolls if there is no row behind the button', (
      tester,
    ) async {
      await show(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: StyledFollowEnd(
            controller: controller,
            child: ListView(
              controller: controller,
              children: const [SizedBox(height: 600)],
            ),
          ),
        ),
      );
      await scrollUp(tester);
      final place = controller.offset;
      await tester.drag(_button, const Offset(0, 60));
      await tester.pumpAndSettle();
      expect(controller.offset, closeTo(place - 60 + kDragSlopDefault, 0.1));
    });

    testWidgets('is all that scrolls below the button', (tester) async {
      var taps = 0;
      await show(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: StyledFollowEnd(
            controller: controller,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    controller: controller,
                    children: const [SizedBox(height: 600)],
                  ),
                ),
                // This isn't the best place for a button.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => taps++,
                  child: const SizedBox(width: 300, height: 60),
                ),
              ],
            ),
          ),
        ),
      );
      await scrollUp(tester);
      final finger = await tester.startGesture(tester.getCenter(_button));
      await tester.pump(const Duration(milliseconds: 200));
      await finger.up();
      await tester.pumpAndSettle();
      expect(taps, 0);
      expect(below(), 0);
    });

    testWidgets('can get another controller', (tester) async {
      await show(tester, log());
      await scrollUp(tester);
      final before = controller;
      addTearDown(before.dispose);
      controller = ScrollController();
      await show(tester, log());
      await tester.drag(_list, const Offset(0, 100));
      await tester.pumpAndSettle();
      await tester.tap(_button);
      await tester.pumpAndSettle();
      expect(below(), 0);
      expect(find.byType(RawButton), findsNothing);
    });
  });

  group('The button', () {
    testWidgets('comes, goes back to the end, and is gone', (tester) async {
      await show(tester, log());
      expect(find.byType(RawButton), findsNothing);
      controller.jumpTo(controller.offset - 100);
      await tester.pump();
      await tester.pump();
      final sizes = [tester.getRect(_arrow).width];
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        sizes.add(tester.getRect(_arrow).width);
      }
      expect(sizes.first / sizes.last, closeTo(0.8, 0.01));
      expect(sizes, [...sizes]..sort());
      expect(tester.getSize(_button), const Size(36, 36));
      await tester.tap(_button);
      await tester.pumpAndSettle();
      expect(below(), 0);
      expect(told, [false, true]);
      expect(find.byType(RawButton), findsNothing);
    });

    testWidgets('gets wider if rows are new, and back', (tester) async {
      await show(tester, log());
      await scrollUp(tester);
      Future<List<Rect>> move(int newCount) async {
        final places = [tester.getRect(_button)];
        await tester.pumpWidget(filmed(app(log(newCount: newCount))));
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          places.add(tester.getRect(_button));
        }
        return places;
      }

      void expectSteady(List<Rect> places) {
        final way = places.last.width - places.first.width;
        expect(way.abs(), greaterThan(20));
        for (var frame = 1; frame < places.length; frame++) {
          final step = places[frame].width - places[frame - 1].width;
          expect(step.sign, anyOf(0, way.sign));
          expect(step.abs(), lessThan(way.abs() * 0.3));
          expect(places[frame].height, 36);
          expect(places[frame].center.dx, closeTo(400, 0.5));
        }
      }

      expectSteady(await move(3));
      expect(find.text('3 new'), findsOne);
      // One more digit is not enough to see it, but it doesn't jump either.
      await move(9);
      final before = tester.getSize(_button).width;
      final places = await move(10);
      expect(find.text('9 new'), findsNothing);
      expect(places[4].width, inExclusiveRange(before, places.last.width));
      expectSteady(await move(0));
      expect(find.textContaining('new'), findsNothing);
      expect(tester.getSize(_button), const Size(36, 36));
    });

    testWidgets('keeps its number until it is gone', (tester) async {
      await show(tester, log(newCount: 3));
      await scrollUp(tester);
      final width = tester.getSize(_button).width;
      await tester.tap(_button);
      // The app has seen that everything is read.
      await tester.pumpWidget(filmed(app(log())));
      await tester.pump(const Duration(milliseconds: 32));
      expect(find.text('3 new'), findsOne);
      expect(tester.renderObject<RenderBox>(_button).size.width, width);
      // Somebody scrolls up before it is gone.
      await tester.drag(_list, const Offset(0, 100));
      await tester.pumpAndSettle();
      expect(find.text('3 new'), findsNothing);
      expect(tester.getSize(_button), const Size(36, 36));
    });

    testWidgets('can have other words', (tester) async {
      final semantics = tester.ensureSemantics();
      Future<void> showWords(int newCount) => show(
        tester,
        log(
          newCount: newCount,
          newLabel: (count) => 'new: $count',
          semanticLabel: 'Down',
        ),
      );
      await showWords(0);
      await scrollUp(tester);
      expect(
        tester.heard('Down'),
        isSemantics(isButton: true, hint: '', tooltip: ''),
      );
      await showWords(2);
      expect(find.text('new: 2'), findsOne);
      expect(tester.heard('new: 2'), isSemantics(hint: 'Down', tooltip: ''));
      semantics.dispose();
    });

    testWidgets('has a tooltip as long as it has no text', (tester) async {
      await show(tester, log());
      await scrollUp(tester);
      final mouse = await tester.hover(_button);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Go to the newest'), findsOne);
      await show(tester, log(newCount: 1));
      expect(find.text('Go to the newest'), findsNothing);
      await mouse.removePointer();
    });

    testWidgets('says what it does, and how many rows are new', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester, log());
      final names = RegExp('newest|new');
      expect(find.semantics.byLabel(names), findsNothing);
      await scrollUp(tester);
      expect(
        tester.heard('Go to the newest'),
        isSemantics(
          isButton: true,
          isFocusable: true,
          hasTapAction: true,
          hint: '',
        ),
      );
      await show(tester, log(newCount: 3));
      expect(
        tester.heard('3 new'),
        isSemantics(
          isButton: true,
          hasTapAction: true,
          hint: 'Go to the newest',
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('3 new'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      // It is still on its way out.
      expect(_button, findsOne);
      expect(find.semantics.byLabel(names), findsNothing);
      await tester.pumpAndSettle();
      expect(below(), 0);
      semantics.dispose();
    });

    testWidgets('is only there for a finger while somebody needs it', (
      tester,
    ) async {
      await show(tester, log());
      await scrollUp(tester);
      final box = tester.getRect(_button);
      // A finger can miss it a little, but not below it.
      await tester.tapAt(box.bottomCenter + const Offset(0, 4));
      await tester.tapAt(box.centerLeft - const Offset(5, 0));
      expect(tapped, hasLength(2));
      expect(told, [false]);
      await tester.tapAt(box.topCenter - const Offset(0, 3));
      await tester.pump();
      expect(told, [false, true]);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_button, findsOne);
      await tester.tapAt(box.center);
      expect(tapped, hasLength(3));
    });

    testWidgets('can be reached with a key', (tester) async {
      final field = FocusNode();
      addTearDown(field.dispose);
      await show(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            log(),
            Focus(focusNode: field, child: const SizedBox(height: 10)),
          ],
        ),
      );
      await scrollUp(tester);
      field.requestFocus();
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus!.previousFocus();
      await tester.pumpAndSettle();
      expect(field.hasFocus, isFalse);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(below(), 0);
      expect(find.byType(RawButton), findsNothing);
      // Somebody can go on where they were.
      expect(field.hasPrimaryFocus, isTrue);
    });
  });

  group('The place of the button', () {
    /// How far the button is from the edges of the list.
    EdgeInsets around(WidgetTester tester) {
      final list = tester.getRect(_list), box = tester.getRect(_button);
      return EdgeInsets.fromLTRB(
        box.left - list.left,
        box.top - list.top,
        list.right - box.right,
        list.bottom - box.bottom,
      );
    }

    testWidgets('is as far from the edges as its margin', (tester) async {
      const margin = EdgeInsetsDirectional.fromSTEB(8, 5, 40, 24);
      for (final direction in TextDirection.values) {
        for (final alignment in [
          Alignment.bottomCenter,
          AlignmentDirectional.bottomEnd,
          AlignmentDirectional.topStart,
        ]) {
          final EdgeInsets(:left, :top, :right, :bottom) = margin.resolve(
            direction,
          );
          final Alignment(:x, :y) = alignment.resolve(direction);
          await show(
            tester,
            log(
              alignment: alignment,
              style: const Style(margin: margin),
            ),
            direction: direction,
          );
          await scrollUp(tester);
          final space = around(tester);
          if (x < 0) expect(space.left, left);
          if (x == 0) expect(space.left - left, space.right - right);
          if (x > 0) expect(space.right, right);
          expect(y < 0 ? space.top : space.bottom, y < 0 ? top : bottom);
          expect(tester.getSize(_button), const Size(36, 36));
          await show(tester, const SizedBox());
        }
      }
    });

    testWidgets('moves if it is somewhere else', (tester) async {
      await show(tester, log());
      await scrollUp(tester);
      final way = <double>[around(tester).right];
      await tester.pumpWidget(
        filmed(app(log(alignment: Alignment.bottomRight))),
      );
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        way.add(around(tester).right);
      }
      expect(way.first, 132);
      expect(way.last, closeTo(12, 0.1));
      for (var frame = 1; frame < way.length; frame++) {
        expect(way[frame - 1] - way[frame], inInclusiveRange(0, 40));
      }
    });

    testWidgets('is in the list, however low that is', (tester) async {
      for (final height in [100.0, 60.0, 40.0, 20.0, 0.0]) {
        await show(tester, log(newCount: 3, size: Size(300, height)));
        await scrollUp(tester);
        final EdgeInsets(:top, :bottom) = around(tester);
        expect(top, greaterThanOrEqualTo(0));
        expect(bottom, closeTo(height < 64 ? 12 * height / 64 : 12, 0.01));
        await show(tester, const SizedBox());
      }
    });

    testWidgets('is above everything that covers the list', (tester) async {
      Future<EdgeInsets> showOn(
        Widget Function(Widget log) page, {
        double keyboard = 0,
      }) async {
        await show(
          tester,
          isCentered: false,
          MediaQuery(
            data: MediaQueryData(
              size: const Size(800, 600),
              padding: EdgeInsets.fromLTRB(10, 0, 0, keyboard > 0 ? 0 : 34),
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: page(
              log(rows: 40, size: null, alignment: Alignment.bottomLeft),
            ),
          ),
        );
        await scrollUp(tester);
        final space = around(tester);
        await show(tester, const SizedBox());
        return space;
      }

      Widget aboveField(Widget log) => Column(
        children: [
          Expanded(child: log),
          const SizedBox(height: 60),
        ],
      );
      var space = await showOn((log) => log);
      expect((space.left, space.bottom), (10 + 12, 34 + 12));
      // Below it, there is a field that is already above the system's bar.
      space = await showOn(aboveField);
      expect((space.left, space.bottom), (10 + 12, 12));
      space = await showOn(aboveField, keyboard: 300);
      expect(space.bottom, 300 - 60 + 12);
      space = await showOn(
        (log) => Padding(
          padding: const EdgeInsets.only(left: 100, bottom: 300),
          child: aboveField(log),
        ),
        keyboard: 300,
      );
      expect((space.left, space.bottom), (12, 12));
      // It scrolls along with the rest of the page.
      space = await showOn(
        (log) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(top: 400, bottom: 400),
            child: SizedBox(height: 200, child: log),
          ),
        ),
      );
      expect((space.left, space.bottom), (12, 12));
      // This also has a button of its own.
      space = await showOn(
        (log) => StyledScaffold(
          body: log,
          floatingButton: StyledButton.floating(
            onPressed: () {},
            semanticLabel: 'Write',
            icon: const SizedBox.square(dimension: 20),
          ),
        ),
      );
      expect((space.left, space.bottom), (12, 34 + 56 + 2 * 16 + 12));
    });

    testWidgets('moves if something else covers the list', (tester) async {
      Widget page(double height) => MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 600),
          padding: EdgeInsets.only(bottom: 34),
        ),
        child: Column(
          children: [
            Expanded(child: log(rows: 40, size: null)),
            SizedBox(height: height),
          ],
        ),
      );
      await show(tester, page(0), isCentered: false);
      await scrollUp(tester);
      expect(around(tester).bottom, 34 + 12);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(filmed(app(page(60), isCentered: false)));
      final way = <double>[];
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        way.add(around(tester).bottom);
      }
      expect(way.first, 34 + 12);
      expect(way[5], inExclusiveRange(13, 45));
      expect(way.last, closeTo(12, 0.1));
      semantics.dispose();
    });
  });

  group('The look of the button', () {
    Style lookOf(WidgetTester tester) =>
        tester.widget<LazyContainer>(_button).style;

    testWidgets('is that of a secondary button, but not its size', (
      tester,
    ) async {
      const shape = BeveledRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
      );
      await show(
        tester,
        log(),
        theme: const StyledThemeData(
          button: Style(
            width: 200,
            height: 70,
            padding: EdgeInsets.all(30),
            margin: EdgeInsets.all(50),
            color: red,
            shape: shape,
            textStyle: TextStyle(color: red, fontSize: 15),
          ),
          secondaryButton: Style(
            color: yellow,
            textStyle: TextStyle(color: blue),
          ),
        ),
      );
      await scrollUp(tester);
      expect(tester.getSize(_button), const Size(36, 36));
      expect(
        tester.getRect(_button).bottomCenter,
        tester.getRect(_list).bottomCenter - const Offset(0, 12),
      );
      final Style(:color, shape: found, :textStyle!) = lookOf(tester);
      expect(color, yellow);
      expect(found, shape);
      expect(textStyle.color, blue);
      expect(textStyle.fontSize, 15);
      // Its own style in a theme is on top of all that.
      await show(
        tester,
        log(style: const Style(minHeight: 60)),
        theme: const StyledThemeData(
          button: Style(shape: shape),
          secondaryButton: Style(color: yellow),
          followEnd: Style(
            minWidth: 50,
            color: green,
            shape: RoundedRectangleBorder(),
          ),
        ),
      );
      expect(tester.getSize(_button), const Size(50, 60));
      expect(lookOf(tester).color, green);
      expect(lookOf(tester).shape, const RoundedRectangleBorder());
    });

    testWidgets('is round, or as sharp as all corners of a theme', (
      tester,
    ) async {
      for (final (theme, shape) in [
        (const StyledThemeData(), const StadiumBorder()),
        (const StyledThemeData(cornerRadius: 20), const StadiumBorder()),
        (
          const StyledThemeData(cornerRadius: 0),
          const RoundedRectangleBorder(),
        ),
      ]) {
        await show(tester, log(), theme: theme);
        await scrollUp(tester);
        expect(lookOf(tester).shape, shape);
        await show(tester, const SizedBox());
      }
    });

    testWidgets('hides what is behind it', (tester) async {
      Future<Color> colorOn(Color rows, {StyledThemeData? theme}) async {
        await show(tester, log(color: rows), theme: theme);
        await scrollUp(tester);
        final edge = tester.getRect(_button).centerLeft + const Offset(5, 0);
        final color = await colorAt(tester, edge);
        await show(tester, const SizedBox());
        return color;
      }

      for (final theme in const [
        StyledThemeData(),
        StyledThemeData(secondaryButton: Style(color: Color(0x331D4ED8))),
        StyledThemeData(
          secondaryButton: Style(color: Color(0x001D4ED8), side: BorderSide()),
        ),
      ]) {
        expect(
          await colorOn(yellow, theme: theme),
          await colorOn(green, theme: theme),
        );
      }
      // Unless a style wants something else.
      const glass = StyledThemeData(followEnd: Style(color: Color(0x331D4ED8)));
      expect(
        await colorOn(yellow, theme: glass),
        isNot(await colorOn(green, theme: glass)),
      );
    });

    testWidgets('can be as translucent as a blurry one', (tester) async {
      const glass = Color(0x99FFFFFF);
      await show(
        tester,
        log(),
        theme: const StyledThemeData(
          secondaryButton: Style(color: glass, backdropBlur: 8),
        ),
      );
      await scrollUp(tester);
      expect(lookOf(tester).color, glass);
      expect(lookOf(tester).backdropBlur, 8);
    });

    testWidgets('comes from its hidden style, and goes back to it', (
      tester,
    ) async {
      const style = Style(
        motion: StyleMotion.curve(Duration(milliseconds: 160), Curves.linear),
        hidden: Style(opacity: 1, scale: 1, offset: Offset(0, 80)),
      );
      await show(tester, log(style: style));
      final middle = tester.getRect(_list).bottom - 12 - 36 / 2;
      double way() => tester.getCenter(_arrow).dy - middle;
      controller.jumpTo(controller.offset - 100);
      await tester.pump();
      await tester.pump();
      expect(way(), closeTo(80, 0.1));
      await tester.pump(const Duration(milliseconds: 80));
      expect(way(), closeTo(40, 0.1));
      await tester.pumpAndSettle();
      expect(way(), 0);
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(way(), closeTo(20, 0.1));
      await tester.pumpAndSettle();
      expect(find.byType(RawButton), findsNothing);
    });

    testWidgets('can turn into any other one', (tester) async {
      await showFilmed(tester, log(size: const Size(200, 100)));
      await scrollUp(tester);
      for (final style in const [
        Style(color: blue, shape: StarShapeBorder(corners: 6)),
        Style(minWidth: 70, minHeight: 50, shape: PolygonShapeBorder(sides: 5)),
        null,
      ]) {
        final change = await film(
          tester,
          () => tester.pumpWidget(
            filmed(
              app(
                fontFamily: 'Roboto',
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: log(size: const Size(200, 100), style: style),
                ),
              ),
            ),
          ),
        );
        expectSmooth(change, '$style');
        await tester.pumpAndSettle();
      }
    });
  });

  testWidgets('Whoever wants less motion only sees the button fade', (
    tester,
  ) async {
    tester.wantLessMotion();
    await show(tester, log(newCount: 3));
    controller.jumpTo(controller.offset - 100);
    await tester.pump();
    await tester.pump();
    final place = tester.getRect(_button);
    await tester.pumpAndSettle();
    expect(tester.getRect(_button), place);
    await tester.tap(_button);
    await tester.pump();
    expect(below(), 0);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getRect(_button), place);
    await tester.pumpAndSettle();
    expect(find.byType(RawButton), findsNothing);
  });

  testWidgets('It can go away at any time', (tester) async {
    for (final frames in [0, 1, 5]) {
      await show(tester, log(newCount: 1));
      controller.jumpTo(controller.offset - 100);
      for (var frame = 0; frame < frames; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await show(tester, const SizedBox());
      await show(tester, log(newCount: 1));
      await scrollUp(tester);
      await tester.tap(_button);
      await tester.pump(const Duration(milliseconds: 16));
      await show(tester, const SizedBox());
      expect(tester.takeException(), isNull);
    }
  });
}
