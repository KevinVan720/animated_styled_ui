// Where sheets are: at the bottom of a phone, and in the middle of a window.
import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core_test/sheet.dart';

import 'support/app.dart';
import 'support/grown.dart';
import 'support/seen.dart';

const phone = Size(402, 874), narrow = Size(590, 800);
const wide = Size(610, 800), window = Size(1200, 800);

/// Everything that is at the bottom of a phone.
typedef Open = void Function(
  BuildContext context, {
  Style? style,
  bool? morphs,
  double? dialogFrom,
});
final sheets = <String, Open>{
  'A sheet': (context, {style, morphs, dialogFrom = 600}) =>
      showStyledBottomSheet<void>(
        context: context,
        title: 'Title',
        style: const Style(color: blue).merge(style),
        morphs: morphs,
        dialogFrom: dialogFrom,
        builder: (_) => const SizedBox(height: 150, child: Text('Inside')),
      ),
  'A sheet with heights': (context, {style, morphs, dialogFrom = 600}) =>
      showStyledBottomSheet<void>(
        context: context,
        title: 'Title',
        heightFractions: const [0.5, 0.75],
        style: const Style(color: blue).merge(style),
        morphs: morphs,
        dialogFrom: dialogFrom,
        builder: (_) => const Text('Inside'),
      ),
  'An action sheet': (context, {style, morphs, dialogFrom = 600}) =>
      showStyledActionSheet<void>(
        context: context,
        title: 'Inside',
        actions: const [StyledAlertAction(label: 'Share')],
        style: const Style(color: blue).merge(style),
        morphs: morphs,
        dialogFrom: dialogFrom,
      ),
};

