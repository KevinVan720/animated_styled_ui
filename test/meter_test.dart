import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

/// Builds a meter or a gauge.
typedef Build = Widget Function(
  double value, {
  double min,
  double max,
  double? low,
  double? high,
  double? optimum,
  String? labelText,
  RawChartValueFormat? valueFormat,
  Style? style,
  Style? fillStyle,
  Style? labelStyle,
  String? semanticLabel,
  String? semanticValue,
});

Widget meter(
  double value, {
  double min = 0,
  double max = 100,
  double? low,
  double? high,
  double? optimum,
  String? labelText = 'Storage',
  RawChartValueFormat? valueFormat,
  Style? style,
  Style? fillStyle,
  Style? labelStyle,
  String? semanticLabel,
  String? semanticValue,
}) => SizedBox(
  width: 200,
  child: StyledMeter(
    value: value,
    min: min,
    max: max,
    low: low,
    high: high,
    optimum: optimum,
    labelText: labelText,
    valueFormat: valueFormat,
    style: style,
    fillStyle: fillStyle,
    labelStyle: labelStyle,
    semanticLabel: semanticLabel,
    semanticValue: semanticValue,
  ),
);

Widget gauge(
  double value, {
  double min = 0,
  double max = 100,
  double? low,
  double? high,
  double? optimum,
  String? labelText = 'Storage',
  RawChartValueFormat? valueFormat,
  double? size,
  Style? style,
  Style? fillStyle,
  Style? labelStyle,
  String? semanticLabel,
  String? semanticValue,
}) => StyledGauge(
  value: value,
  min: min,
  max: max,
  low: low,
  high: high,
  optimum: optimum,
  labelText: labelText,
  valueFormat: valueFormat,
  size: size,
  style: style,
  fillStyle: fillStyle,
  labelStyle: labelStyle,
  semanticLabel: semanticLabel,
  semanticValue: semanticValue,
);

/// What the filled part looks like.
Style fillOf(WidgetTester tester) => tester.any(find.byType(StyledMeter))
    ? tester
          .widget<StyledContainer>(
            find.descendant(
              of: find.byType(TrackLayout),
              matching: find.byType(StyledContainer),
            ),
          )
          .style
    // The dial and the ring come first.
    : tester.lookIn(find.byType(StyledGauge), 2);

Color? fillColor(WidgetTester tester) {
  final Style(:color, :side) = fillOf(tester);
  return tester.any(find.byType(StyledMeter)) ? color : side?.color;
}

/// The middle of the ring's line, this [fraction] of its way from the start.
Offset onRing(WidgetTester tester, double fraction) {
  final box = tester.getRect(find.byType(StyledGauge));
  final angle = (0.75 * fraction - 0.375) * 2 * pi;
  return box.center + Offset(sin(angle), -cos(angle)) * (box.width / 2 - 5);
}

