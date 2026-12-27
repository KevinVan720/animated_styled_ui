import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// Where all texts and boxes on the screen are.
Map<String, List<Rect>> _placesOf(WidgetTester tester) {
  final all = <String, List<Rect>>{};
  for (final element in tester.allElements) {
    final object = element.renderObject;
    if (object is! RenderBox || !object.hasSize || !object.attached) continue;
    final name = switch (element.widget) {
      final RichText text => text.text.toPlainText(),
      MovingBox() => 'box',
      _ => null,
    };
    if (name == null) continue;
    final place = MatrixUtils.transformRect(
      object.getTransformTo(null),
      Offset.zero & object.size,
    );
    (all[name] ??= []).add(place);
  }
  return all;
}

/// What every component can do.
void main() {
  for (final name in [...components.keys, ...inFront.keys]) {
    testWidgets('$name can be described to somebody who looks for a mistake', (
      tester,
    ) async {
      await showComponent(tester, name, app);
      final widgets = tester.binding.rootElement!.toStringDeep();
      expect(widgets, contains('Styled'));
      expect(tester.binding.renderViews.single.toStringDeep(), isNotEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$name turns around if the app gets another language', (
      tester,
    ) async {
      Future<void> show(TextDirection direction) => showComponent(
        tester,
        name,
        (page) => app(page, direction: direction),
      );
      await show(TextDirection.rtl);
      final wanted = _placesOf(tester);
      await tester.pumpWidget(const SizedBox());
      await show(TextDirection.ltr);
      await tester.pumpWidget(
        app(
          inFront[name] == null
              ? componentNamed(name)
              : pageFor(inFront[name]!),
          direction: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final found = _placesOf(tester);
      expect(found.keys, unorderedEquals(wanted.keys));
      for (final MapEntry(key: what, value: places) in wanted.entries) {
        expect(found[what], hasLength(places.length), reason: what);
        for (final (index, place) in places.indexed) {
          expect(
            found[what]![index],
            rectMoreOrLessEquals(place, epsilon: 0.5),
            reason: '$what, number $index',
          );
        }
      }
    });
  }
}
