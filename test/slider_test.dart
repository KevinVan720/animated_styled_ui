import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/pixels.dart';

void main() {
  Rect thumb(WidgetTester tester, [int index = 0]) {
    final tracks = find.byType(TrackLayout);
    // Two thumbs aren't on the track. It only has a place for each of them.
    final track = tester.renderObject<RenderTrack>(
      tester.thumbCount == 1 ? tracks.first : tracks.last,
    );
    final boxes = <Rect>[];
    track.visitChildren((child) {
      final box = child as RenderBox;
      boxes.add(
        (box.parentData! as BoxParentData).offset +
                track.localToGlobal(Offset.zero) &
            box.size,
      );
    });
    // The thumbs come after the box or the fill.
    return boxes[boxes.length - tester.thumbCount + index];
  }

  List<Rect> thumbs(WidgetTester tester) => [
    for (int index = 0; index < tester.thumbCount; index++)
      thumb(tester, index),
  ];

  group('StyledSlider', () {
    Widget volume({
      double first = 0,
      double max = 100,
      int? divisions,
      TextDirection direction = TextDirection.ltr,
    }) => app(
      direction: direction,
      SizedBox(
        width: 300,
        child: Keeper(
          first,
          builder: (value, onChanged) => StyledSlider(
            value: value,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
            semanticLabel: 'Volume',
          ),
        ),
      ),
    );

    for (final direction in TextDirection.values) {
      testWidgets('follows a finger, ${direction.name}', (tester) async {
        await tester.pumpWidget(volume(direction: direction));
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        final box = tester.getRect(find.byType(StyledSlider));
        final start = thumb(tester).center;
        final finger = await tester.startGesture(start);
        await finger.moveBy(Offset(20 * sign, 0));
        await finger.moveBy(Offset(80 * sign, 0));
        await tester.pumpAndSettle();
        final value = tester.kept<double>();
        expect(value, inInclusiveRange(30, 42));
        // The thumb is where the finger is.
        expect(thumb(tester).center.dx, closeTo(start.dx + 100 * sign, 1));
        await finger.moveBy(Offset(1000 * sign, 0));
        await tester.pumpAndSettle();
        expect(tester.kept<double>(), 100);
        expect(box.contains(thumb(tester).center), isTrue);
        await finger.up();
        await tester.pumpAndSettle();
      });
    }

    testWidgets('stays under the finger in every frame', (tester) async {
      await tester.pumpWidget(volume());
      final start = thumb(tester).center;
      final finger = await tester.startGesture(start);
      // At first, it glides to the finger, which has moved a little already.
      for (var i = 0; i < 2; i++) {
        await finger.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expect(thumb(tester).center.dx, lessThan(start.dx + 40));
      }
      await tester.pumpAndSettle();
      for (var x = 40.0; x < 200; x += 15) {
        await finger.moveTo(start + Offset(x, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expect(thumb(tester).center.dx, closeTo(start.dx + x, 0.6));
      }
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('does not jump to a finger that moves on', (tester) async {
      await tester.pumpWidget(volume());
      final start = thumb(tester).center;
      final finger = await tester.startGesture(start + const Offset(100, 0));
      await tester.pump();
      var last = start.dx, largest = 0.0;
      for (var i = 0; i < 40; i++) {
        // The thumb isn't there yet.
        if (i >= 3 && i < 13) await finger.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 16));
        final now = thumb(tester).center.dx;
        largest = max(largest, now - last);
        last = now;
      }
      expect(last, closeTo(start.dx + 200, 1));
      expect(largest, lessThan(50));
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('glides along with a finger that has waited', (tester) async {
      await tester.pumpWidget(volume());
      final start = thumb(tester).center;
      final finger = await tester.startGesture(start + const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(thumb(tester).center.dx, closeTo(start.dx + 100, 1));
      // Only now it is clear that this isn't a tap.
      await finger.moveBy(const Offset(24, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(thumb(tester).center.dx, lessThan(start.dx + 112));
      await tester.pumpAndSettle();
      expect(thumb(tester).center.dx, closeTo(start.dx + 124, 1));
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('gets another padding while a finger moves it', (tester) async {
      Widget build(double padding) => StyledTheme(
        data: StyledThemeData(
          slider: Style(padding: EdgeInsets.symmetric(horizontal: padding)),
        ),
        child: volume(),
      );
      await tester.pumpWidget(build(0));
      final box = tester.getRect(find.byType(StyledSlider));
      final finger = await tester.startGesture(thumb(tester).center);
      await finger.moveBy(const Offset(20, 0));
      await finger.moveBy(const Offset(20, 0));
      await tester.pumpAndSettle();
      await tester.pumpWidget(build(30));
      await tester.pump(const Duration(milliseconds: 16));
      await finger.moveBy(const Offset(50, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pumpAndSettle();
      expect(thumb(tester).center.dx, closeTo(box.left + 100, 1));
      await finger.moveBy(const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(thumb(tester).right, closeTo(box.right - 30, 0.01));
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('moves evenly from step to step', (tester) async {
      await tester.pumpWidget(volume(max: 2, divisions: 2));
      final start = thumb(tester).center;
      await tester.tapAt(tester.getCenter(find.byType(StyledSlider)));
      await tester.pump();
      var last = start.dx, largest = 0.0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = thumb(tester).center.dx;
        largest = max(largest, now - last);
        last = now;
      }
      expect(last - start.dx, closeTo(140, 1));
      expect(largest, lessThan(140 / 4));
    });

    testWidgets('goes to where somebody taps', (tester) async {
      await tester.pumpWidget(volume());
      await tester.tapAt(tester.getCenter(find.byType(StyledSlider)));
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), closeTo(50, 0.5));
    });

    testWidgets('has steps, also for the keyboard', (tester) async {
      await tester.pumpWidget(volume(max: 10, divisions: 5, first: 4));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(tester.kept<double>(), 6);
      await tester.pressKey(LogicalKeyboardKey.end);
      expect(tester.kept<double>(), 10);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(tester.kept<double>(), 10);
      await tester.pressKey(LogicalKeyboardKey.home);
      expect(tester.kept<double>(), 0);
      await tester.tapAt(
        tester.getCenter(find.byType(StyledSlider)) + const Offset(20, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.kept<double>(), 6);
    });

    testWidgets('says its value', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(volume(first: 25));
      expect(
        tester.heard('Volume'),
        isSemantics(
          label: 'Volume',
          isSlider: true,
          value: '25%',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('fits into an IntrinsicWidth', (tester) async {
      await tester.pumpWidget(
        app(
          IntrinsicWidth(
            child: Column(
              children: [
                const SizedBox(width: 260),
                StyledSlider(value: 0.5, onChanged: (_) {}),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(StyledSlider)).width, 260);
    });

    testWidgets('has its thumb on top of all lines', (tester) async {
      for (final isEnabled in [true, false]) {
        await tester.pumpWidget(
          filmed(
            app(
              key: ValueKey(isEnabled),
              SizedBox(
                width: 300,
                child: StyledSlider(
                  value: 0.5,
                  onChanged: isEnabled ? (_) {} : null,
                  style: const Style(
                    height: 12,
                    color: yellow,
                    side: BorderSide(color: ink, width: 3),
                  ),
                  thumbStyle: const Style(width: 30, height: 30, color: red),
                ),
              ),
            ),
          ),
        );
        final middle = tester.getCenter(find.byType(StyledSlider));
        Future<Color> above(double x) =>
            colorAt(tester, middle + Offset(x, -5));
        // All of it fades at once, so the lines don't shine through the thumb.
        Color faded(Color color) => isEnabled
            ? color
            : Color.alphaBlend(color.withValues(alpha: 0.4), paper);
        expect(await above(0), isSameColorAs(faded(red), threshold: 0.01));
        expect(await above(60), isSameColorAs(faded(ink), threshold: 0.01));
      }
    });

    testWidgets('is disabled without a callback', (tester) async {
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 300,
            child: StyledSlider(value: 0.5, onChanged: null),
          ),
        ),
      );
      await tester.tapAt(
        tester.getCenter(find.byType(StyledSlider)) + const Offset(90, 0),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<StyledContainer>(find.byType(StyledContainer))
            .any((box) => box.style.opacity == 0.4),
        isTrue,
      );
    });
  });

  group('StyledRangeSlider', () {
    Widget price({
      double minGap = 0,
      bool isInList = false,
      TextDirection direction = TextDirection.ltr,
    }) => app(
      direction: direction,
      _Listed(
        isInList: isInList,
        child: Keeper(
          const RawRangeValues(20, 60),
          builder: (values, onChanged) => StyledRangeSlider(
            values: values,
            max: 100,
            minGap: minGap,
            onChanged: onChanged,
            startSemanticLabel: 'From',
            endSemanticLabel: 'To',
          ),
        ),
      ),
    );

    testWidgets('has two thumbs', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(price());
      final start = tester.kept<RawRangeValues>();
      await tester.dragFrom(thumb(tester).center, const Offset(-30, 0));
      await tester.pumpAndSettle();
      expect(tester.kept<RawRangeValues>().start, lessThan(start.start));
      expect(tester.kept<RawRangeValues>().end, 60);
      await tester.dragFrom(thumb(tester, 1).center, const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(tester.kept<RawRangeValues>().end, greaterThan(65));
      expect(tester.heard('From'), isSemantics(isSlider: true));
      expect(tester.heard('To'), isSemantics(isSlider: true));
      semantics.dispose();
    });

    for (final direction in TextDirection.values) {
      testWidgets('follows a finger, ${direction.name}', (tester) async {
        await tester.pumpWidget(price(direction: direction));
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        for (final index in [0, 1]) {
          final before = tester.kept<RawRangeValues>();
          final start = thumb(tester, index).center;
          await tester.dragFrom(start, Offset(28 * sign, 0));
          await tester.pumpAndSettle();
          final now = tester.kept<RawRangeValues>();
          expect(
            thumb(tester, index).center.dx,
            closeTo(start.dx + 28 * sign, 1),
          );
          // A thumb can move by 280 pixels.
          expect(now.start - before.start, closeTo(index == 0 ? 10 : 0, 0.5));
          expect(now.end - before.end, closeTo(index == 1 ? 10 : 0, 0.5));
        }
      });
    }

    for (final direction in TextDirection.values) {
      testWidgets('has thumbs that glide on the track, ${direction.name}', (
        tester,
      ) async {
        await tester.pumpWidget(price(direction: direction));
        final circles = find.byWidgetPredicate(
          (widget) => widget is Part && widget.look.shape is CircleBorder,
        );
        void check() {
          for (final index in [0, 1]) {
            expect(
              tester.getCenter(circles.at(index)).dx,
              closeTo(thumb(tester, index).center.dx, 0.5),
            );
          }
        }

        final before = thumb(tester, 1).center.dx;
        await tester.tapAt(
          thumb(tester, 1).center +
              Offset(direction == TextDirection.ltr ? 60 : -60, 0),
        );
        var hasMoved = false;
        for (var time = 0; time < 400; time += 20) {
          await tester.pump(const Duration(milliseconds: 20));
          final way = (thumb(tester, 1).center.dx - before).abs();
          hasMoved |= way > 5 && way < 55;
          check();
        }
        expect(hasMoved, isTrue);
        await tester.pumpAndSettle();
      });
    }

    testWidgets('moves smoothly after a drag that it has interrupted', (
      tester,
    ) async {
      Widget range(double end, {bool isEnabled = true}) => app(
        SizedBox(
          width: 300,
          child: StyledRangeSlider(
            values: RawRangeValues(0, end),
            onChanged: isEnabled ? (_) {} : null,
          ),
        ),
      );
      await tester.pumpWidget(range(0.5));
      final start = thumb(tester, 1).center;
      final finger = await tester.startGesture(start);
      await finger.moveBy(const Offset(20, 0));
      await finger.moveBy(const Offset(20, 0));
      await tester.pumpWidget(range(0.5, isEnabled: false));
      await finger.up();
      await tester.pumpAndSettle();
      for (final end in [0.5, 0.6, 0.7]) {
        await tester.pumpWidget(range(end));
        await tester.pumpAndSettle();
      }
      final before = thumb(tester, 1).center.dx;
      await tester.pumpWidget(range(1));
      await tester.pump(const Duration(milliseconds: 16));
      expect(thumb(tester, 1).center.dx, lessThan(before + 40));
      await tester.pumpAndSettle();
      expect(thumb(tester, 1).center.dx, greaterThan(before + 60));
    });

    testWidgets('answers to a finger before it moves', (tester) async {
      await tester.pumpWidget(price(isInList: true));
      final slider = find.byType(StyledRangeSlider);
      List<double?> scales() => [
        for (final look in tester.looksIn(slider))
          if (look.shape is CircleBorder) look.scale,
      ];
      expect(scales(), [null, null]);
      final thumbs = find.descendant(
        of: slider,
        matching: find.byWidgetPredicate(
          (widget) => widget is Part && widget.look.shape is CircleBorder,
        ),
      );
      final finger = await tester.startGesture(tester.getCenter(thumbs.first));
      await tester.pump(const Duration(milliseconds: 200));
      expect(scales()..sort((a, b) => (a ?? 0).compareTo(b ?? 0)), [null, 1.2]);
      await finger.up();
      await tester.pumpAndSettle();
      expect(scales(), [null, null]);

      // Whoever only scrolls the page doesn't press it any longer.
      final other = await tester.startGesture(tester.getCenter(thumbs.first));
      await tester.pump(const Duration(milliseconds: 200));
      await other.moveBy(const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(scales(), [null, null]);
      await other.up();

      // The same if the device takes the finger for something of its own.
      final last = await tester.startGesture(tester.getCenter(thumbs.first));
      await tester.pump(const Duration(milliseconds: 200));
      expect(scales(), contains(1.2));
      await last.cancel();
      await tester.pumpAndSettle();
      expect(scales(), [null, null]);
    });

    testWidgets('keeps a gap', (tester) async {
      await tester.pumpWidget(price(minGap: 10));
      await tester.dragFrom(thumb(tester).center, const Offset(400, 0));
      await tester.pumpAndSettle();
      final values = tester.kept<RawRangeValues>();
      expect(values.end - values.start, closeTo(10, 0.001));
    });

    testWidgets('has a stop for the keyboard at each thumb', (tester) async {
      await tester.pumpWidget(price());
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(tester.kept<RawRangeValues>().start, greaterThan(20));
      expect(tester.kept<RawRangeValues>().end, 60);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(tester.kept<RawRangeValues>().end, lessThan(60));
    });
  });

  for (final isRange in [false, true]) {
    group(isRange ? 'With a StyledRangeSlider,' : 'With a StyledSlider,', () {
      final slider = find.byType(isRange ? StyledRangeSlider : StyledSlider);

      /// Shows it in a list, and tells everything that the app hears. The last
      /// thumb starts at 0.8.
      Future<List<String>> show(WidgetTester tester) async {
        final heard = <String>[];
        void Function(Object value) hears(String what) => (value) {
          final number = value is RawRangeValues ? value.end : value as double;
          heard.add('$what ${number.toStringAsFixed(1)}');
        };
        final onStart = hears('start');
        final onChange = hears('change');
        final onEnd = hears('end');
        await tester.pumpWidget(
          app(
            _Listed(
              isInList: true,
              child: Keeper(
                true,
                builder: (isEnabled, _) => isRange
                    ? Keeper(
                        const RawRangeValues(0, 0.8),
                        builder: (values, set) => StyledRangeSlider(
                          values: values,
                          onChangeStart: onStart,
                          onChanged: isEnabled
                              ? (values) {
                                  onChange(values);
                                  set(values);
                                }
                              : null,
                          onChangeEnd: onEnd,
                        ),
                      )
                    : Keeper(
                        0.8,
                        builder: (value, set) => StyledSlider(
                          value: value,
                          onChangeStart: onStart,
                          onChanged: isEnabled
                              ? (value) {
                                  onChange(value);
                                  set(value);
                                }
                              : null,
                          onChangeEnd: onEnd,
                        ),
                      ),
              ),
            ),
          ),
        );
        return heard;
      }

      // A thumb has 280 pixels for its way from 0 to 1.
      Offset at(WidgetTester tester, double value) =>
          tester.getRect(slider).centerLeft + Offset(10 + 280 * value, 0);

      for (final direction in TextDirection.values) {
        testWidgets('a thumb stays inside of a thick track, '
            '${direction.name}', (tester) async {
          const padding = EdgeInsets.fromLTRB(20, 6, 20, 2);
          const fill = Style(color: green);
          await tester.pumpWidget(
            app(
              direction: direction,
              StyledTheme(
                data: const StyledThemeData(
                  slider: Style(height: 40, padding: padding),
                  sliderFill: fill,
                  sliderThumb: Style(width: 24, height: 24),
                ),
                child: _Listed(
                  isInList: false,
                  child: isRange
                      ? Keeper(
                          const RawRangeValues(0.2, 0.6),
                          builder: (values, set) =>
                              StyledRangeSlider(values: values, onChanged: set),
                        )
                      : Keeper(
                          0.6,
                          builder: (value, set) =>
                              StyledSlider(value: value, onChanged: set),
                        ),
                ),
              ),
            ),
          );
          final box = tester.getRect(slider);
          final inside = padding.deflateRect(box);
          for (final (x, middle) in const [
            (150.0, 150.0),
            (80.0, 80.0),
            (299.0, 268.0),
            (1.0, 32.0),
          ]) {
            await tester.tapAt(box.centerLeft + Offset(x, 0));
            await tester.pumpAndSettle();
            final middles = [
              for (int i = 0; i < tester.thumbCount; i++)
                thumb(tester, i).center - box.topLeft,
            ];
            expect(
              middles,
              contains(within(distance: 0.01, from: Offset(middle, 22))),
            );
            // The fill goes to the middle of a thumb.
            final start = direction == TextDirection.ltr
                ? inside.left
                : inside.right;
            final ends = [
              if (!isRange) start - box.left,
              for (final middle in middles) middle.dx,
            ]..sort();
            final shown = tester.getRect(
              find.byWidgetPredicate(
                (it) => it is StyledContainer && it.style.color == fill.color,
              ),
            );
            expect(shown.left - box.left, closeTo(ends.first, 0.01));
            expect(shown.right - box.left, closeTo(ends.last, 0.01));
          }
        });
      }

      testWidgets('an app hears about a tap', (tester) async {
        final heard = await show(tester);
        await tester.tapAt(at(tester, 0.6));
        await tester.pumpAndSettle();
        expect(heard, ['start 0.8', 'change 0.6', 'end 0.6']);
      });

      testWidgets('an app hears where a drag ends', (tester) async {
        final heard = await show(tester);
        final finger = await tester.startGesture(at(tester, 0.8));
        await finger.moveTo(at(tester, 0.7));
        await tester.pump();
        // Often, the last move is in the same frame.
        await finger.moveTo(at(tester, 0.5));
        await finger.up();
        await tester.pumpAndSettle();
        expect(heard.first, 'start 0.8');
        expect(heard[heard.length - 2], 'change 0.5');
        expect(heard.last, 'end 0.5');
        expect(heard.where((it) => !it.startsWith('change')), hasLength(2));
      });

      testWidgets('an app hears nothing while somebody scrolls', (
        tester,
      ) async {
        final heard = await show(tester);
        final before = tester.getTopLeft(slider);
        await tester.dragFrom(at(tester, 0.6), const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(slider), isNot(before));
        expect(heard, isEmpty);
      });

      testWidgets('a drag ends if somebody can no longer change it', (
        tester,
      ) async {
        final heard = await show(tester);
        final finger = await tester.startGesture(at(tester, 0.8));
        await finger.moveTo(at(tester, 0.7));
        await tester.pump();
        await finger.moveTo(at(tester, 0.6));
        await tester.pump();
        expect(heard, ['start 0.8', 'change 0.7', 'change 0.6']);
        tester.state<KeeperState<bool>>(find.byType(Keeper<bool>)).set(false);
        await tester.pump();
        expect(heard.last, 'end 0.6');
        await finger.moveTo(at(tester, 0.4));
        await finger.up();
        await tester.pumpAndSettle();
        expect(heard, hasLength(4));
      });

      testWidgets('there are few steps where somebody has to swipe for each', (
        tester,
      ) async {
        await show(tester);
        await tester.pressKey(LogicalKeyboardKey.tab);
        if (isRange) await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.arrowRight);
        final value = isRange
            ? tester.kept<RawRangeValues>().end
            : tester.kept<double>();
        final isPhone = defaultTargetPlatform == TargetPlatform.iOS;
        expect(value, closeTo(isPhone ? 0.85 : 0.81, 0.0001));
      }, variant: TargetPlatformVariant({.iOS, .macOS}));

      testWidgets('there can be only one value', (tester) async {
        // Such as in a player whose song isn't there yet.
        final told = <Object>[];
        await tester.pumpWidget(
          app(
            SizedBox(
              width: 300,
              child: isRange
                  ? StyledRangeSlider(
                      values: const RawRangeValues(0, 0),
                      max: 0,
                      onChanged: told.add,
                    )
                  : StyledSlider(value: 0, max: 0, onChanged: told.add),
            ),
          ),
        );
        final slider = tester.getRect(
          find.byType(isRange ? StyledRangeSlider : StyledSlider),
        );
        for (final thumb in thumbs(tester)) {
          expect(thumb.left, closeTo(slider.left, 0.01));
        }
        await tester.tapAt(slider.center);
        await tester.dragFrom(slider.center, const Offset(80, 0));
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.arrowRight);
        await tester.pressKey(LogicalKeyboardKey.end);
        await tester.pumpAndSettle();
        const only = RawRangeValues(0, 0);
        expect(told, everyElement(isRange ? only : 0.0));
        for (final thumb in thumbs(tester)) {
          expect(thumb.left, closeTo(slider.left, 0.01));
        }
      });

      testWidgets('there is a message if a value is out of its limits', (
        tester,
      ) async {
        await tester.pumpWidget(
          app(
            isRange
                ? StyledRangeSlider(
                    values: const RawRangeValues(0, 5),
                    onChanged: (_) {},
                  )
                : StyledSlider(value: 5, onChanged: (_) {}),
          ),
        );
        final error = tester.takeException() as AssertionError;
        expect(
          error.message,
          isRange
              // A browser writes numbers in another way.
              ? 'The values of this StyledRangeSlider are ${0.0} and ${5.0}, '
                    'but they have to be from ${0.0} to ${1.0}.'
              : 'The value of this StyledSlider is ${5.0}, but it has to be '
                    'from ${0.0} to ${1.0}.',
        );
      });
    });
  }

  group('Somebody sees how far it is,', () {
    for (final wantsContrast in [false, true]) {
      testWidgets(wantsContrast ? 'with strong contrasts' : 'with any color', (
        tester,
      ) async {
        if (wantsContrast) tester.wantContrast();
        for (final isDark in [false, true]) {
          for (final (accent, ownColor) in [
            for (final color in [null, blue, green, red, yellow, ink, paper])
              (color, null),
            // This is what the rest of the track usually looks like.
            (ink, const Color(0xFFCCCCCC)),
            (paper, const Color(0xFF414143)),
          ]) {
            final fillStyle = Style(color: ownColor);
            for (final child in <Widget>[
              StyledProgressBar(value: 0.3, fillStyle: fillStyle),
              StyledSlider(value: 0.3, onChanged: (_) {}, fillStyle: fillStyle),
              StyledRangeSlider(
                values: const RawRangeValues(0.3, 0.6),
                onChanged: (_) {},
                fillStyle: fillStyle,
              ),
            ]) {
              final theme = StyledThemeData(accentColor: accent);
              await tester.pumpWidget(app(isDark: isDark, theme: theme, child));
              final page = isDark ? const Color(0xFF121214) : paper;
              // What is behind everything that is on it, from the back.
              final [track, fill, ...] = [
                for (final box in tester.widgetList<StyledContainer>(
                  find.descendant(
                    of: find.byWidget(child),
                    matching: find.byType(StyledContainer),
                  ),
                ))
                  if (box.style.color case final color?)
                    Color.alphaBlend(color, page),
              ];
              expect(
                contrast(fill, track),
                greaterThan(wantsContrast ? 3 : 1.3),
                reason: '$child with $accent and $ownColor, dark: $isDark',
              );
            }
          }
        }
      });
    }
  });

  testWidgets('They have a width where nothing gives them one', (tester) async {
    for (final child in [
      const StyledProgressBar(value: 0.3),
      StyledSlider(value: 0.3, onChanged: (_) {}),
      StyledRangeSlider(
        values: const RawRangeValues(0.3, 0.6),
        onChanged: (_) {},
      ),
    ]) {
      await tester.pumpWidget(app(Row(children: [child])));
      expect(tester.getSize(find.byWidget(child)).width, 144);
      await tester.pumpWidget(app(Row(children: [Expanded(child: child)])));
      expect(tester.getSize(find.byWidget(child)).width, 800);
    }
  });

  group('StyledProgressBar', () {
    testWidgets('shows and says how much is done', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 200,
            child: StyledProgressBar(value: 0.25, semanticLabel: 'Upload'),
          ),
        ),
      );
      expect(tester.heard('Upload'), isSemantics(value: '25'));
      semantics.dispose();
    });

    testWidgets('moves while nobody knows how much is done', (tester) async {
      await tester.pumpWidget(
        app(const SizedBox(width: 200, child: StyledProgressBar(value: null))),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(
        app(const SizedBox(width: 200, child: StyledProgressBar(value: 1))),
      );
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('only gets paler if somebody wants less motion', (
      tester,
    ) async {
      tester
        ..wantLessMotion()
        ..resize(const Size(200, 40));
      await tester.pumpWidget(
        pictured(
          app(
            const StyledProgressBar(
              value: null,
              style: Style(
                height: 40,
                color: yellow,
                shape: RoundedRectangleBorder(),
              ),
              fillStyle: Style(color: blue, shape: RoundedRectangleBorder()),
            ),
          ),
        ),
      );
      final seen = <int>{};
      for (var frame = 0; frame < 24; frame++) {
        final bar = await picture(tester);
        final row = {
          for (var x = 0; x < bar.width; x++)
            bar.data[(20 * bar.width + x) * 4 + 2],
        };
        expect(row, hasLength(1), reason: 'It is the same everywhere');
        seen.add(row.single);
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(seen.length, greaterThan(10));
    });

    for (final direction in TextDirection.values) {
      testWidgets('then goes through its track, ${direction.name}', (
        tester,
      ) async {
        tester.resize(const Size(200, 40));
        await tester.pumpWidget(
          pictured(
            app(
              direction: direction,
              const StyledProgressBar(
                value: null,
                style: Style(
                  height: 40,
                  color: yellow,
                  shape: RoundedRectangleBorder(),
                ),
                fillStyle: Style(color: blue, shape: RoundedRectangleBorder()),
              ),
            ),
          ),
        );
        // Where it is in one row, if it can be seen.
        (int, int)? fill(Pixels bar, int row) {
          final columns = [
            for (var x = 0; x < bar.width; x++)
              // The other color has hardly any blue.
              if (bar.data[(row * bar.width + x) * 4 + 2] > 128) x,
          ];
          return columns.isEmpty ? null : (columns.first, columns.last);
        }

        final middles = <double>[];
        for (var frame = 0; frame < 24; frame++) {
          final bar = await picture(tester);
          final places = {
            for (final row in const [1, 20, 38]) fill(bar, row),
          };
          // It fills the whole height of its track.
          expect(places, hasLength(1));
          if (places.single case (final left, final right)) {
            middles.add((left + right) / 2);
          }
          await tester.pump(const Duration(milliseconds: 50));
        }
        final way = direction == TextDirection.ltr
            ? middles
            : middles.reversed.toList();
        expect(way.first, lessThan(20));
        expect(way.last, greaterThan(180));
        expect(way, orderedEquals([...way]..sort()));
      });
    }
  });
}

extension on WidgetTester {
  int get thumbCount => any(find.byType(StyledRangeSlider)) ? 2 : 1;
}

/// Something that is 300 pixels wide, maybe in a list that can scroll.
class _Listed extends StatelessWidget {
  const _Listed({required this.isInList, required this.child});

  final bool isInList;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final box = SizedBox(width: 300, child: child);
    return isInList
        ? ListView(
            children: [
              const SizedBox(height: 200),
              Center(child: box),
              const SizedBox(height: 900),
            ],
          )
        : box;
  }
}