void main() {
  for (final MapEntry(key: name, value: build) in <String, Build>{
    'StyledMeter': meter,
    'StyledGauge': gauge,
  }.entries) {
    group(name, () {
      testWidgets('writes how many percent it is', (tester) async {
        await tester.pumpWidget(app(build(15, min: 10, max: 20)));
        expect(find.text('50%'), findsOne);
        expect(find.text('Storage'), findsOne);
      });

      testWidgets('writes the value in the way of the app', (tester) async {
        await tester.pumpWidget(
          app(build(72, valueFormat: const RawChartValueFormat(suffix: ' GB'))),
        );
        expect(find.text('72 GB'), findsOne);
        await tester.pumpWidget(
          app(
            build(
              7.5,
              valueFormat: RawChartValueFormat.custom(
                (value, figure, _) => value < 10 ? 'only $figure' : figure,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('only 7.5'), findsOne);
        expect(find.text('72 GB'), findsNothing);
      });

      testWidgets('is full with too much, and says how much', (tester) async {
        await tester.pumpWidget(
          app(
            build(130, valueFormat: const RawChartValueFormat(suffix: ' GB')),
          ),
        );
        expect(find.text('130 GB'), findsOne);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(app(build(-10)));
        await tester.pumpAndSettle();
        expect(find.text('-10%'), findsOne);
        expect(tester.takeException(), isNull);
      });

      testWidgets('is heard once, with its value', (tester) async {
        await tester.pumpWidget(
          app(build(72, valueFormat: const RawChartValueFormat(suffix: ' GB'))),
        );
        expect(
          tester.heard('Storage'),
          isSemantics(label: 'Storage', value: '72 GB', isFocusable: false),
        );
        expect(find.semantics.byLabel('72 GB'), findsNothing);
        expect(find.semantics.byValue('72 GB'), findsOne);
        await tester.pumpWidget(app(build(80)));
        expect(
          tester.heard('Storage'),
          isSemantics(label: 'Storage', value: '80%'),
        );
      });

      testWidgets('can have other words for a screen reader', (tester) async {
        await tester.pumpWidget(
          app(
            build(
              72,
              semanticLabel: 'Space on this phone',
              semanticValue: '72 of 100 gigabytes',
            ),
          ),
        );
        expect(find.text('72%'), findsOne);
        expect(
          tester.heard('Space on this phone'),
          isSemantics(
            label: 'Space on this phone',
            value: '72 of 100 gigabytes',
          ),
        );
        expect(find.semantics.byLabel('Storage'), findsNothing);
      });

      testWidgets('does not take the focus', (tester) async {
        await tester.pumpWidget(app(build(50)));
        await tester.pressKey(LogicalKeyboardKey.tab);
        final focus = FocusManager.instance.primaryFocus!.context;
        expect(
          focus?.findAncestorWidgetOfExactType<StyledMeter>() ??
              focus?.findAncestorWidgetOfExactType<StyledGauge>(),
          isNull,
        );
      });

      testWidgets('is in the color of the accent without limits', (
        tester,
      ) async {
        await tester.pumpWidget(app(build(99)));
        expect(fillColor(tester), ink);
        await tester.pumpWidget(
          app(theme: const StyledThemeData(accentColor: blue), build(99)),
        );
        expect(fillColor(tester), blue);
      });

      testWidgets('says with its color whether it is good', (tester) async {
        final warning = BaseLook.of(
          await tester.contextIn(app(const SizedBox(key: ValueKey('place')))),
        ).toneColor(StyledTone.warning);
        final error = BaseLook.of(
          tester.element(find.byKey(const ValueKey('place'))),
        ).error;
        Future<Color?> at(
          double value, {
          double? low = 30,
          double? high = 80,
          double? optimum,
        }) async {
          await tester.pumpWidget(
            app(build(value, low: low, high: high, optimum: optimum)),
          );
          return fillColor(tester);
        }

        // The middle is the best.
        expect(await at(50), green);
        expect(await at(20), warning);
        expect(await at(90), warning);
        // More is better.
        expect(await at(90, optimum: 100), green);
        expect(await at(50, optimum: 100), warning);
        expect(await at(20, optimum: 100), error);
        // Less is better.
        expect(await at(20, optimum: 0), green);
        expect(await at(50, optimum: 0), warning);
        expect(await at(90, optimum: 0), error);
        // There is only one limit.
        expect(await at(50, low: null, optimum: 0), green);
        expect(await at(90, low: null, optimum: 0), warning);
      });

      testWidgets('takes its colors from the theme', (tester) async {
        await tester.pumpWidget(
          app(
            theme: const StyledThemeData(successColor: blue, errorColor: red),
            build(10, low: 30, high: 80, optimum: 0),
          ),
        );
        expect(fillColor(tester), blue);
        await tester.pumpWidget(
          app(
            theme: const StyledThemeData(successColor: blue, errorColor: red),
            build(90, low: 30, high: 80, optimum: 0),
          ),
        );
        expect(fillColor(tester), red);
      });

      testWidgets(
        'can always have the same color, or another one if it is bad',
        (tester) async {
          Widget at(double value, Style style) => app(
            build(value, low: 30, high: 80, optimum: 0, fillStyle: style),
          );
          Color? color() {
            final fill = fillOf(tester);
            return fill.color ?? fill.side?.color;
          }

          await tester.pumpWidget(at(90, const Style(color: blue)));
          expect(color(), blue);
          const style = Style(
            color: blue,
            error: Style(color: yellow),
          );
          await tester.pumpWidget(at(50, style));
          expect(color(), blue);
          await tester.pumpWidget(at(90, style));
          expect(color(), yellow);
        },
      );

      testWidgets('moves smoothly to a new value', (tester) async {
        final value = ValueNotifier(10.0);
        addTearDown(value.dispose);
        await showFilmed(
          tester,
          ValueListenableBuilder(
            valueListenable: value,
            builder: (context, value, _) => build(value, high: 80),
          ),
        );
        expectSmooth(await film(tester, () async => value.value = 95), 'more');
        await tester.pumpAndSettle();
        expect(find.text('95%'), findsOne);
        expect(find.text('10%'), findsNothing);
        expectSmooth(
          await film(
            tester,
            () async => value.value = 5,
            // It changes its mind.
            next: () async => value.value = 60,
          ),
          'less, and then more',
        );
        await tester.pumpAndSettle();
      });

      testWidgets('gets, changes and loses its label smoothly', (tester) async {
        final label = ValueNotifier<String?>(null);
        addTearDown(label.dispose);
        await showFilmed(
          tester,
          ValueListenableBuilder(
            valueListenable: label,
            builder: (context, label, _) => build(50, labelText: label),
          ),
        );
        for (final text in ['Storage', 'Used storage', null]) {
          final before = label.value;
          expectSmooth(
            await film(tester, () async => label.value = text),
            '$text',
          );
          await tester.pumpAndSettle();
          if (before != null) expect(find.text(before), findsNothing);
          if (text != null) expect(find.text(text), findsOne);
        }
      });

      testWidgets('has a style for its texts', (tester) async {
        await tester.pumpWidget(
          app(
            build(
              50,
              labelStyle: const Style(
                textStyle: TextStyle(color: blue, fontSize: 11),
              ),
            ),
          ),
        );
        expect(tester.textStyleOf('Storage').color, blue);
        expect(tester.textStyleOf('Storage').fontSize, 11);
      });
    });
  }

  group('StyledMeter', () {
    testWidgets('keeps its label at the start while it changes', (
      tester,
    ) async {
      final label = ValueNotifier('Space');
      addTearDown(label.dispose);
      await showFilmed(
        tester,
        ValueListenableBuilder(
          valueListenable: label,
          builder: (context, label, _) => meter(50, labelText: label),
        ),
      );
      const text = 'Used space';
      await expectToFade(tester, find.text(text), long: true, () async {
        label.value = text;
      });
    });

    testWidgets('has only a bar without a label', (tester) async {
      await tester.pumpWidget(app(meter(50, labelText: null)));
      expect(find.byType(Text), findsNothing);
      expect(tester.getSize(find.byType(StyledMeter)), const Size(200, 6));
    });

    for (final direction in TextDirection.values) {
      testWidgets('fills from the start, ${direction.name}', (tester) async {
        await tester.pumpWidget(app(direction: direction, meter(25)));
        final box = tester.getRect(find.byType(StyledMeter));
        final fill = tester.getRect(
          find.descendant(
            of: find.byType(TrackLayout),
            matching: find.byType(StyledContainer),
          ),
        );
        expect(fill.width, closeTo(50, 0.01));
        final name = tester.getRect(find.text('Storage'));
        final value = tester.getRect(find.text('25%'));
        if (direction == TextDirection.ltr) {
          expect(fill.left, box.left);
          expect(name.left, box.left);
          expect(value.right, closeTo(box.right, 0.01));
        } else {
          expect(fill.right, box.right);
          expect(name.right, box.right);
          expect(value.left, closeTo(box.left, 0.01));
        }
        expect(name.bottom, lessThan(fill.top));
      });
    }
  });

  group('StyledGauge', () {
    Future<void> show(WidgetTester tester, Widget child) =>
        tester.pumpWidget(filmed(app(child)));

    for (final direction in TextDirection.values) {
      testWidgets('fills from the start, ${direction.name}', (tester) async {
        Offset at(double fraction) {
          final place = onRing(tester, fraction);
          return direction == TextDirection.ltr
              ? place
              : Offset(800 - place.dx, place.dy);
        }

        await tester.pumpWidget(filmed(app(direction: direction, gauge(40))));
        final empty = await colorAt(tester, at(1));
        expect(empty, isNot(anyOf(ink, paper)));
        expect(await colorAt(tester, at(0)), ink);
        expect(await colorAt(tester, at(0.38)), ink);
        expect(await colorAt(tester, at(0.44)), empty);
        // The ring is open at the bottom.
        final box = tester.getRect(find.byType(StyledGauge));
        expect(
          await colorAt(tester, box.bottomCenter - const Offset(0, 5)),
          paper,
        );
      });
    }

    testWidgets('has no dot if it is empty', (tester) async {
      await show(tester, gauge(100));
      expect(await colorAt(tester, onRing(tester, 1)), ink);
      await show(tester, gauge(0));
      await tester.pumpAndSettle();
      final empty = await colorAt(tester, onRing(tester, 0.5));
      expect(await colorAt(tester, onRing(tester, 0)), empty);
      expect(await colorAt(tester, onRing(tester, 0.01)), empty);
    });

    testWidgets('has a size, and everything in it fits', (tester) async {
      await show(tester, gauge(50));
      final box = find.byType(StyledGauge), number = find.text('50%');
      expect(tester.getSize(box), const Size(160, 160));
      expect(tester.textStyleOf('50%').fontSize, 32);
      final line = tester.lookIn(box, 1).side!.width;
      await show(tester, gauge(50, size: 80));
      await tester.pumpAndSettle();
      expect(tester.getSize(box), const Size(80, 80));
      expect(tester.textStyleOf('50%').fontSize, 16);
      expect(tester.lookIn(box, 1).side!.width, line / 2);
      expect(tester.lookIn(box, 2).side!.width, line / 2);
      expect(
        tester.getRect(box).deflate(8).contains(tester.getCenter(number)),
        isTrue,
      );
      // A style of its own is even more important.
      await show(
        tester,
        gauge(50, size: 80, style: const Style(width: 120, height: 120)),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(box), const Size(120, 120));
    });

    testWidgets('keeps a line with another width, and its round ends', (
      tester,
    ) async {
      await show(
        tester,
        gauge(
          50,
          style: const Style(side: BorderSide(color: red, width: 20)),
        ),
      );
      final box = find.byType(StyledGauge);
      for (final index in [1, 2]) {
        final side = tester.lookIn(box, index).side! as DynamicBorderSide;
        expect(side.width, 20);
        expect(side.strokeCap, StrokeCap.round);
      }
      expect(tester.lookIn(box, 1).side!.color, red);
    });

    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets('keeps its texts in the ring, $scale', (tester) async {
        await tester.pumpWidget(
          app(
            textScale: scale,
            gauge(
              72,
              valueFormat: const RawChartValueFormat(suffix: ' gigabytes'),
              labelText: 'Used of the space on this phone',
            ),
          ),
        );
        final box = tester.getRect(find.byType(StyledGauge));
        for (final text in [
          '72 gigabytes',
          'Used of the space on this phone',
        ]) {
          final paragraph = find.descendant(
            of: find.text(text),
            matching: find.byType(RichText),
          );
          final Rect(:topLeft, :topRight, :bottomLeft, :bottomRight) = tester
              .getRect(paragraph);
          for (final corner in [topLeft, topRight, bottomLeft, bottomRight]) {
            expect((corner - box.center).distance, lessThan(71), reason: text);
          }
        }
      });
    }

    testWidgets('changes its label smoothly, also without enough space', (
      tester,
    ) async {
      final label = ValueNotifier('Air');
      addTearDown(label.dispose);
      await showFilmed(
        tester,
        ValueListenableBuilder(
          valueListenable: label,
          builder: (context, label, _) => gauge(50, size: 90, labelText: label),
        ),
      );
      for (final text in ['Temperature', 'Air', 'Temperature of the air']) {
        expectSmooth(await film(tester, () async => label.value = text), text);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('stays a circle in any box', (tester) async {
      for (final (space, size) in const [
        (Size(300, 200), 160.0),
        (Size(300, 100), 100.0),
        (Size(80, 400), 80.0),
      ]) {
        await tester.pumpWidget(
          app(SizedBox.fromSize(size: space, child: gauge(50))),
        );
        await tester.pumpAndSettle();
        final box = tester.getRect(find.byType(StyledGauge));
        expect(box.size, space);
        final ring = find
            .descendant(
              of: find.byType(StyledGauge),
              matching: find.byType(AspectRatio),
            )
            .first;
        expect(tester.getSize(ring), Size.square(size));
        expect(tester.getCenter(ring), box.center);
      }
    });
  });
}

extension on WidgetTester {
  /// Shows something, and finds the place with the key "place" in it.
  Future<BuildContext> contextIn(Widget page) async {
    await pumpWidget(page);
    return element(find.byKey(const ValueKey('place')));
  }
}
