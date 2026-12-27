import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/pixels.dart';

/// An app gets such a number if it divides by zero: the progress while there is
/// nothing to do yet, or the average of no ratings.
const List<double> _numbers = [
  double.nan,
  double.infinity,
  double.negativeInfinity,
];

final _components = <String, Widget Function(double value)>{
  'progress bar': (value) => StyledProgressBar(value: value),
  'progress ring': (value) => StyledProgressRing(value: value),
  'meter': (value) => StyledMeter(value: value, labelText: 'Storage'),
  'gauge': (value) => StyledGauge(value: value, labelText: 'Storage'),
  'rating': (value) => StyledRating(value: value, onChanged: (_) {}),
  'number field': (value) =>
      StyledNumberField(value: value, onChanged: (_) {}, labelText: 'Weight'),
  'dial': (value) => StyledDialPicker(value: value, max: 1, onChanged: (_) {}),
  'ruler': (value) =>
      StyledRulerPicker(value: value, max: 1, onChanged: (_) {}),
  'stat': (value) =>
      StyledStat(labelText: 'Sales', valueText: '12', change: value),
  'file upload': (value) => StyledFileUpload(
    buttonLabel: 'Add',
    onPressed: () {},
    files: [StyledUploadFile(name: 'photo.jpg', progress: value)],
  ),
};

/// These count up while somebody watches.
final _counters = <String, Widget Function(int number)>{
  'stat': (number) => StyledStat(
    labelText: 'Sales',
    valueText: '$number',
    change: 1,
    changeText: '+$number',
    detailText: 'of 1000 in ${number - 100} days',
  ),
  'dial': (number) =>
      StyledDialPicker(value: number + 0, max: 1000, onChanged: (_) {}),
  'gauge': (number) => StyledGauge(
    value: number + 0,
    max: 1000,
    valueFormat: const RawChartValueFormat(fractionDigits: 0),
  ),
  'meter': (number) => StyledMeter(
    value: number + 0,
    max: 1000,
    labelText: 'Storage',
    valueFormat: const RawChartValueFormat(fractionDigits: 0),
  ),
  'pie chart': (number) => StyledPieChart(
    semanticLabel: 'Costs',
    centerText: '$number',
    slices: [
      StyledPieSlice(label: 'Rent', value: number + 0),
      const StyledPieSlice(label: 'Food', value: 400),
    ],
  ),
  'badge': (number) => StyledBadge(count: number, max: 999),
  'progress ring': (number) =>
      StyledProgressRing(value: number / 1000, child: Text('$number')),
  'tag': (number) => StyledTag(label: 'Room $number'),
  'pagination': (number) => StyledPagination(
    page: number - 1,
    pageCount: 1000,
    onPageChanged: (_) {},
  ),
  'file upload': (number) => StyledFileUpload(
    buttonLabel: 'Add',
    onPressed: () {},
    files: [
      StyledUploadFile(name: 'photo.jpg', detailText: '$number of 1000 KB'),
    ],
  ),
};

void main() {
  for (final MapEntry(key: name, value: build) in _counters.entries) {
    testWidgets('A $name can count up', (tester) async {
      for (var number = 440; number <= 500; number++) {
        await tester.pumpWidget(
          app(SizedBox(width: 300, child: build(number))),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      // All old ones are gone, although nothing has been at rest since then.
      expect(find.textContaining(RegExp(r'\b4[4-9]\d\b')), findsNothing);
      expect(find.textContaining('500'), findsWidgets);
    });
  }

  for (final MapEntry(key: name, value: build) in _components.entries) {
    testWidgets('A $name can wait for a number', (tester) async {
      Future<Pixels> show(double value, String key) async {
        await tester.pumpWidget(
          pictured(
            app(key: ValueKey(key), SizedBox(width: 300, child: build(value))),
          ),
        );
        // A ring of which nobody knows how much is done never stops.
        for (final milliseconds in [for (var i = 0; i < 12; i++) 16, 2000]) {
          await tester.pump(Duration(milliseconds: milliseconds));
        }
        return picture(tester);
      }

      for (final number in _numbers) {
        await show(0.2, '$number');
        await show(number, '$number');
        final there = await show(0.5, '$number');
        final fresh = await show(0.5, '$number, new');
        expect(tester.takeException(), isNull, reason: '$number');
        expect(there.data, fresh.data, reason: '$number');
      }
    });
  }

  testWidgets('An average of no ratings has no stars', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        const StyledRating(
          value: 0 / 0,
          readOnly: true,
          semanticLabel: 'Rating',
        ),
      ),
    );
    expect(tester.heard('Rating').value, '0 of 5');
    semantics.dispose();
  });

  testWidgets('Nobody knows how much of nothing is done', (tester) async {
    final semantics = tester.ensureSemantics();
    SemanticsData progress(Type type) =>
        tester.getSemantics(find.byType(type)).getSemanticsData();
    for (final (type, build) in [
      (StyledProgressBar, _components['progress bar']!),
      (StyledProgressRing, _components['progress ring']!),
    ]) {
      await tester.pumpWidget(app(SizedBox(width: 300, child: build(0.4))));
      expect(progress(type).value, '40', reason: '$type');
      await tester.pumpWidget(app(SizedBox(width: 300, child: build(0 / 0))));
      expect(progress(type).value, isEmpty, reason: '$type');
    }
    semantics.dispose();
  });

  testWidgets('A meter and a gauge have no text for it', (tester) async {
    for (final name in ['meter', 'gauge']) {
      for (final (number, text) in [(0.4, '40%'), (0 / 0, '–')]) {
        await tester.pumpWidget(
          app(SizedBox(width: 300, child: _components[name]!(number))),
        );
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget, reason: '$name, $number');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('A number field without one is empty', (tester) async {
    final field = _components['number field']!;
    String text() =>
        tester.widget<EditableText>(find.byType(EditableText)).controller.text;
    await tester.pumpWidget(app(field(0 / 0)));
    expect(text(), isEmpty);
    await tester.pumpWidget(app(field(3)));
    await tester.pumpAndSettle();
    expect(text(), '3');
    await tester.pumpWidget(app(field(1 / 0)));
    await tester.pumpAndSettle();
    expect(text(), isEmpty);
  });
}
