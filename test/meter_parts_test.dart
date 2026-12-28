@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawPartsMeterBar;

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/pixels.dart';

/// A meter with several parts, such as the storage of a phone.
void main() {
  setUpAll(loadFonts);

  final bar = find.byType(RawPartsMeterBar);

  /// Shows a meter whose bar is 300 pixels wide.
  Future<void> show(
    WidgetTester tester,
    List<RawMeterPart> parts, {
    double? total = 100,
    String? freeLabel,
    bool legend = true,
    ValueChanged<int?>? onActivePartChanged,
    String? labelText,
    String? valueText,
    Style? style = const Style(color: paper),
    Style? fillStyle = const Style(shape: RoundedRectangleBorder()),
    Style? labelStyle,
    StyledThemeData? theme,
    bool isDark = false,
    TextDirection direction = TextDirection.ltr,
    double width = 300,
    double textScale = 1,
    bool settles = true,
  }) async {
    tester.resize(const Size(420, 420));
    await tester.pumpWidget(
      filmed(
        pictured(
          app(
            theme: theme,
            isDark: isDark,
            direction: direction,
            textScale: textScale,
            fontFamily: 'Roboto',
            SizedBox(
              width: width,
              child: StyledMeter.parts(
                parts,
                total: total,
                freeLabel: freeLabel,
                legend: legend,
                onActivePartChanged: onActivePartChanged,
                labelText: labelText,
                valueText: valueText,
                valueFormat: const RawChartValueFormat(suffix: ' GB'),
                style: style,
                fillStyle: fillStyle,
                labelStyle: labelStyle,
                semanticLabel: 'Storage',
              ),
            ),
          ),
        ),
      ),
    );
    if (settles) await tester.pumpAndSettle();
  }

  /// The colors in the middle of the bar, each with where it is there. A single
  /// pixel is only an edge.
  Future<List<({Color color, int start, int width})>> partsIn(
    WidgetTester tester,
  ) async {
    final pixels = await exactPicture(tester);
    final Rect(:left, :right, :center) = tester.getRect(bar);
    final found = <({Color color, int start, int width})>[];
    for (var x = left.round(); x < right.round(); x++) {
      final color = pixels.at(Offset(x + 0.5, center.dy));
      if (found.lastOrNull case (:final start, :final width, color: final last)
          when last == color) {
        found.last = (color: color, start: start, width: width + 1);
      } else {
        found.add((color: color, start: x - left.round(), width: 1));
      }
    }
    return found.where((it) => it.width > 1).toList();
  }

  const colored = [
    RawMeterPart('Photos', 50, color: blue),
    RawMeterPart('Videos', 30, color: red),
    RawMeterPart('Music', 10, color: green),
  ];

  for (final direction in TextDirection.values) {
    testWidgets('Each part is as wide as its share, ${direction.name}', (
      tester,
    ) async {
      await show(tester, colored, direction: direction);
      final parts = await partsIn(tester);
      final isRtl = direction == TextDirection.rtl;
      final [photos, gap, videos, _, music, _] = isRtl
          ? parts.reversed.toList()
          : parts;
      expect([photos.color, videos.color, music.color], [blue, red, green]);
      expect(photos.width, closeTo(148, 1));
      expect(videos.width, closeTo(88, 1));
      expect(music.width, closeTo(28, 1));
      // There is a little space between them, and what is left at the end.
      expect(gap.width, 2);
      expect(gap.color, paper);
      expect(photos.start, closeTo(isRtl ? 300 - 148 : 0, 1));
    });
  }

  testWidgets('Everybody can see a very small one', (tester) async {
    await show(tester, const [
      RawMeterPart('Photos', 99.9, color: blue),
      RawMeterPart('Mail', 0.1, color: red),
    ]);
    final [photos, _, mail] = await partsIn(tester);
    expect(mail.color, red);
    expect(mail.width, inInclusiveRange(4, 6));
    expect(photos.width, greaterThan(290));

    // Also if there is more of everything than fits.
    await show(tester, const [
      RawMeterPart('Photos', 300, color: blue),
      RawMeterPart('Mail', 100, color: red),
    ]);
    final all = await partsIn(tester);
    expect([for (final it in all) it.color], [blue, paper, red]);
    expect(all.last.start + all.last.width, closeTo(300, 1));
  });

  for (final direction in TextDirection.values) {
    testWidgets('A pointer finds a very small one, ${direction.name}', (
      tester,
    ) async {
      final picked = <int?>[];
      await show(
        tester,
        const [
          RawMeterPart('Photos', 60, color: blue),
          RawMeterPart('Mail', 0.1, color: red),
          RawMeterPart('Notes', 0.1, color: yellow),
          RawMeterPart('Music', 20, color: green),
        ],
        freeLabel: 'Free',
        direction: direction,
        onActivePartChanged: picked.add,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      final box = tester.getRect(bar);
      final parts = await partsIn(tester);
      for (final (i, color) in [blue, red, yellow, green].indexed) {
        final part = parts.singleWhere((it) => it.color == color);
        await mouse.moveTo(
          box.centerLeft + Offset(part.start + part.width / 2, 0),
        );
        expect(picked.last, i);
        await tester.pumpAndSettle();
      }
      final isRtl = direction == TextDirection.rtl;
      await mouse.moveTo(Offset(isRtl ? box.left + 2 : box.right - 2, box.top));
      expect(picked.last, 4);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('Without a total, they fill the bar', (tester) async {
    await show(tester, colored, total: null);
    final parts = await partsIn(tester);
    expect(parts.last.color, green);
    expect(parts.last.start + parts.last.width, closeTo(300, 1));
  });

  for (final isDark in [false, true]) {
    testWidgets('Each one has a color of its own, isDark: $isDark', (
      tester,
    ) async {
      await show(
        tester,
        [for (var i = 0; i < 6; i++) RawMeterPart('$i', 15)],
        total: null,
        style: null,
        isDark: isDark,
      );
      final colors = [
        for (final (:color, start: _, :width) in await partsIn(tester))
          if (width > 20) color,
      ];
      expect(colors, hasLength(6));
      expect(colors.toSet(), hasLength(6));
    });
  }

  testWidgets('Its name says how much there is, and so do its parts', (
    tester,
  ) async {
    await show(
      tester,
      colored,
      total: 128,
      labelText: 'Storage',
      freeLabel: 'Free',
    );
    expect(find.text('Storage'), findsOne);
    expect(find.text('90 GB'), findsOne);
    for (final (name, value) in [
      ('Photos', '50 GB'),
      ('Videos', '30 GB'),
      ('Music', '10 GB'),
      ('Free', '38 GB'),
    ]) {
      final label = tester.getRect(find.text(name));
      expect(label.top, greaterThan(tester.getRect(bar).bottom));
      expect(tester.getRect(find.text(value)).left, greaterThan(label.right));
    }
    await show(tester, colored, labelText: 'Storage', valueText: 'Almost full');
    expect(find.text('Almost full'), findsOne);
    expect(find.text('90 GB'), findsNothing);
    expect(find.text('Free'), findsNothing);
  });

  testWidgets('The others are paler while somebody points at one', (
    tester,
  ) async {
    final picked = <int?>[];
    await show(tester, colored, onActivePartChanged: picked.add);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    final box = tester.getRect(bar);
    final change = await film(
      tester,
      () => mouse.moveTo(box.centerLeft + const Offset(180, 0)),
    );
    expectSmooth(change, 'The others fade');
    await tester.pumpAndSettle();
    expect(picked, [1]);
    Future<List<Color>> colors() async => [
      for (final (:color, start: _, :width) in await partsIn(tester))
        if (width > 20 && color != paper) color,
    ];
    final [photos, videos, music] = await colors();
    expect(contrast(videos, red), lessThan(1.2));
    expect(contrast(photos, paper), lessThan(contrast(blue, paper) / 2));
    expect(contrast(music, paper), lessThan(contrast(green, paper) / 2));
    // Its name does the same.
    await mouse.moveTo(tester.getCenter(find.text('Music')));
    await tester.pumpAndSettle();
    expect(picked, [1, 2]);
    expect(contrast((await colors()).last, green), lessThan(1.2));
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(picked, [1, 2, null]);
    expect(await colors(), [blue, red, green]);
  });

  testWidgets('Without the names, the first line shows that part', (
    tester,
  ) async {
    await show(tester, colored, legend: false, labelText: 'Storage');
    expect(find.text('Photos'), findsNothing);
    final size = tester.getSize(find.byType(StyledMeter));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(find.text('Photos'), findsOne);
    expect(find.text('50 GB'), findsOne);
    final change = await film(
      tester,
      () => tester.sendKeyEvent(LogicalKeyboardKey.arrowRight),
    );
    expectSmooth(change, 'The next one');
    await tester.pumpAndSettle();
    expect(find.text('Videos'), findsOne);
    expect(find.text('30 GB'), findsOne);
    expect(tester.getSize(find.byType(StyledMeter)), size);
  });

  testWidgets('If the app says all of that itself, there is only the bar', (
    tester,
  ) async {
    final meter = find.byType(StyledMeter);
    await show(tester, colored, legend: false, valueText: '');
    expect(find.byType(Text), findsNothing);
    final size = tester.getSize(meter);
    expect(size.height, lessThan(14));
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(find.byType(Text), findsNothing);
    expect(tester.getSize(meter), size);
    // With a name, the line is there.
    FocusManager.instance.primaryFocus!.unfocus();
    await show(
      tester,
      colored,
      legend: false,
      labelText: 'Storage',
      valueText: '',
    );
    expect(find.text('Storage'), findsOne);
  });

  testWidgets('It moves smoothly to new numbers', (tester) async {
    await show(tester, colored);
    await show(tester, const [
      RawMeterPart('Photos', 20, color: blue),
      RawMeterPart('Mail', 40, color: yellow),
      RawMeterPart('Music', 30, color: green),
    ], settles: false);
    final widths = <Color, List<int>>{};
    for (var frame = 0; frame < 50; frame++) {
      for (final (:color, start: _, :width) in await partsIn(tester)) {
        if (color != paper) (widths[color] ??= []).add(width);
      }
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    for (final (color, first, last) in [
      (blue, 148, 58),
      (green, 28, 88),
      // A new one grows from nothing.
      (yellow, 0, 118),
    ]) {
      final all = widths[color]!;
      expect(all.first, closeTo(first, 12), reason: '$color');
      expect(all.last, closeTo(last, 2), reason: '$color');
      for (var i = 1; i < all.length; i++) {
        expect((all[i] - all[i - 1]).abs(), lessThan(30), reason: '$color');
      }
    }
  });

  group('It gets higher or lower smoothly with', () {
    const one = [RawMeterPart('Photos', 50, color: blue)];
    const many = [
      ...colored,
      RawMeterPart('Mail', 5, color: yellow),
      RawMeterPart('Notes', 5, color: ink),
    ];
    for (final (name, before, after) in const [
      ('another line of names', one, many),
      ('a line less', many, one),
      ('its first name', <RawMeterPart>[], one),
      ('no name any more', one, <RawMeterPart>[]),
    ]) {
      testWidgets(name, (tester) async {
        double height() => tester.getSize(find.byType(StyledMeter)).height;
        await show(tester, before);
        final heights = [height()];
        await show(tester, after, settles: false);
        for (var frame = 0; frame < 40; frame++) {
          heights.add(height());
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();
        final way = (height() - heights.first).abs();
        expect(way, greaterThan(10));
        for (var i = 1; i < heights.length; i++) {
          expect(
            (heights[i] - heights[i - 1]).abs(),
            lessThan(way * 0.4),
            reason: '${heights.map((height) => height.round()).toList()}',
          );
        }
      });
    }
  });

  testWidgets('Its parts glide to their places in another order', (
    tester,
  ) async {
    final [photos, videos, music] = colored;
    await show(tester, colored);
    final change = await film(
      tester,
      () => show(tester, [videos, photos, music], settles: false),
    );
    expectSmooth(change, 'The parts and their names');
    expect(change.jump, lessThan(2));
    await tester.pumpAndSettle();
    final [first, _, second, ...] = await partsIn(tester);
    expect([first.color, second.color], [red, blue]);
    final names = [
      for (final name in ['Videos', 'Photos'])
        tester.getRect(find.text(name)).left,
    ];
    expect(names.first, lessThan(names.last));
  });

  testWidgets('A total that is no number is like none', (tester) async {
    await show(tester, colored, total: null);
    final before = await exactPicture(tester);
    for (final total in [double.nan, double.infinity]) {
      await show(tester, colored, total: total);
      expect(before.differencesTo(await exactPicture(tester)), 0);
    }
  });

  testWidgets('A long name with its value fits into a small box', (
    tester,
  ) async {
    await show(
      tester,
      const [RawMeterPart('Photos', 1284.5, color: blue)],
      total: 4096,
      freeLabel: 'Free',
      width: 140,
      textScale: 2,
    );
    final box = tester.getRect(find.byType(StyledMeter));
    for (final text in ['Photos', 'Free', ' GB']) {
      final place = tester.getRect(find.textContaining(text).first);
      expect(place.left, greaterThanOrEqualTo(box.left), reason: text);
      expect(place.right, lessThanOrEqualTo(box.right), reason: text);
    }
  });

  testWidgets('A margin is around each part', (tester) async {
    await show(
      tester,
      colored,
      style: const Style(height: 20, color: paper),
      fillStyle: const Style(
        shape: RoundedRectangleBorder(),
        margin: EdgeInsets.all(4),
      ),
    );
    final box = tester.getRect(bar), pixels = await exactPicture(tester);
    final below = [
      for (final up in [2, 6, 10, 14, 18])
        pixels.at(box.bottomLeft + Offset(60, -up.toDouble())),
    ];
    expect(below, [paper, blue, blue, blue, paper]);
    final [first, ...] = await partsIn(tester);
    expect(first.color, paper);
    expect(first.width, 4);
  });

  testWidgets('What is free looks like the track, also with a gradient', (
    tester,
  ) async {
    await show(
      tester,
      const [RawMeterPart('Photos', 50, color: blue)],
      freeLabel: 'Free',
      style: const Style(gradient: LinearGradient(colors: [yellow, yellow])),
    );
    final pixels = await exactPicture(tester);
    expect(
      pixels.at(tester.getRect(bar).centerRight - const Offset(20, 0)),
      yellow,
    );
    final name = tester.getRect(find.text('Free'));
    expect(pixels.at(name.centerLeft - const Offset(11, 0)), yellow);
  });

  testWidgets('Beside its name, it has the border of the track, too', (
    tester,
  ) async {
    await show(
      tester,
      const [RawMeterPart('Photos', 50, color: blue)],
      freeLabel: 'Free',
      style: const Style(
        color: paper,
        side: BorderSide(color: red, width: 4),
      ),
    );
    final pixels = await exactPicture(tester);
    Color beside(String name, double away) =>
        pixels.at(tester.getRect(find.text(name)).centerLeft - Offset(away, 0));
    expect(beside('Free', 11), paper);
    // A thinner one, or there would be nothing of the color.
    expect(beside('Free', 15.5), red);
    expect(beside('Free', 13), paper);
    expect(beside('Photos', 15.5), blue);
  });

  testWidgets('It looks like any other meter in the theme', (tester) async {
    await show(
      tester,
      colored,
      style: null,
      fillStyle: null,
      theme: const StyledThemeData(
        meter: Style(height: 24, color: yellow, shape: StadiumBorder()),
        // This is the color of a meter with only one part.
        meterFill: Style(color: ink),
        chartLabel: Style(textStyle: TextStyle(color: red)),
      ),
    );
    expect(tester.getSize(bar).height, 24);
    final colors = [
      for (final (:color, start: _, :width) in await partsIn(tester))
        if (width > 20) color,
    ];
    expect(colors, [blue, red, green, yellow]);
    expect(tester.textStyleOf('Photos').color, red);
  });

  testWidgets('A screen reader hears each part', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, colored, freeLabel: 'Free');
    expect(
      tester.heard('Storage').value,
      '50%, Photos: 50 GB, 30%, Videos: 30 GB, 10%, Music: 10 GB, '
      '10%, Free: 10 GB',
    );
    semantics.dispose();
  });
}
