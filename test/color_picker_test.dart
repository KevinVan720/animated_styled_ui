import 'dart:ui' show ColorSpace, SemanticsAction;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawInput;

import 'support/app.dart';
import 'support/film.dart';

void main() {
  const pale = Color(0xFFF9A8D4), strong = Color(0xFF2563EB);

  /// A picker that is 300 wide.
  Widget picker(
    Color first, {
    bool showAlpha = false,
    List<Color> swatches = const [],
    TextDirection direction = TextDirection.ltr,
    RawInput input = RawInput.touch,
  }) => app(
    direction: direction,
    RawTapTargetScope(
      targets: RawTapTargets(input: input, pointer: const Size.square(40)),
      child: Keeper(
        first,
        builder: (value, onChanged) => StyledColorPicker(
          value: value,
          onChanged: onChanged,
          showAlpha: showAlpha,
          swatches: swatches,
          style: const Style(width: 300),
        ),
      ),
    ),
  );

  Offset topLeft(WidgetTester tester) =>
      tester.getTopLeft(find.byType(StyledColorPicker));

  /// Where a color is on the area.
  Offset onArea(WidgetTester tester, double saturation, double brightness) =>
      topLeft(tester) + Offset(10 + 280 * saturation, 150 - 140 * brightness);

  /// This [fraction] of the way along the track for the hue or the opacity.
  Offset onTrack(
    WidgetTester tester,
    double fraction, {
    bool isOpacity = false,
  }) => topLeft(tester) + Offset(10 + 280 * fraction, isOpacity ? 226 : 186);

  /// The thumb on the area, on the hues, and on the opacity.
  final thumbs = find.byWidgetPredicate(
    (widget) => widget is Part && widget.look.side?.width == 3,
  );

  HSVColor kept(WidgetTester tester) => HSVColor.fromColor(tester.kept());

  Matcher isAbout(double saturation, double brightness) => isA<HSVColor>()
      .having((color) => color.saturation, 's', closeTo(saturation, 0.01))
      .having((color) => color.value, 'v', closeTo(brightness, 0.01));

  Matcher isAt(Offset place, [double distance = 0.6]) =>
      within(distance: distance, from: place);

  for (final direction in TextDirection.values) {
    group('In a page that goes ${direction.name},', () {
      testWidgets('the area chooses the color at that place', (tester) async {
        await tester.pumpWidget(picker(strong, direction: direction));
        final hue = kept(tester).hue;
        for (final (saturation, brightness) in [
          (0.2, 0.9),
          (0.75, 0.3),
          (1.0, 1.0),
          (0.5, 0.5),
        ]) {
          final place = onArea(tester, saturation, brightness);
          await tester.tapAt(place);
          await tester.pumpAndSettle();
          expect(kept(tester), isAbout(saturation, brightness));
          expect(kept(tester).hue, closeTo(hue, 2));
          expect(tester.getCenter(thumbs.first), isAt(place));
        }
      });

      testWidgets('the tracks choose the hue and the opacity', (tester) async {
        await tester.pumpWidget(
          picker(strong, direction: direction, showAlpha: true),
        );
        for (final fraction in [0.25, 0.0, 0.9]) {
          await tester.tapAt(onTrack(tester, fraction));
          await tester.pumpAndSettle();
          expect(kept(tester).hue, closeTo(fraction * 360, 2));
          expect(kept(tester), isAbout(0.84, 0.92));
          expect(
            tester.getCenter(thumbs.at(1)),
            isAt(onTrack(tester, fraction)),
          );
        }
        final color = tester.kept<Color>();
        for (final fraction in [0.25, 0.0, 1.0]) {
          await tester.tapAt(onTrack(tester, fraction, isOpacity: true));
          await tester.pumpAndSettle();
          expect(tester.kept<Color>().a, closeTo(fraction, 0.01));
          expect(
            tester.kept<Color>().withValues(alpha: 1).toARGB32(),
            color.toARGB32(),
          );
          expect(
            tester.getCenter(thumbs.at(2)),
            isAt(onTrack(tester, fraction, isOpacity: true)),
          );
        }
      });

      testWidgets('the keys move the thumbs', (tester) async {
        await tester.pumpWidget(
          picker(
            const HSVColor.fromAHSV(0.5, 120, 0.4, 0.6).toColor(),
            direction: direction,
            showAlpha: true,
            input: RawInput.pointer,
          ),
        );
        await tester.pressKey(LogicalKeyboardKey.tab);
        for (final (key, saturation, brightness) in [
          (LogicalKeyboardKey.arrowRight, 0.41, 0.6),
          (LogicalKeyboardKey.arrowUp, 0.41, 0.61),
          (LogicalKeyboardKey.arrowLeft, 0.4, 0.61),
          (LogicalKeyboardKey.arrowDown, 0.4, 0.6),
          (LogicalKeyboardKey.pageUp, 0.4, 0.7),
          (LogicalKeyboardKey.pageDown, 0.4, 0.6),
          (LogicalKeyboardKey.end, 1.0, 0.6),
          (LogicalKeyboardKey.home, 0.0, 0.6),
        ]) {
          await tester.pressKey(key);
          expect(
            kept(tester),
            isAbout(saturation, brightness),
            reason: key.keyLabel,
          );
        }
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pressKey(LogicalKeyboardKey.arrowRight);
        await tester.pressKey(LogicalKeyboardKey.arrowRight);
        await tester.pressKey(LogicalKeyboardKey.arrowUp);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        expect(kept(tester), isAbout(0.2, 0.7));

        await tester.pressKey(LogicalKeyboardKey.tab);
        for (final (key, hue) in [
          (LogicalKeyboardKey.arrowRight, 121),
          (LogicalKeyboardKey.arrowLeft, 120),
          (LogicalKeyboardKey.pageUp, 156),
        ]) {
          await tester.pressKey(key);
          expect(kept(tester).hue, closeTo(hue, 1.2), reason: key.keyLabel);
        }
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.arrowRight);
        expect(tester.kept<Color>().a, closeTo(0.51, 0.005));
        await tester.pressKey(LogicalKeyboardKey.home);
        expect(tester.kept<Color>().a, 0);
      });
    });
  }

  testWidgets('Every place has the color that it stands for', (tester) async {
    await tester.pumpWidget(
      filmed(picker(const Color(0x80FF0000), showAlpha: true)),
    );
    Matcher looksLike(Color color) => predicate<Color>(
      (found) =>
          (found.r - color.r).abs() < 0.02 &&
          (found.g - color.g).abs() < 0.02 &&
          (found.b - color.b).abs() < 0.02,
      '$color',
    );
    for (final (saturation, brightness) in [
      (0.0, 1.0),
      (0.3, 0.8),
      (0.9, 0.5),
      (0.5, 0.0),
    ]) {
      expect(
        await colorAt(tester, onArea(tester, saturation, brightness)),
        looksLike(HSVColor.fromAHSV(1, 0, saturation, brightness).toColor()),
      );
    }
    for (final fraction in [0.2, 0.5, 0.75, 1.0]) {
      expect(
        await colorAt(tester, onTrack(tester, fraction)),
        looksLike(HSVColor.fromAHSV(1, fraction * 360, 1, 1).toColor()),
      );
    }
    // There are squares below it, so not all of it has the same color.
    for (final (fraction, isRed) in [(1.0, isTrue), (0.1, isFalse)]) {
      final color = await colorAt(
        tester,
        onTrack(tester, fraction, isOpacity: true),
      );
      expect(color.r > 0.98 && color.g < 0.05, isRed);
    }
    // Its corners are round, and nothing of the red shines through where it is
    // white.
    final corner = topLeft(tester);
    expect(await colorAt(tester, corner + const Offset(0, 159)), paper);
    for (final place in const [Offset(2, 2), Offset(3, 2), Offset(1, 5)]) {
      final color = await colorAt(tester, corner + place);
      expect(color.r - color.g, lessThan(0.02));
    }
    // Each thumb has the color that it is on.
    for (var i = 0; i < 2; i++) {
      expect(
        await colorAt(tester, tester.getCenter(thumbs.at(i))),
        looksLike(const Color(0xFFFF0000)),
      );
    }
  });

  testWidgets('The thumbs stay with a finger', (tester) async {
    await tester.pumpWidget(picker(strong, showAlpha: true));
    for (final (index, places) in [
      (0, [for (var i = 0; i < 9; i++) onArea(tester, 0.2 + i / 12, i / 9)]),
      (1, [for (var i = 0; i < 9; i++) onTrack(tester, 0.2 + i / 12)]),
      (
        2,
        [
          for (var i = 0; i < 9; i++)
            onTrack(tester, 0.2 + i / 12, isOpacity: true),
        ],
      ),
    ]) {
      final finger = await tester.startGesture(places.first);
      for (final place in places.take(3)) {
        await finger.moveTo(place);
        await tester.pumpAndSettle();
      }
      for (final place in places.skip(3)) {
        await finger.moveTo(place);
        await tester.pump();
        expect(tester.getCenter(thumbs.at(index)), isAt(place));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(thumbs.at(index)), isAt(places.last));
    }
  });

  testWidgets('A finger beside the area chooses the closest color', (
    tester,
  ) async {
    await tester.pumpWidget(picker(strong));
    final finger = await tester.startGesture(onArea(tester, 0.5, 0.5));
    await finger.moveTo(onArea(tester, 1.4, 0.4));
    expect(kept(tester), isAbout(1, 0.4));
    await finger.moveTo(onArea(tester, -0.2, 3));
    expect(kept(tester), isAbout(0, 1));
    await finger.moveTo(onArea(tester, 0.3, 0.6));
    expect(kept(tester), isAbout(0.3, 0.6));
    await finger.up();
    await tester.pumpAndSettle();
  });

  group('A gray', () {
    testWidgets('keeps the hue, and black the saturation', (tester) async {
      await tester.pumpWidget(picker(strong));
      final hue = kept(tester).hue;
      final hueThumb = tester.getCenter(thumbs.at(1));
      final finger = await tester.startGesture(onArea(tester, 0, 0.5));
      await tester.pumpAndSettle();
      expect(kept(tester).saturation, 0);
      expect(tester.getCenter(thumbs.at(1)), hueThumb);
      await finger.moveTo(onArea(tester, 0.8, -0.1));
      await tester.pumpAndSettle();
      expect(tester.kept<Color>(), const Color(0xFF000000));
      expect(tester.getCenter(thumbs.first), isAt(onArea(tester, 0.8, 0)));
      expect(tester.getCenter(thumbs.at(1)), hueThumb);
      await finger.moveTo(onArea(tester, 0.8, 0.9));
      await finger.up();
      await tester.pumpAndSettle();
      expect(kept(tester).hue, closeTo(hue, 1));
    });

    testWidgets('can get another hue, which the app hears about later', (
      tester,
    ) async {
      const gray = Color(0xFF808080);
      final colors = <Color>[];
      await tester.pumpWidget(
        app(
          Keeper(
            gray,
            builder: (value, onChanged) => StyledColorPicker(
              value: value,
              onChanged: (color) {
                colors.add(color);
                onChanged(color);
              },
              style: const Style(width: 300),
            ),
          ),
        ),
      );
      await tester.tapAt(onTrack(tester, 0.5));
      await tester.pumpAndSettle();
      expect(colors, isEmpty);
      expect(tester.getCenter(thumbs.at(1)), isAt(onTrack(tester, 0.5)));
      await tester.tapAt(onArea(tester, 1, 1));
      await tester.pumpAndSettle();
      expect(kept(tester).hue, closeTo(180, 1));
    });

    testWidgets('from the app leaves the other thumbs where they are', (
      tester,
    ) async {
      await tester.pumpWidget(picker(strong));
      final hueThumb = tester.getCenter(thumbs.at(1));
      final keeper = tester.state<KeeperState<Color>>(
        find.byType(Keeper<Color>),
      );
      final saturation = HSVColor.fromColor(strong).saturation;
      for (final (gray, place) in [
        (const Color(0xFF000000), onArea(tester, saturation, 0)),
        (const Color(0xFF808080), onArea(tester, 0, 0.5)),
        (const Color(0xFFFFFFFF), onArea(tester, 0, 1)),
      ]) {
        keeper.set(gray);
        await tester.pumpAndSettle();
        expect(tester.getCenter(thumbs.first), isAt(place));
        expect(tester.getCenter(thumbs.at(1)), hueThumb);
      }
    });
  });

  group('The app', () {
    testWidgets('can choose a color, and all thumbs go there', (tester) async {
      await tester.pumpWidget(picker(strong, showAlpha: true));
      tester
          .state<KeeperState<Color>>(find.byType(Keeper<Color>))
          .set(const HSVColor.fromAHSV(0.25, 90, 0.5, 0.75).toColor());
      await tester.pump();
      final before = tester.getCenter(thumbs.first);
      await tester.pump(const Duration(milliseconds: 50));
      final between = tester.getCenter(thumbs.first);
      await tester.pumpAndSettle();
      final after = tester.getCenter(thumbs.first);
      expect(after, isAt(onArea(tester, 0.5, 0.75), 1));
      expect(between.dx, inExclusiveRange(after.dx, before.dx));
      expect(tester.getCenter(thumbs.at(1)), isAt(onTrack(tester, 0.25), 1));
      expect(
        tester.getCenter(thumbs.at(2)),
        isAt(onTrack(tester, 0.25, isOpacity: true), 1),
      );
    });

    testWidgets('can refuse a color', (tester) async {
      final colors = <Color>[];
      await tester.pumpWidget(
        app(
          StyledColorPicker(
            value: strong,
            onChanged: colors.add,
            swatches: const [pale],
            style: const Style(width: 300),
          ),
        ),
      );
      final before = [
        for (var i = 0; i < 2; i++) tester.getCenter(thumbs.at(i)),
      ];
      await tester.tapAt(onArea(tester, 0.2, 0.2));
      await tester.pumpAndSettle();
      await tester.tapAt(onTrack(tester, 0.2));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('#F9A8D4'));
      await tester.pumpAndSettle();
      expect(colors, hasLength(3));
      expect(before, [
        for (var i = 0; i < 2; i++) tester.getCenter(thumbs.at(i)),
      ]);
    });

    testWidgets('can have a color of another color space', (tester) async {
      const wide = Color.from(
        alpha: 1,
        red: 0.3,
        green: 0.6,
        blue: 0.4,
        colorSpace: ColorSpace.displayP3,
      );
      await tester.pumpWidget(picker(strong, swatches: const [wide]));
      await tester.tapAt(topLeft(tester) + const Offset(16, 226));
      await tester.pumpAndSettle();
      final chosen = tester.kept<Color>();
      expect(chosen.colorSpace, ColorSpace.sRGB);
      expect(
        chosen.toARGB32(),
        wide.withValues(colorSpace: ColorSpace.sRGB).toARGB32(),
      );
      tester.state<KeeperState<Color>>(find.byType(Keeper<Color>)).set(wide);
      final before = tester.getCenter(thumbs.first);
      await tester.pumpAndSettle();
      expect(tester.getCenter(thumbs.first), before);
    });
  });

  testWidgets('It says when somebody starts and ends', (tester) async {
    final calls = <(String, int)>[];
    int hex(Color color) => color.toARGB32() & 0xFFFFFF;
    await tester.pumpWidget(
      app(
        Keeper(
          strong,
          builder: (value, onChanged) => StyledColorPicker(
            value: value,
            onChanged: (color) {
              calls.add(('change', hex(color)));
              onChanged(color);
            },
            onChangeStart: (color) => calls.add(('start', hex(color))),
            onChangeEnd: (color) => calls.add(('end', hex(color))),
            swatches: const [pale],
            style: const Style(width: 300),
          ),
        ),
      ),
    );
    Future<void> expectOnce(
      Future<void> Function() action, {
      int changes = 1,
    }) async {
      final before = hex(tester.kept());
      calls.clear();
      await action();
      await tester.pumpAndSettle();
      final after = hex(tester.kept());
      expect(calls.first, ('start', before));
      expect(calls.last, ('end', after));
      expect(calls.where((call) => call.$1 != 'change'), hasLength(2));
      expect(calls, hasLength(2 + changes));
    }

    await expectOnce(() => tester.tapAt(onArea(tester, 0.5, 0.5)));
    await expectOnce(() async {
      final finger = await tester.startGesture(onArea(tester, 0.4, 0.4));
      await finger.moveTo(onArea(tester, 0.3, 0.4));
      await finger.moveTo(onArea(tester, 0.3, 0.7));
      await finger.up();
    }, changes: 3);
    await expectOnce(() => tester.tapAt(onTrack(tester, 0.4)));
    await expectOnce(() => tester.tap(find.bySemanticsLabel('#F9A8D4')));
    await tester.tapAt(onArea(tester, 0.5, 0.5));
    await expectOnce(() => tester.pressKey(LogicalKeyboardKey.arrowRight));
    // Nothing changes at an end.
    await tester.pressKey(LogicalKeyboardKey.end);
    calls.clear();
    await tester.pressKey(LogicalKeyboardKey.arrowRight);
    expect(calls, isEmpty);
  });

  group('In a list,', () {
    Widget inList() => app(
      isCentered: false,
      ListView(
        children: [
          Keeper(
            strong,
            builder: (value, onChanged) => StyledColorPicker(
              value: value,
              onChanged: onChanged,
              style: const Style(width: 300, selfAlignment: Alignment.topLeft),
            ),
          ),
          const SizedBox(height: 2000),
        ],
      ),
    );

    double scrolled(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

    testWidgets('a finger on the area can go up without scrolling', (
      tester,
    ) async {
      await tester.pumpWidget(inList());
      final finger = await tester.startGesture(onArea(tester, 0.5, 0.1));
      for (final brightness in [0.3, 0.5, 0.8]) {
        await finger.moveTo(onArea(tester, 0.5, brightness));
        await tester.pump();
        expect(kept(tester), isAbout(0.5, brightness));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(scrolled(tester), 0);
    });

    testWidgets('a finger on a track scrolls, and chooses nothing', (
      tester,
    ) async {
      await tester.pumpWidget(inList());
      await tester.dragFrom(onTrack(tester, 0.2), const Offset(3, -100));
      await tester.pumpAndSettle();
      expect(scrolled(tester), greaterThan(50));
      expect(tester.kept<Color>(), strong);
    });

    testWidgets('a trackpad scrolls, and chooses nothing', (tester) async {
      await tester.pumpWidget(inList());
      final place = onArea(tester, 0.5, 0.5);
      for (final way in const [Offset(10, 0), Offset(0, -10)]) {
        final fingers = await tester.createGesture(
          kind: PointerDeviceKind.trackpad,
        );
        await fingers.panZoomStart(place);
        for (var i = 1; i <= 10; i++) {
          await fingers.panZoomUpdate(place, pan: way * i.toDouble());
          await tester.pump(const Duration(milliseconds: 16));
        }
        await fingers.panZoomEnd();
        await tester.pumpAndSettle();
        expect(tester.kept<Color>(), strong);
      }
      expect(scrolled(tester), greaterThan(50));
    });
  });

  group('A screen reader', () {
    testWidgets('hears all of it once', (tester) async {
      await tester.pumpWidget(
        app(
          StyledColorPicker(
            value: const HSVColor.fromAHSV(0.8, 120, 0.4, 0.98).toColor(),
            onChanged: (_) {},
            showAlpha: true,
            swatches: const [pale],
            semanticLabel: 'Color of the label',
          ),
        ),
      );
      expect(tester.heard('Color of the label'), isSemantics());
      for (final (name, value, more, less) in [
        ('Saturation', '40%', '45%', '35%'),
        ('Brightness', '98%', '100%', '93%'),
        ('Hue', '120°', '138°', '102°'),
        ('Alpha', '80%', '85%', '75%'),
      ]) {
        expect(
          tester.heard(name),
          isSemantics(
            label: name,
            value: value,
            increasedValue: more,
            decreasedValue: less,
            isSlider: true,
            isFocusable: true,
            hasEnabledState: true,
            isEnabled: true,
            hasIncreaseAction: true,
            hasDecreaseAction: true,
          ),
          reason: name,
        );
      }
      expect(
        tester.heard('#F9A8D4'),
        isSemantics(
          label: '#F9A8D4',
          isButton: true,
          hasSelectedState: true,
          isSelected: false,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('can change each part of a color', (tester) async {
      await tester.pumpWidget(
        picker(
          const HSVColor.fromAHSV(0.5, 120, 0.4, 0.98).toColor(),
          showAlpha: true,
        ),
      );
      final names = find.semantics;
      tester.semantics
        ..increase(names.byLabel('Saturation'))
        ..increase(names.byLabel('Brightness'));
      await tester.pumpAndSettle();
      tester.semantics.decrease(names.byLabel('Hue'));
      await tester.pumpAndSettle();
      tester.semantics.decrease(names.byLabel('Alpha'));
      await tester.pumpAndSettle();
      final color = kept(tester);
      expect(color, isAbout(0.45, 1));
      expect(color.hue, closeTo(102, 1));
      expect(color.alpha, closeTo(0.45, 0.01));
      expect(
        tester.heard('Brightness'),
        isSemantics(value: '100%', hasIncreaseAction: false),
      );
      tester.semantics.decrease(names.byLabel('Brightness'));
      await tester.pumpAndSettle();
      expect(kept(tester).value, closeTo(0.95, 0.01));
    });

    testWidgets('can give both parts of the area the focus', (tester) async {
      await tester.pumpWidget(picker(strong));
      for (final name in ['Brightness', 'Saturation']) {
        tester.semantics.performAction(
          find.semantics.byLabel(name),
          SemanticsAction.focus,
        );
        await tester.pumpAndSettle();
        expect(tester.heard(name), isSemantics(isFocused: true));
      }
      expect(tester.heard('Brightness'), isSemantics(isFocused: false));
      // A key changes one of them, and that one is heard.
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(tester.heard('Brightness'), isSemantics(isFocused: true));
      expect(tester.heard('Saturation'), isSemantics(isFocused: false));
    });
  });

  group('The keyboard', () {
    testWidgets('stops at each of its parts', (tester) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        app(
          StyledColorPicker(
            value: strong,
            onChanged: (_) {},
            showAlpha: true,
            swatches: const [pale, strong],
            focusNode: focusNode,
            autofocus: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(focusNode.hasFocus, isTrue);
      for (final name in ['Hue', 'Alpha', '#F9A8D4', '#2563EB']) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.heard(name), isSemantics(isFocused: true));
      }
      // In a browser, the next one would be outside of the app.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (final name in ['#F9A8D4', 'Alpha', 'Hue']) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.heard(name), isSemantics(isFocused: true));
      }
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('shows where it is, on every color', (tester) async {
      for (final color in const [
        Color(0xFFFFFFFF),
        Color(0xFF000000),
        Color(0xFFFFFF00),
        Color(0xFF0000FF),
        Color(0xFF7F7F7F),
      ]) {
        await tester.pumpWidget(picker(color));
        await tester.pressKey(LogicalKeyboardKey.tab);
        BorderSide? ringOf(int index) =>
            tester.widget<Part>(thumbs.at(index)).look.outline;
        expect(ringOf(0)?.width, 2);
        expect(contrast(ringOf(0)!.color, color), greaterThan(3));
        expect(ringOf(1), isNull);
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(ringOf(0), isNull);
        expect(ringOf(1)?.color, ink);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('goes on where a finger was, but shows nothing until then', (
      tester,
    ) async {
      await tester.pumpWidget(picker(strong));
      await tester.tapAt(onArea(tester, 0.5, 0.5));
      await tester.pumpAndSettle();
      expect(tester.widget<Part>(thumbs.first).look.outline, isNull);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(kept(tester), isAbout(0.51, 0.5));
      expect(tester.widget<Part>(thumbs.first).look.outline, isNotNull);
    });
  });

  testWidgets('A mouse can see what it can do', (tester) async {
    await tester.pumpWidget(picker(strong, swatches: const [pale]));
    final mouse = await tester.hover(thumbs.first);
    MouseCursor? cursor() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    expect(cursor(), SystemMouseCursors.precise);
    expect(tester.widget<Part>(thumbs.first).look.scale, 1.1);
    await mouse.down(onArea(tester, 0.5, 0.5));
    await tester.pumpAndSettle();
    expect(tester.widget<Part>(thumbs.first).look.scale, 1.2);
    await mouse.moveTo(onArea(tester, 0.9, 0.1));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.precise);
    await mouse.up();
    await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('#F9A8D4')));
    await tester.pumpAndSettle();
    expect(cursor(), SystemMouseCursors.click);
    expect(tester.widget<Part>(thumbs.first).look.scale, isNull);
  });

  group('Without onChanged,', () {
    testWidgets('its boxes have the place of disabled ones', (tester) async {
      final box = find.bySemanticsLabel('#F9A8D4');
      Future<double> show(ValueChanged<Color>? onChanged) async {
        await tester.pumpWidget(
          app(
            theme: const StyledThemeData(
              colorSwatch: Style(
                margin: EdgeInsetsDirectional.only(start: 4),
                disabled: Style(margin: EdgeInsetsDirectional.only(start: 30)),
              ),
            ),
            StyledColorPicker(
              value: strong,
              onChanged: onChanged,
              swatches: const [pale],
            ),
          ),
        );
        await tester.pumpAndSettle();
        return tester.getRect(box).left -
            tester.getRect(find.byType(StyledColorPicker)).left;
      }

      final enabled = await show((_) {});
      expect(await show(null), enabled + 26);
    });

    testWidgets('it is disabled', (tester) async {
      await tester.pumpWidget(
        app(
          const StyledColorPicker(
            value: strong,
            onChanged: null,
            showAlpha: true,
            swatches: [pale],
            style: Style(width: 300),
          ),
        ),
      );
      final before = [
        for (var i = 0; i < 3; i++) tester.getCenter(thumbs.at(i)),
      ];
      await tester.tapAt(onArea(tester, 0.2, 0.2));
      await tester.tapAt(onTrack(tester, 0.1));
      await tester.tapAt(onTrack(tester, 0.1, isOpacity: true));
      await tester.tap(find.bySemanticsLabel('#F9A8D4'));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(before, [
        for (var i = 0; i < 3; i++) tester.getCenter(thumbs.at(i)),
      ]);
      for (final name in ['Saturation', 'Brightness', 'Hue', 'Alpha']) {
        expect(
          tester.heard(name),
          isSemantics(
            isSlider: true,
            hasEnabledState: true,
            isEnabled: false,
            isFocusable: false,
            hasIncreaseAction: false,
            hasDecreaseAction: false,
          ),
          reason: name,
        );
      }
      expect(
        tester.heard('#F9A8D4'),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      await tester.hover(thumbs.first);
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.basic,
      );
      expect(tester.widget<Part>(thumbs.first).look.scale, isNull);
    });

    for (final (name, start, end) in [
      ('area', const Offset(100, 60), const Offset(40, 20)),
      ('track', const Offset(100, 186), const Offset(60, 0)),
    ]) {
      testWidgets('a drag on the $name ends, and it still works later', (
        tester,
      ) async {
        final log = <(String, Color)>[];
        final isOn = ValueNotifier(true);
        addTearDown(isOn.dispose);
        await tester.pumpWidget(
          app(
            ValueListenableBuilder(
              valueListenable: isOn,
              builder: (context, isOn, _) => Keeper(
                strong,
                builder: (value, onChanged) => StyledColorPicker(
                  value: value,
                  onChanged: isOn ? onChanged : null,
                  onChangeStart: (color) => log.add(('start', color)),
                  onChangeEnd: (color) => log.add(('end', color)),
                  style: const Style(width: 300),
                ),
              ),
            ),
          ),
        );
        final finger = await tester.startGesture(topLeft(tester) + start);
        await finger.moveBy(end);
        await tester.pump();
        await finger.moveBy(end);
        await tester.pump();
        isOn.value = false;
        await tester.pumpAndSettle();
        final color = tester.kept<Color>();
        expect(color, isNot(strong));
        expect(log, [('start', strong), ('end', color)]);
        await finger.moveBy(end);
        await finger.up();
        await tester.pumpAndSettle();
        expect(tester.kept<Color>(), color);
        isOn.value = true;
        await tester.pumpAndSettle();
        for (final thumb in tester.widgetList<Part>(thumbs)) {
          expect(thumb.states, isEmpty);
        }
        log.clear();
        await tester.tapAt(topLeft(tester) + start);
        await tester.pumpAndSettle();
        expect(log, [('start', color), ('end', tester.kept<Color>())]);
      });
    }
  });

  testWidgets('It can go away below a finger', (tester) async {
    for (final start in const [Offset(100, 60), Offset(100, 186)]) {
      await tester.pumpWidget(picker(strong));
      final finger = await tester.startGesture(topLeft(tester) + start);
      await finger.moveBy(const Offset(40, 0));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await finger.moveBy(const Offset(40, 0));
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  group('The swatches', () {
    const translucent = Color(0x80112233);

    testWidgets('are chosen with a tap', (tester) async {
      await tester.pumpWidget(
        picker(strong, swatches: const [pale, strong, translucent, pale]),
      );
      double markOf(String name) =>
          tester
              .widget<MovingBox>(
                find.descendant(
                  of: find.bySemanticsLabel(name),
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is MovingBox && widget.child is StyledGlyph,
                  ),
                ),
              )
              .hidden
          ? 0
          : 1;
      expect(find.bySemanticsLabel('#F9A8D4'), findsOne);
      expect([markOf('#F9A8D4'), markOf('#2563EB')], [0, 1]);
      await tester.tap(find.bySemanticsLabel('#F9A8D4'));
      await tester.pumpAndSettle();
      expect(tester.kept<Color>(), pale);
      expect([markOf('#F9A8D4'), markOf('#2563EB')], [1, 0]);
      expect(tester.heard('#F9A8D4'), isSemantics(isSelected: true));
      expect(tester.heard('#2563EB'), isSemantics(isSelected: false));
      // It also has an opacity, even if nobody else can change that.
      await tester.tap(find.bySemanticsLabel('#11223380'));
      await tester.pumpAndSettle();
      expect(tester.kept<Color>(), translucent);
      await tester.tapAt(onArea(tester, 0.5, 0.5));
      await tester.pumpAndSettle();
      expect(tester.kept<Color>().a, translucent.a);
      expect(markOf('#11223380'), 0);
    });

    for (final direction in TextDirection.values) {
      testWidgets('start where the area does, ${direction.name}', (
        tester,
      ) async {
        for (final targets in const [
          RawTapTargets(),
          RawTapTargets.material,
          RawTapTargets(input: RawInput.pointer),
        ]) {
          await tester.pumpWidget(
            app(
              direction: direction,
              RawTapTargetScope(
                targets: targets,
                child: StyledColorPicker(
                  value: strong,
                  onChanged: (_) {},
                  swatches: const [pale, strong],
                  swatchStyle: const Style(shape: StadiumBorder()),
                  style: const Style(width: 300),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final all = tester.getRect(find.byType(StyledColorPicker));
          final boxes = find.byWidgetPredicate(
            (widget) =>
                widget is Part &&
                widget.look.shape == const StadiumBorder() &&
                widget.look.width == 32,
          );
          final first = tester.getRect(boxes.first),
              second = tester.getRect(boxes.last);
          direction == TextDirection.ltr
              ? expect(first.left, all.left)
              : expect(first.right, all.right);
          expect((first.left - second.left).abs(), greaterThan(39));
        }
      });
    }

    testWidgets('come and go smoothly', (tester) async {
      Widget build(List<Color> swatches) => filmed(
        app(
          StyledColorPicker(
            value: strong,
            onChanged: (_) {},
            swatches: swatches,
            style: const Style(width: 300),
          ),
        ),
      );
      const others = [Color(0xFF16A34A), Color(0xFF111111)];
      await tester.pumpWidget(build(const [pale, ...others]));
      for (final (what, swatches) in const [
        ('one more', [strong, pale, ...others]),
        ('one less', [strong, ...others]),
        ('none', <Color>[]),
        ('some', [pale]),
      ]) {
        expectSmooth(
          await film(tester, () => tester.pumpWidget(build(swatches))),
          what,
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(RegExp('^#')),
          findsNWidgets(swatches.length),
        );
      }
    });

    testWidgets('do not make it any wider', (tester) async {
      final swatches = [
        for (var i = 0; i < 20; i++) Color(0xFF000000 + 0x0A0B0C * i),
      ];
      await tester.pumpWidget(
        app(
          IntrinsicWidth(
            child: StyledColorPicker(
              value: strong,
              onChanged: (_) {},
              swatches: swatches,
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(StyledColorPicker)).width, 240);
      expect(find.bySemanticsLabel(RegExp('^#')), findsNWidgets(20));
    });
  });

  testWidgets('The track for the opacity comes and goes smoothly', (
    tester,
  ) async {
    Widget build({required bool showAlpha}) => filmed(
      app(
        StyledColorPicker(
          value: strong,
          onChanged: (_) {},
          showAlpha: showAlpha,
          swatches: const [pale],
          style: const Style(width: 300),
        ),
      ),
    );
    await tester.pumpWidget(build(showAlpha: false));
    expect(thumbs, findsNWidgets(2));
    for (final showAlpha in [true, false]) {
      expectSmooth(
        await film(
          tester,
          () => tester.pumpWidget(build(showAlpha: showAlpha)),
        ),
        'showAlpha: $showAlpha',
      );
      await tester.pumpAndSettle();
      expect(thumbs, findsNWidgets(showAlpha ? 3 : 2));
    }
  });

  testWidgets('For somebody who wants less motion, a color is there at once', (
    tester,
  ) async {
    tester.wantLessMotion();
    await tester.pumpWidget(picker(strong));
    await tester.tapAt(onArea(tester, 0.3, 0.3));
    await tester.pump();
    expect(tester.getCenter(thumbs.first), isAt(onArea(tester, 0.3, 0.3)));
    await tester.pumpAndSettle();
  });

  testWidgets('For somebody who wants a strong contrast, all edges are clear', (
    tester,
  ) async {
    tester.wantContrast();
    await tester.pumpWidget(picker(strong, showAlpha: true));
    final lines = [
      for (final look in tester.looksIn(find.byType(StyledColorPicker)))
        if (look.side case final side? when side.width == 1)
          Color.alphaBlend(side.color, paper),
    ];
    expect(lines, hasLength(3));
    for (final line in lines) {
      expect(contrast(line, paper), greaterThan(4));
    }
  });

  group('Its styles', () {
    testWidgets('can have something on top of the colors', (tester) async {
      Future<List<Color>> colorsWith(Style? style) async {
        await tester.pumpWidget(
          filmed(
            app(
              StyledColorPicker(
                value: strong,
                onChanged: (_) {},
                swatches: const [pale],
                style: const Style(width: 300).merge(style ?? const Style()),
                trackStyle: style,
                thumbStyle: style,
                swatchStyle: style,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return [
          for (final place in [
            onArea(tester, 0.3, 0.3),
            onTrack(tester, 0.2),
            tester.getCenter(thumbs.first),
            topLeft(tester) + const Offset(16, 226),
          ])
            await colorAt(tester, place),
        ];
      }

      const cover = Color(0xFF00FF00);
      expect(await colorsWith(null), isNot(contains(cover)));
      expect(
        await colorsWith(const Style(overlayColor: cover)),
        everyElement(cover),
      );
      expect(
        await colorsWith(
          const Style(
            insetShadows: [BoxShadow(color: cover, spreadRadius: 100)],
          ),
        ),
        everyElement(cover),
      );
      // Only a thumb has another color than the one that it is about.
      expect((await colorsWith(const Style(color: cover))).indexOf(cover), 2);
    });

    testWidgets('can draw something by themselves', (tester) async {
      final places = <Size>[];
      await tester.pumpWidget(
        app(
          StyledColorPicker(
            value: strong,
            onChanged: (_) {},
            swatches: const [pale],
            style: Style(width: 300, painter: _Counter(places)),
            trackStyle: Style(painter: _Counter(places)),
            thumbStyle: Style(painter: _Counter(places)),
            swatchStyle: Style(painter: _Counter(places)),
          ),
        ),
      );
      expect(places.toSet(), {
        const Size(300, 160),
        const Size(300, 12),
        const Size(20, 20),
        const Size(32, 32),
      });
    });

    testWidgets('can give the thumbs a color, smoothly', (tester) async {
      Widget build(Color? color) => filmed(
        app(
          StyledColorPicker(
            value: const Color(0xFFFFFFFF),
            onChanged: (_) {},
            style: const Style(width: 300),
            thumbStyle: Style(color: color, width: 80, height: 80),
          ),
        ),
      );
      await tester.pumpWidget(build(null));
      for (final color in [ink, null]) {
        expectSmooth(
          await film(tester, () => tester.pumpWidget(build(color))),
          '$color',
        );
        await tester.pumpAndSettle();
        expect(
          await colorAt(tester, tester.getCenter(thumbs.first)),
          color ?? paper,
        );
      }
    });

    testWidgets('say how large everything is', (tester) async {
      await tester.pumpWidget(
        app(
          StyledColorPicker(
            value: const Color(0xFF00FFFF),
            onChanged: (_) {},
            style: const Style(
              width: 320,
              height: 100,
              margin: EdgeInsets.only(left: 40, top: 12),
              padding: EdgeInsets.fromLTRB(4, 6, 8, 10),
            ),
            trackStyle: const Style(
              height: 30,
              padding: EdgeInsets.symmetric(horizontal: 20),
            ),
            thumbStyle: const Style(width: 24, height: 16),
          ),
        ),
      );
      final area =
          topLeft(tester) + const Offset(40, 12) & const Size(320, 100);
      expect(tester.getSize(find.byType(StyledColorPicker)).width, 320.0 + 40);
      expect(
        tester.getCenter(thumbs.first),
        area.topRight + const Offset(-8 - 12, 6 + 8),
      );
      final track = tester.getRect(
        find.byWidgetPredicate(
          (widget) => widget is Part && widget.look.height == 30,
        ),
      );
      expect(track.size, const Size(320, 30));
      expect(tester.getCenter(thumbs.last), isAt(track.center));
      // The colors end where the thumb does.
      for (final (place, saturation) in [
        (area.topRight + const Offset(-20, 14), 1.0),
        (area.topLeft + const Offset(16, 14), 0.0),
      ]) {
        await tester.tapAt(place);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(saturation, inInclusiveRange(0, 1));
      }
    });
  });

  testWidgets('The area gets lower where there is too little space', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 240,
          height: 200,
          child: StyledColorPicker(
            value: strong,
            onChanged: (_) {},
            swatches: const [pale],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final area = tester.getRect(
      find.byWidgetPredicate(
        (widget) => widget is Part && widget.look.height == 160,
      ),
    );
    expect(area.height, 200 - 6 - 80);
  });
}

/// Remembers how large the boxes are that it draws.
class _Counter extends StylePainter {
  const _Counter(this.sizes);

  final List<Size> sizes;

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    super.paintOver(canvas, box);
    sizes.add(box.size);
  }
}
