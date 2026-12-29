import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';
import 'support/seen.dart';

/// Films of popups that grow out of their button. Nothing in them jumps,
/// whatever happens to the button in the meantime.
void main() {
  final popup = find.byType(GrowingPopup);
  final box = find.descendant(
    of: popup,
    matching: find.byType(StyledContainer),
  );
  Rect boxOf(WidgetTester tester) => tester.getRect(box.first);
  Rect buttonOf(WidgetTester tester) =>
      tester.getRect(find.byType(ButtonFrame).first);

  Widget page(
    Widget child, {
    Alignment alignment = const Alignment(-0.3, -0.3),
    StyledThemeData? theme,
  }) => pictured(
    app(
      isCentered: false,
      theme: theme,
      Align(alignment: alignment, child: child),
    ),
  );

  Widget menu({
    String label = 'More',
    Style? style = const Style(color: blue),
    Style? menuStyle,
    VoidCallback? onPressed,
    int items = 3,
    Widget? child,
  }) => StyledMenuButton(
    morphs: true,
    style: style,
    menuStyle: menuStyle,
    items: [
      for (var i = 1; i <= items; i++)
        StyledMenuItem(label: 'Item $i', onPressed: onPressed ?? () {}),
    ],
    child: child ?? Text(label),
  );

  /// Opens or closes it without a finger. So the button looks as always.
  void toggle(WidgetTester tester) {
    final controller = tester
        .widget<RawMenuAnchor>(find.byType(RawMenuAnchor))
        .controller;
    controller.isOpen ? controller.close() : controller.open();
  }

  /// Pictures of now, and of each frame until nothing moves any more.
  Future<List<Pixels>> film(WidgetTester tester) async {
    final pictures = [await exactPicture(tester)];
    await tester.everyFrame(
      () async => pictures.add(await exactPicture(tester)),
    );
    return pictures;
  }

  /// No frame changes much more than the ones around it. Something that comes
  /// or goes at once would do that.
  void expectSmooth(List<Pixels> film) {
    final changes = [
      for (var i = 1; i < film.length; i++) film[i].changeTo(film[i - 1]),
    ];
    expect(changes.length, greaterThan(10));
    for (final (i, change) in changes.indexed) {
      final before = i == 0 ? 0.0 : changes[i - 1];
      final after = i + 1 == changes.length ? 0.0 : changes[i + 1];
      expect(
        change,
        lessThan(300 + 2 * max(before, after)),
        reason:
            'Frame $i of ${changes.map((change) => change.round()).toList()}',
      );
    }
  }

  final buttons = <String, Widget Function()>{
    'a color': menu,
    'the usual look': () => menu(style: null),
    'a scale around it': () => Transform.scale(scale: 1.3, child: menu()),
    'a turn around it': () => RotatedBox(quarterTurns: 1, child: menu()),
    'a turn of its own': () =>
        menu(style: const Style(color: blue, turns: 0.02)),
    'a scale of its own': () =>
        menu(style: const Style(color: blue, scale: 0.9)),
    'only half of the light': () => Opacity(opacity: 0.5, child: menu()),
    'a large box in half of the light': () => Opacity(
      opacity: 0.5,
      child: menu(style: const Style(color: blue, width: 180, height: 90)),
    ),
    'a look that is translucent': () =>
        menu(style: const Style(color: blue, opacity: 0.3)),
    'dark letters in a look that is translucent': () =>
        menu(style: const Style(color: yellow, opacity: 0.4)),
    'a color that shines through': () =>
        menu(style: const Style(color: Color(0x661D4ED8))),
    'a half that is scrolled away': () => SizedBox(
      width: 200,
      height: 100,
      child: ListView(
        children: [
          const SizedBox(height: 80),
          Align(child: menu()),
        ],
      ),
    ),
    'a half that is cut off': () => ClipRect(
      child: Align(
        widthFactor: 0.5,
        child: menu(style: const Style(color: blue, width: 180, height: 90)),
      ),
    ),
    'something at its corner': () => menu(
      child: const Stack(
        clipBehavior: Clip.none,
        children: [
          Text('More'),
          Positioned(
            right: -24,
            top: -18,
            width: 16,
            height: 16,
            child: ColoredBox(color: red),
          ),
        ],
      ),
    ),
    'a line and a shadow': () => menu(
      style: const Style(
        color: yellow,
        side: BorderSide(color: red, width: 4),
        shadows: [BoxShadow(color: blue, blurRadius: 12, spreadRadius: 3)],
        outline: BorderSide(color: green, width: 3),
      ),
    ),
    'a picture of its own': () => StyledMenuButton.custom(
      morphs: true,
      items: [StyledMenuItem(label: 'Item 1', onPressed: () {})],
      buttonBuilder: (_, _, _) => const SizedBox.square(
        dimension: 48,
        child: DecoratedBox(
          decoration: ShapeDecoration(color: green, shape: CircleBorder()),
        ),
      ),
    ),
  };
  for (final MapEntry(key: name, value: button) in buttons.entries) {
    testWidgets('A popup comes out of a button with $name', (tester) async {
      tester.resize(const Size(400, 500));
      await tester.pumpWidget(page(button()));
      final before = await exactPicture(tester);
      toggle(tester);
      final opening = await film(tester);
      expect(find.text('Item 1'), findsOne);
      expectSmooth(opening);
      toggle(tester);
      final closing = await film(tester);
      expectSmooth(closing);
      expect(popup, findsNothing);
      expect(closing.last.differencesTo(before), 0);
      // The box also gets back to exactly that. Only a browser blurs its shadow
      // a little differently.
      expect(closing[closing.length - 2].changeTo(before), lessThan(60));
    });
  }

  testWidgets('There is only one line, around all of the box', (tester) async {
    tester.resize(const Size(400, 500));
    await tester.pumpWidget(
      page(
        menu(
          style: const Style(
            color: yellow,
            width: 80,
            height: 60,
            side: BorderSide(color: red, width: 4),
            shape: LinearBorder(),
          ),
          menuStyle: const Style(
            side: BorderSide(color: red, width: 4),
            shape: LinearBorder(),
          ),
        ),
      ),
    );
    final button = buttonOf(tester);
    var frames = 0;
    Future<void> look() async {
      if (popup.evaluate().isEmpty) return;
      final box = boxOf(tester), picture = await exactPicture(tester);
      bool isRed(Offset place) =>
          HSVColor.fromColor(picture.at(place)).saturation > 0.6 &&
          HSVColor.fromColor(picture.at(place)).hue < 20;
      // Here, there is neither a text nor an icon.
      final x = button.left + 8;
      expect(isRed(Offset(x, box.bottom - 2)), isTrue, reason: '$box');
      if (box.bottom < button.bottom + 6) return;
      frames++;
      expect(isRed(Offset(x, button.bottom - 2)), isFalse, reason: '$box');
    }

    toggle(tester);
    await tester.everyFrame(look);
    toggle(tester);
    await tester.everyFrame(look);
    expect(frames, greaterThan(20));
  });

  testWidgets('The corners of the button do not get larger', (tester) async {
    tester.resize(const Size(400, 700));
    await tester.pumpWidget(
      page(
        menu(
          items: 12,
          style: const Style(
            color: Color(0x33000000),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
          menuStyle: const Style(
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
      ),
    );
    var frames = 0;
    Future<void> look() async {
      if (popup.evaluate().isEmpty) return;
      final box = boxOf(tester);
      if (box.height < 80) return;
      frames++;
      final picture = await exactPicture(tester);
      final edge = picture.at(box.centerLeft + const Offset(1, 0));
      for (final corner in [
        box.topLeft + const Offset(1, 13),
        box.bottomLeft + const Offset(1, -14),
      ]) {
        final color = picture.at(corner);
        expect(color.r, closeTo(edge.r, 0.05), reason: 'Frame $frames, $box');
      }
    }

    toggle(tester);
    await tester.everyFrame(look);
    toggle(tester);
    await tester.everyFrame(look);
    expect(frames, greaterThan(20));
  });

  testWidgets('The shadow never gets darker or lighter', (tester) async {
    tester.resize(const Size(400, 500));
    const shadow = Style(
      side: BorderSide.none,
      shadows: [BoxShadow(color: Color(0x800000FF), spreadRadius: 8)],
    );
    await tester.pumpWidget(
      page(
        menu(
          style: const Style(color: yellow, height: 60).merge(shadow),
          menuStyle: shadow,
        ),
      ),
    );
    Future<double> shade(Rect box) async =>
        (await exactPicture(tester)).at(box.centerLeft - const Offset(4, 0)).r;
    final start = await shade(buttonOf(tester));
    expect(start, closeTo(0.5, 0.01));
    final shades = <double>[];
    Future<void> look() async {
      if (tester.any(popup)) shades.add(await shade(boxOf(tester)));
    }

    toggle(tester);
    await tester.everyFrame(look);
    toggle(tester);
    await tester.everyFrame(look);
    expect(shades.length, greaterThan(20));
    expect(shades, everyElement(closeTo(start, 0.08)));
  });

  testWidgets('A translucent button keeps its color for a while', (
    tester,
  ) async {
    tester.resize(const Size(400, 500));
    await tester.pumpWidget(
      page(
        menu(
          style: const Style(color: Color(0x8000AA00), side: BorderSide.none),
          menuStyle: const Style(
            color: Color(0xFFFFFFFF),
            side: BorderSide.none,
          ),
        ),
      ),
    );
    final seen = <(double open, double color)>[];
    Future<void> look() async {
      if (!tester.any(popup)) return;
      final place = boxOf(tester).centerRight - const Offset(3, 0);
      final color = (await exactPicture(tester)).at(place);
      final open = tester.widget<GrowingPopup>(popup).open.value;
      seen.add((open, color.g - color.r));
    }

    toggle(tester);
    await tester.everyFrame(look);
    toggle(tester);
    await tester.everyFrame(look);
    final start = seen.first.$2;
    expect(start, greaterThan(0.3));
    expect(seen.where((now) => now.$1 > 0.1 && now.$1 < 0.3), isNotEmpty);
    for (final (open, color) in seen) {
      // It fades until the menu is open.
      if (open < 0.95) expect(color, closeTo(start * (1 - open), start * 0.25));
    }
  });

  testWidgets('A picture that the button cuts off stays in its shape', (
    tester,
  ) async {
    tester.resize(const Size(400, 500));
    await tester.pumpWidget(
      page(
        menu(
          style: const Style(
            color: blue,
            shape: CircleBorder(),
            clipBehavior: Clip.antiAlias,
            padding: EdgeInsets.zero,
          ),
          child: const SizedBox.square(
            dimension: 60,
            child: ColoredBox(color: green),
          ),
        ),
      ),
    );
    toggle(tester);
    expectSmooth(await film(tester));
    toggle(tester);
    expectSmooth(await film(tester));
  });

  for (final what in ['menu', 'dialog']) {
    testWidgets('A $what never stretches what is in a pressed button', (
      tester,
    ) async {
      tester.resize(const Size(400, 500));
      const red = ColoredBox(color: Color(0xFFDC2626));
      const icon = SizedBox.square(dimension: 20, child: red);
      const style = Style(width: 150);
      await tester.pumpWidget(
        page(
          theme: const StyledThemeData(
            motion: StyleMotion.spring(duration: Duration(seconds: 1)),
          ),
          what == 'menu'
              ? menu(style: style, child: icon)
              : Builder(
                  builder: (context) => StyledButton(
                    style: style,
                    onPressed: () => showStyledDialog<void>(
                      context: context,
                      morphs: true,
                      builder: (_) => const SizedBox(height: 150),
                    ),
                    child: icon,
                  ),
                ),
        ),
      );
      await tester.tap(find.byType(ButtonFrame));
      await tester.pump();
      final places = [
        for (final picture in await film(tester))
          ?picture.placeOf((color) => color.r > color.g + 0.2),
      ];
      expect(places.length, greaterThan(4));
      for (final place in places) {
        expect(place.width, closeTo(place.height, 2), reason: '$places');
        // Only a dialog takes it along.
        if (what == 'menu') {
          final way = place.center - places.first.center;
          expect(way.distance, lessThan(1.5), reason: '$places');
        }
      }
      if (what == 'dialog') {
        expect(places.last.width, greaterThan(places.first.width));
      }
    });
  }

  testWidgets('A button that still moves never shows what is in it twice', (
    tester,
  ) async {
    tester.resize(const Size(400, 500));
    const icon = SizedBox.square(
      dimension: 20,
      child: ColoredBox(color: Color(0xFFDC2626)),
    );
    await tester.pumpWidget(
      page(
        menu(
          style: const Style(
            color: blue,
            pressed: Style(scale: 0.7),
            motion: StyleMotion.spring(duration: Duration(seconds: 2)),
          ),
          // Its frame gets a lot wider than this.
          menuStyle: const Style(width: 340),
          child: icon,
        ),
      ),
    );
    Future<void> press(Finder button) async {
      final finger = await tester.press(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await finger.up();
      final places = <Rect>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final picture = await exactPicture(tester);
        final place = picture.placeOf((color) => color.r > color.g + 0.2);
        if (place != null) places.add(place);
      }
      expect(places.length, greaterThan(2));
      for (final Rect(:width, :height) in places) {
        expect(width, closeTo(height, 2), reason: '$places');
      }
    }

    await press(find.byWidget(icon));
    expect(find.text('Item 1'), findsOne);
    await press(find.text('Item 1'));
    expect(find.text('Item 1'), findsNothing);
  });

  testWidgets('A pressed button in another color only takes a moment', (
    tester,
  ) async {
    tester.resize(const Size(400, 500));
    await tester.pumpWidget(
      page(
        menu(
          style: const Style(
            color: blue,
            pressed: Style(color: red, scale: 0.9),
          ),
        ),
      ),
    );
    final finger = await tester.startGesture(buttonOf(tester).center);
    await tester.pumpAndSettle();
    await finger.up();
    expectSmooth(await film(tester));
  });

  for (final MapEntry(key: name, value: color) in {
    'light letters': blue,
    'dark letters': yellow,
  }.entries) {
    testWidgets('A pressed button with $name gets its color back smoothly', (
      tester,
    ) async {
      tester.resize(const Size(400, 500));
      await tester.pumpWidget(
        page(
          theme: const StyledThemeData(
            motion: StyleMotion.spring(duration: Duration(seconds: 1)),
          ),
          menu(
            style: Style(
              color: color,
              side: BorderSide.none,
              width: 120,
              height: 60,
              pressed: const Style(opacity: 0.3),
            ),
          ),
        ),
      );
      final finger = await tester.press(find.text('More'));
      await tester.pumpAndSettle();
      final corner = buttonOf(tester).topLeft + const Offset(20, 12);
      await finger.up();
      final [first, ...others] = [
        for (final picture in await film(tester)) picture.at(corner),
      ];
      var before = first;
      for (final color in others) {
        expect(color.r, closeTo(before.r, 0.25));
        expect(color.b, closeTo(before.b, 0.25));
        before = color;
      }
    });

    for (final isLate in [false, true]) {
      testWidgets('A popup goes back into a button with $name that is disabled '
          '${isLate ? 'in the meantime' : 'now'}', (tester) async {
        tester.resize(const Size(400, 500));
        final isDone = ValueNotifier(false);
        addTearDown(isDone.dispose);
        await tester.pumpWidget(
          page(
            ValueListenableBuilder(
              valueListenable: isDone,
              builder: (context, value, _) => StyledButton(
                style: Style(color: color),
                onPressed: value
                    ? null
                    : () => showStyledDialog<void>(
                        context: context,
                        morphs: true,
                        builder: (_) => const Text('Really?'),
                      ),
                child: const Text('Send'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Send'));
        await tester.pumpAndSettle();
        Navigator.pop(tester.element(find.text('Really?')));
        await tester.pump();
        while (isLate && tester.widget<GrowingPopup>(popup).open.value > 0.1) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        isDone.value = true;
        final last = <bool, Pixels>{};
        await tester.everyFrame(() async {
          final isThere = tester.any(popup);
          if (isThere || last.length == 1) {
            last[isThere] = await exactPicture(tester);
          }
        });
        // If somebody already sees it, that can't be exact.
        final change = last[true]!.changeTo(last[false]!);
        expect(change, lessThan(isLate ? 200 : 50));
      });
    }
  }

  testWidgets(
    'A button looks as always while something from its menu is open',
    (tester) async {
      tester.resize(const Size(400, 500));
      const clip = Clip.antiAlias, circle = CircleBorder();
      final looks = [
        const Style(clipBehavior: clip, shape: circle),
        const Style(clipBehavior: clip, shape: circle, turns: 0.1),
        const Style(clipBehavior: clip, shape: circle, opacity: 0.5),
        const Style(
          clipBehavior: clip,
          shape: circle,
          side: BorderSide(width: 4),
        ),
      ];
      await tester.pumpWidget(
        page(
          alignment: Alignment.topCenter,
          Row(
            children: [
              for (final (index, look) in looks.indexed)
                StyledMenuButton(
                  key: ValueKey(index),
                  morphs: true,
                  style: const Style(
                    padding: EdgeInsets.zero,
                    margin: EdgeInsets.all(10),
                  ).merge(look),
                  items: [
                    StyledMenuItem(
                      label: 'Open',
                      onPressed: () => showStyledDialog<void>(
                        context: tester.element(find.byKey(ValueKey(index))),
                        morphs: true,
                        barrierColor: const Color(0x00000000),
                        builder: (_) => const Text('Dialog'),
                      ),
                    ),
                  ],
                  child: const SizedBox.square(
                    dimension: 60,
                    child: ColoredBox(color: green),
                  ),
                ),
            ],
          ),
        ),
      );
      final buttons = tester.getRect(find.byType(Row).first);
      final before = (await exactPicture(tester)).cut(buttons);
      for (var index = 0; index < looks.length; index++) {
        await tester.tap(find.byKey(ValueKey(index)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.text('Dialog'), findsOne);
        final now = (await exactPicture(tester)).cut(buttons);
        expect(now.differencesTo(before), 0, reason: '${looks[index]}');
        Navigator.pop(tester.element(find.text('Dialog')));
        await tester.pumpAndSettle();
      }
    },
  );

  group('A popup that closes', () {
    testWidgets('fades along with the dialog of its button', (tester) async {
      tester.resize(const Size(400, 500));
      await tester.pumpWidget(page(const SizedBox(key: ValueKey('page'))));
      showStyledDialog<void>(
        context: tester.element(find.byKey(const ValueKey('page'))),
        semanticLabel: 'Dialog',
        builder: (context) => menu(onPressed: () => Navigator.pop(context)),
      ).ignore();
      await tester.pumpAndSettle();
      toggle(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Item 1'));
      final closing = await film(tester);
      expectSmooth(closing);
      expect(popup, findsNothing);
      expect(find.text('More'), findsNothing);
    });

    testWidgets('fades along with the popup of its button', (tester) async {
      tester.resize(const Size(400, 500));
      await tester.pumpWidget(
        page(
          StyledPopover(
            morphs: true,
            builder: (context, close) => Padding(
              padding: const EdgeInsets.only(top: 60, left: 80),
              child: menu(label: 'Inner', onPressed: close),
            ),
            child: const Text('Outer'),
          ),
        ),
      );
      await tester.tap(find.text('Outer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Item 1'));
      expectSmooth(await film(tester));
      expect(popup, findsNothing);
    });

    testWidgets('fades along with the row of its button', (tester) async {
      tester.resize(const Size(400, 500));
      final rows = ValueNotifier(['First', 'Second']);
      addTearDown(rows.dispose);
      await tester.pumpWidget(
        page(
          ValueListenableBuilder(
            valueListenable: rows,
            builder: (context, all, _) => StyledAnimatedRows(
              items: all,
              itemBuilder: (context, label) => Align(
                child: menu(
                  label: label,
                  onPressed: () => rows.value = const ['First'],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Item 1'));
      expectSmooth(await film(tester));
      expect(find.text('Second'), findsNothing);
    });

    testWidgets('does not become a button on another tab', (tester) async {
      tester.resize(const Size(400, 500));
      final tab = ValueNotifier(0);
      addTearDown(tab.dispose);
      await tester.pumpWidget(
        page(
          ValueListenableBuilder(
            valueListenable: tab,
            builder: (_, index, _) => IndexedStack(
              index: index,
              children: [
                menu(onPressed: () => tab.value = 1),
                const SizedBox(),
              ],
            ),
          ),
        ),
      );
      final edge = tester.getRect(find.text('More')).centerLeft;
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Item 1'));
      // At once, there is another page behind it.
      for (final picture in (await film(tester)).skip(2)) {
        final color = picture.at(edge - const Offset(8, 0));
        expect(color, isNot(isSameColorAs(blue)));
      }
    });

    testWidgets('ends as the button, also if that has another text now', (
      tester,
    ) async {
      tester.resize(const Size(400, 500));
      final label = ValueNotifier('Last change');
      addTearDown(label.dispose);
      await tester.pumpWidget(
        page(
          alignment: const Alignment(-0.5, -0.4),
          ValueListenableBuilder(
            valueListenable: label,
            builder: (_, text, _) =>
                menu(label: text, onPressed: () => label.value = 'Name'),
          ),
        ),
      );
      await tester.tap(find.text('Last change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Item 1'));
      final sides = <double>[], pictures = [await exactPicture(tester)];
      await tester.everyFrame(() async {
        pictures.add(await exactPicture(tester));
        if (popup.evaluate().isNotEmpty) sides.add(boxOf(tester).left);
      });
      expectSmooth(pictures);
      for (var i = 1; i < sides.length; i++) {
        expect(sides[i], closeTo(sides[i - 1], 20), reason: '$sides');
      }
    });

    testWidgets('ends as the button, also if that has another size now', (
      tester,
    ) async {
      tester.resize(const Size(400, 500));
      final width = ValueNotifier(200.0);
      addTearDown(width.dispose);
      await tester.pumpWidget(
        page(
          alignment: const Alignment(-0.5, -0.4),
          ValueListenableBuilder(
            valueListenable: width,
            builder: (_, width, _) => menu(
              style: Style(color: blue, width: width),
            ),
          ),
        ),
      );
      toggle(tester);
      await tester.pumpAndSettle();
      toggle(tester);
      await tester.pump(const Duration(milliseconds: 16));
      width.value = 80;
      expectSmooth(await film(tester));
    });

    testWidgets('never gets thinner than the button', (tester) async {
      tester.resize(const Size(400, 700));
      final height = ValueNotifier(60.0);
      addTearDown(height.dispose);
      await tester.pumpWidget(
        page(
          StyledPopover(
            morphs: true,
            builder: (context, close) => ValueListenableBuilder(
              valueListenable: height,
              builder: (_, height, _) => SizedBox(width: 150, height: height),
            ),
            child: const Text('More'),
          ),
        ),
      );
      final button = buttonOf(tester);
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(390, 690));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      // While it closes, there is more in it.
      height.value = 300;
      var frames = 0;
      await tester.everyFrame(() {
        if (popup.evaluate().isEmpty) return;
        frames++;
        expect(boxOf(tester).height, greaterThan(button.height - 0.5));
      });
      expect(frames, greaterThan(5));
    });
  });

  group('There is always a button or a popup', () {
    /// How many pixels aren't as white as the page.
    int inkOf(Pixels picture) => picture.differencesTo(
      Pixels.empty(picture.width, picture.height)
        ..fill(const Rect.fromLTWH(0, 0, 400, 700), paper),
    );

    testWidgets('when it opens on the other side', (tester) async {
      tester.resize(const Size(400, 600));
      await tester.pumpWidget(
        page(alignment: const Alignment(-0.7, 0.8), menu()),
      );
      final places = <Rect>[];
      for (var i = 0; i < 2; i++) {
        toggle(tester);
        final opening = await film(tester);
        expect([
          for (final picture in opening) inkOf(picture),
        ], everyElement(greaterThan(1000)));
        expectSmooth(opening);
        places.add(boxOf(tester));
        toggle(tester);
        await tester.pumpAndSettle();
      }
      expect(places.last, places.first);
      expect(places.first.bottom, buttonOf(tester).bottom);
    });

    testWidgets('when there is more in it', (tester) async {
      tester.resize(const Size(400, 700));
      final height = ValueNotifier(60.0);
      addTearDown(height.dispose);
      await tester.pumpWidget(
        page(
          alignment: const Alignment(-0.7, 0.6),
          StyledPopover(
            morphs: true,
            popoverStyle: const Style(color: green),
            builder: (context, close) => ValueListenableBuilder(
              valueListenable: height,
              builder: (_, height, _) => SizedBox(width: 150, height: height),
            ),
            child: const Text('More'),
          ),
        ),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      height.value = 300;
      final pictures = await film(tester);
      expect([
        for (final picture in pictures) inkOf(picture),
      ], everyElement(greaterThan(1000)));
    });
  });

  testWidgets('A popup beside its button also keeps its width', (tester) async {
    tester.resize(const Size(400, 500));
    for (final (before, after) in [
      ('The last change', 'Name'),
      ('Name', 'The last change'),
    ]) {
      final label = ValueNotifier(before);
      addTearDown(label.dispose);
      await tester.pumpWidget(
        page(
          alignment: const Alignment(-0.8, -0.4),
          ValueListenableBuilder(
            valueListenable: label,
            builder: (_, text, _) => StyledMenuButton(
              items: [
                StyledMenuItem(
                  label: 'A',
                  onPressed: () => label.value = after,
                ),
              ],
              child: Text(text),
            ),
          ),
        ),
      );
      await tester.tap(find.text(before));
      await tester.pumpAndSettle();
      final surface = find
          .ancestor(of: find.text('A'), matching: find.byType(StyledContainer))
          .last;
      final Size(:width) = tester.getSize(surface);
      await tester.tap(find.text('A'));
      var frames = 0;
      await tester.everyFrame(() {
        if (find.text('A').evaluate().isEmpty) return;
        frames++;
        expect(tester.getSize(surface).width, width);
      });
      expect(frames, greaterThan(5));
      expect(find.text(after), findsOne);
      // The next time, it fits again.
      await tester.tap(find.text(after));
      await tester.pumpAndSettle();
      expect((tester.getSize(surface).width - width).abs(), greaterThan(50));
      await tester.tapAt(const Offset(390, 490));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('A popup stays on the screen if its button does not', (
    tester,
  ) async {
    tester.resize(const Size(400, 600));
    final scroll = ScrollController(initialScrollOffset: 24);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      page(
        ListView(
          controller: scroll,
          children: [
            Align(child: menu()),
            const SizedBox(height: 900),
          ],
        ),
      ),
    );
    expect(buttonOf(tester).top, lessThan(-10));
    toggle(tester);
    await tester.pumpAndSettle();
    expect(boxOf(tester).top, greaterThanOrEqualTo(0));
    toggle(tester);
    expectSmooth(await film(tester));
  });

  testWidgets('A popup keeps its margin at the edge of the screen', (
    tester,
  ) async {
    tester.resize(const Size(400, 600));
    for (final alignment in [Alignment.topLeft, Alignment.bottomRight]) {
      await tester.pumpWidget(
        page(
          alignment: alignment,
          menu(menuStyle: const Style(margin: EdgeInsets.all(40))),
        ),
      );
      toggle(tester);
      await tester.pumpAndSettle();
      expect(
        const Rect.fromLTWH(40, 40, 320, 520).expandToInclude(boxOf(tester)),
        const Rect.fromLTWH(40, 40, 320, 520),
      );
      toggle(tester);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('A popup also grows out of nothing', (tester) async {
    await tester.pumpWidget(
      page(
        StyledMenuButton.custom(
          morphs: true,
          items: [StyledMenuItem(label: 'Item', onPressed: () {})],
          buttonBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
    toggle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Item'), findsOne);
    toggle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Item'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('What is in a popup stays when a theme stops this', (
    tester,
  ) async {
    Widget themed({required bool popupsMorph}) => page(
      theme: StyledThemeData(popupsMorph: popupsMorph),
      StyledPopover(
        builder: (context, close) => const SizedBox(
          width: 200,
          child: StyledTextField(semanticLabel: 'Name'),
        ),
        child: const Text('Edit'),
      ),
    );
    await tester.pumpWidget(themed(popupsMorph: true));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Hello');
    for (final popupsMorph in [false, true]) {
      await tester.pumpWidget(themed(popupsMorph: popupsMorph));
      await tester.pumpAndSettle();
      expect(popup, popupsMorph ? findsOne : findsNothing);
      expect(find.text('Hello'), findsOne);
    }
  });
}