void main() {
  testSheetPlace(
    app: (home) => StyledApp(home: home),
    open: (context, builder) => showStyledBottomSheet<void>(
      context: context,
      title: 'New task',
      builder: builder,
    ),
    openAtFoot: (context, builder) => showStyledBottomSheet<void>(
      context: context,
      title: 'New task',
      dialogFrom: null,
      builder: builder,
    ),
    field: (controller, focusNode) =>
        StyledTextField(controller: controller, focusNode: focusNode),
  );

  testActionSheetPlace(
    app: (home) => StyledApp(home: home),
    open: (context, rows) => showStyledActionSheet<void>(
      context: context,
      title: 'Move to',
      actions: [for (final row in rows) StyledAlertAction(label: row)],
    ),
    openAtFoot: (context, rows) => showStyledActionSheet<void>(
      context: context,
      title: 'Move to',
      dialogFrom: null,
      actions: [for (final row in rows) StyledAlertAction(label: row)],
    ),
  );

  final box = find
      .byWidgetPredicate(
        (widget) => widget is StyledContainer && widget.style.color == blue,
      )
      .first;

  /// Opens something with a card, in a window of this size.
  Future<void> open(
    WidgetTester tester,
    Open show, {
    required Size size,
    Style? style,
    bool? morphs,
    double? dialogFrom = 600,
    StyledThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    bool settles = true,
  }) async {
    tester.resize(size);
    await tester.pumpWidget(
      pageWith(
        theme: theme,
        direction: direction,
        (context) => cardThat(
          () => show(
            context,
            style: style,
            morphs: morphs,
            dialogFrom: dialogFrom,
          ),
        ),
      ),
    );
    await tester.tap(card);
    settles ? await tester.pumpAndSettle() : await tester.pump();
  }

  for (final MapEntry(key: name, value: show) in sheets.entries) {
    testWidgets('$name moves from one place to the other', (tester) async {
      for (final (morphs, direction) in const [
        (false, TextDirection.ltr),
        (true, TextDirection.ltr),
        (false, TextDirection.rtl),
      ]) {
        // Where it is if it opens there.
        final places = <Size, Rect>{};
        for (final size in const [narrow, wide]) {
          await open(
            tester,
            show,
            size: size,
            morphs: morphs,
            direction: direction,
          );
          places[size] = tester.getRect(box);
          await tester.pressKey(LogicalKeyboardKey.escape);
          expect(inside, findsNothing);
        }
        expect(places[narrow]!.bottom, greaterThan(narrow.height - 9));
        expect(
          (places[wide]!.center - wide.center(Offset.zero)).distance,
          lessThan(1),
        );

        await open(
          tester,
          show,
          size: wide,
          morphs: morphs,
          direction: direction,
        );
        for (final size in const [narrow, wide]) {
          final way = [tester.getRect(box)];
          tester.view.physicalSize = size;
          // The window itself can be a little wider at once.
          await tester.pump();
          expect(tester.getRect(box), isAt(way.last));
          await tester.everyFrame(() => way.add(tester.getRect(box)));
          expect(way.last, isAt(places[size]!));
          expect(way.length, greaterThan(15));
          for (var i = 1; i < way.length; i++) {
            final step = (way[i].center - way[i - 1].center).distance;
            final far = (way.last.center - way.first.center).distance;
            expect(step, lessThan(far * 0.2), reason: '$way');
          }
        }
        await tester.pressKey(LogicalKeyboardKey.escape);
      }
    });

    testWidgets('$name is at its place at once with less motion', (
      tester,
    ) async {
      tester.wantLessMotion();
      await open(tester, show, size: narrow);
      final place = tester.getRect(box);
      tester.view.physicalSize = wide;
      await tester.pump();
      final middle = tester.getRect(box);
      expect((middle.center - wide.center(Offset.zero)).distance, lessThan(1));
      await tester.pumpAndSettle();
      expect(tester.getRect(box), isAt(middle));
      tester.view.physicalSize = narrow;
      await tester.pump();
      expect(tester.getRect(box), isAt(place));
    });

    testWidgets('$name in the middle opens where it is', (tester) async {
      await open(tester, show, size: window, morphs: false, settles: false);
      var isSmaller = false, isTranslucent = false;
      Future<void> look() => tester.everyFrame(() {
        if (!tester.any(inside)) return;
        // Nothing moves it, only its own look.
        final Offset(:dx, :dy) =
            tester.getCenter(box) - window.center(Offset.zero);
        expect(dx.abs(), lessThan(0.01));
        expect(dy.abs(), lessThan(1));
        final Style(:scale, :opacity) = tester.styleNow(box);
        isSmaller |= (scale ?? 1) < 0.99;
        isTranslucent |= (opacity ?? 1) < 0.9;
      });
      await look();
      expect((isSmaller, isTranslucent), (true, true));
      isSmaller = isTranslucent = false;
      tester.close();
      await tester.pump();
      await look();
      expect((isSmaller, isTranslucent), (true, true));
      expect(inside, findsNothing);
    });

    testWidgets('$name closes if a finger pulls down half of it', (
      tester,
    ) async {
      for (final (morphs, size) in const [
        (false, phone),
        (true, phone),
        (false, Size(874, 402)),
      ]) {
        for (final (share, closes) in const [(0.35, false), (0.65, true)]) {
          await open(
            tester,
            show,
            size: size,
            morphs: morphs,
            dialogFrom: null,
          );
          final place = tester.getRect(box);
          final finger = await tester.startGesture(
            tester.getCenter(find.text('Inside')),
          );
          // This is slow, so it isn't about the speed.
          for (var i = 0; i < 20; i++) {
            await finger.moveBy(Offset(0, place.height * share / 20));
            await tester.pump(const Duration(milliseconds: 40));
          }
          await tester.pump(const Duration(milliseconds: 300));
          final pulled = tester.getRect(box).top - place.top;
          expect(pulled, closeTo(place.height * share, 1));
          await finger.up();
          await tester.pumpAndSettle();
          expect(
            inside,
            closes ? findsNothing : findsOne,
            reason: '$share, $size, morphs: $morphs',
          );
          if (closes) continue;
          expect(tester.getRect(box), isAt(place));
          await tester.pressKey(LogicalKeyboardKey.escape);
        }
      }
    });

    testWidgets('$name at the bottom can be seen from the start', (
      tester,
    ) async {
      await open(tester, show, size: phone, morphs: false, settles: false);
      // With some heights, there also is its margin above it.
      expect(tester.getRect(box).top - phone.height, inInclusiveRange(0, 16));
      await tester.pump(const Duration(milliseconds: 32));
      expect(tester.getRect(box).top, lessThan(phone.height - 10));
      // It only slides, and doesn't fade.
      await tester.everyFrame(() => expect(tester.visibilityOf(inside), 1));
    });

    testWidgets('$name only fades with less motion', (tester) async {
      tester.wantLessMotion();
      for (final size in const [phone, window]) {
        await open(tester, show, size: size, settles: false);
        final place = tester.getRect(box), seen = <double>[];
        Future<void> look() => tester.everyFrame(() {
          if (!tester.any(inside)) return;
          expect(tester.getRect(box), isAt(place));
          expect(tester.styleNow(box).scale ?? 1, 1);
          seen.add(tester.visibilityOf(inside));
        }, step: const Duration(milliseconds: 5));
        await look();
        expect(seen.first, lessThan(0.3));
        expect(seen.last, 1);
        seen.clear();
        tester.close();
        await tester.pump();
        await look();
        expect(seen.first, greaterThan(0.7));
        expect(seen.last, lessThan(0.3));
        expect(inside, findsNothing);
      }
    });

    testWidgets('$name can be closed beside it in a wide window', (
      tester,
    ) async {
      for (final dialogFrom in [null, 600.0]) {
        for (final isLeft in [true, false]) {
          await open(tester, show, size: window, dialogFrom: dialogFrom);
          final place = tester.getRect(box);
          await tester.tapAt(place.centerLeft + const Offset(6, 0));
          await tester.pumpAndSettle();
          expect(inside, findsOne);
          await tester.tapAt(
            isLeft
                ? place.centerLeft - const Offset(20, 0)
                : place.centerRight + const Offset(20, 0),
          );
          await tester.pumpAndSettle();
          expect(inside, findsNothing);
        }
      }
    });

    testWidgets('$name is a dialog for a screen reader in the middle', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      for (final size in const [phone, window]) {
        await open(tester, show, size: size);
        final place = tester.getRect(box);
        final sheet = find.semantics
            .byLabel(name == 'An action sheet' ? 'Inside' : 'Title')
            .evaluate()
            .where((node) => node.flagsCollection.scopesRoute)
            .single;
        final isDialog = size == window;
        expect(sheet.role == SemanticsRole.dialog, isDialog);
        // What closes it is beside it. At the bottom, that ends where the sheet
        // begins, so a finger finds both of them.
        final barrier = find.semantics
            .byLabel('Dismiss')
            .evaluate()
            .where((node) => node.rect.width == size.width)
            .single;
        expect(
          (isDialog ? size.height : place.top) - barrier.rect.bottom,
          inInclusiveRange(-0.5, 16.5),
        );
        await tester.pressKey(LogicalKeyboardKey.escape);
      }
      semantics.dispose();
    });
  }

  testWidgets('In the middle, a sheet looks like a dialog', (tester) async {
    const theme = StyledThemeData(
      popups: Style(side: BorderSide(color: red, width: 3)),
      sheet: Style(padding: EdgeInsets.all(5), maxWidth: 300),
      dialog: Style(padding: EdgeInsets.all(31)),
      sheetHandle: Style(color: green),
    );
    final show = sheets['A sheet']!;
    final handle = find.byWidgetPredicate(
      (widget) => widget is StyledContainer && widget.style.color == green,
    );
    final title = find.text('Title');

    await open(tester, show, size: window, theme: theme);
    var place = tester.getRect(box);
    expect(place.width, 560);
    expect(tester.styleNow(box).side?.color, red);
    expect(tester.getTopLeft(title) - place.topLeft, const Offset(31, 31));
    expect(handle, findsNothing);
    await tester.pressKey(LogicalKeyboardKey.escape);

    // What the sheet itself wants is on top of that. It can't get closer to the
    // edges than ui_core lets it.
    await open(
      tester,
      show,
      size: window,
      theme: theme,
      style: const Style(maxWidth: double.infinity, margin: EdgeInsets.zero),
    );
    expect(tester.getRect(box).left, 16);
    expect(tester.getRect(box).right, window.width - 16);
    await tester.tapAt(tester.getTopLeft(box) + const Offset(30, 30));
    await tester.pumpAndSettle();
    expect(inside, findsOne);
    await tester.pressKey(LogicalKeyboardKey.escape);

    // It still looks like a sheet at the bottom, and it has its handle.
    await open(tester, show, size: window, theme: theme, dialogFrom: null);
    place = tester.getRect(box);
    expect((place.width, place.bottom), (300, window.height));
    expect(tester.styleNow(box).side, isNull);
    expect(tester.getTopLeft(title).dx - place.left, 5);
    expect(handle, findsOne);
  });

  testWidgets('Only its style says how a sheet opens in the middle', (
    tester,
  ) async {
    const slow = StyleMotion.spring(duration: Duration(milliseconds: 900));
    const fast = StyleMotion.spring(duration: Duration(milliseconds: 90));
    await open(
      tester,
      sheets['A sheet']!,
      size: window,
      morphs: false,
      theme: const StyledThemeData(
        sheet: Style(motion: fast),
        dialog: Style(
          motion: slow,
          hidden: Style(scale: 0.5, opacity: 1, motion: fast),
        ),
      ),
      settles: false,
    );
    var frames = 0;
    Future<void> look() => tester.everyFrame(() {
      if (!tester.any(inside)) return;
      expect(tester.visibilityOf(inside), 1);
      if ((tester.styleNow(box).scale ?? 1) < 0.98) frames++;
    });
    await look();
    expect(frames, greaterThan(25));
    frames = 0;
    tester.close();
    await tester.pump();
    await look();
    expect(frames, inInclusiveRange(2, 12));
  });

  testWidgets('A sheet that has to be answered stays open', (tester) async {
    for (final dialogFrom in [null, 600.0]) {
      tester.resize(window);
      await tester.pumpWidget(
        pageWith(
          (context) => cardThat(
            () => showStyledBottomSheet<void>(
              context: context,
              barrierDismissible: false,
              dialogFrom: dialogFrom,
              style: const Style(color: blue),
              builder: (_) =>
                  const SizedBox(height: 150, child: Text('Inside')),
            ),
          ),
        ),
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      for (final place in [
        tester.getRect(box).centerLeft - const Offset(20, 0),
        const Offset(9, 9),
      ]) {
        await tester.tapAt(place);
        await tester.pumpAndSettle();
        expect(inside, findsOne);
      }
      tester.close();
      await tester.pumpAndSettle();
      expect(inside, findsNothing);
    }
  });

  testWidgets('In the middle, a sheet with heights is as high as its content', (
    tester,
  ) async {
    void show(BuildContext context, {required bool isList}) =>
        showStyledBottomSheet<void>(
          context: context,
          title: 'Title',
          heightFractions: const [0.5, 0.75],
          style: const Style(color: blue),
          isScrollable: !isList,
          builder: (_) => isList
              ? ListView(
                  children: [
                    for (var i = 0; i < 40; i++)
                      SizedBox(height: 50, child: Text(i == 0 ? 'Inside' : '')),
                  ],
                )
              : const SizedBox(height: 100, child: Text('Inside')),
        );
    for (final isList in [false, true]) {
      tester.resize(window);
      await tester.pumpWidget(
        pageWith((context) => cardThat(() => show(context, isList: isList))),
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      final Rect(:height, :center) = tester.getRect(box);
      // The last of its heights includes the space around it.
      final last = window.height * 0.75 - 48;
      expect(height, isList ? closeTo(last, 0.5) : inInclusiveRange(150, 190));
      expect((center - window.center(Offset.zero)).distance, lessThan(1));
      // The list scrolls in there.
      final before = tester.getTopLeft(inside).dy;
      await tester.drag(inside, const Offset(0, -40));
      await tester.pumpAndSettle();
      final after = tester.getTopLeft(inside).dy;
      expect(before - after, isList ? greaterThan(15) : 0);
      await tester.pressKey(LogicalKeyboardKey.escape);
    }
  });

  testWidgets('The handle goes away along with the sheet', (tester) async {
    final semantics = tester.ensureSemantics();
    const theme = StyledThemeData(sheetHandle: Style(color: green));
    await open(
      tester,
      sheets['A sheet']!,
      size: narrow,
      theme: theme,
      settles: false,
    );
    final handle = find.byWidgetPredicate(
      (widget) => widget is StyledContainer && widget.style.color == green,
    );
    final title = find.text('Title');
    double gap() => tester.getTopLeft(title).dy - tester.getTopLeft(box).dy;
    // It comes along with the sheet.
    final before = gap();
    expect(before, greaterThan(28));
    await tester.everyFrame(() => expect(gap(), closeTo(before, 0.01)));
    expect(find.semantics.byLabel('Dismiss'), findsExactly(2));
    tester.view.physicalSize = wide;
    await tester.pump();
    // Nobody can press it any more.
    expect(find.semantics.byLabel('Dismiss'), findsOne);
    expect(gap(), before);
    expect(tester.visibilityOf(handle), 1);
    var last = before, seen = 1.0;
    await tester.everyFrame(() {
      expect(gap(), inInclusiveRange(last - 8, last + 0.1));
      last = gap();
      if (!tester.any(handle)) return;
      expect(tester.visibilityOf(handle), lessThanOrEqualTo(seen));
      seen = tester.visibilityOf(handle);
    });
    expect(handle, findsNothing);
    expect(last, 24);
    // And it comes back.
    tester.view.physicalSize = narrow;
    await tester.pumpAndSettle();
    expect(gap(), before);
    expect(find.semantics.byLabel('Dismiss'), findsExactly(2));
    semantics.dispose();
  });

  testWidgets('A sheet at the bottom can also fade in and out', (tester) async {
    await open(
      tester,
      sheets['A sheet']!,
      size: phone,
      style: const Style(hidden: Style(opacity: 0)),
      settles: false,
    );
    final opening = <double>[], closing = <double>[];
    Future<void> look(List<double> seen) => tester.everyFrame(() {
      if (tester.any(inside)) seen.add(tester.visibilityOf(inside));
    });
    await look(opening);
    expect(opening.first, lessThan(0.2));
    expect(opening.last, 1);
    tester.close();
    await tester.pump();
    await look(closing);
    expect(closing.first, greaterThan(0.8));
    expect(closing.last, lessThan(0.1));
  });
}
