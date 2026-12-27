import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// The words that begin on one line and end on another.
Set<String> _broken() {
  final broken = <String>{};
  for (final element in find.byType(RichText).evaluate()) {
    final text = element.renderObject! as RenderParagraph;
    for (final word in RegExp(r'\S+').allMatches(text.text.toPlainText())) {
      final boxes = text.getBoxesForSelection(
        TextSelection(baseOffset: word.start, extentOffset: word.end),
      );
      final lines = {for (final box in boxes) box.top.round()};
      if (lines.length > 1) broken.add(word[0]!);
    }
  }
  return broken;
}

void main() {
  for (final name in [...components.keys, ...inFront.keys]) {
    // The texts in there are those of the app.
    if (name == 'split view') continue;
    testWidgets('No word of a $name breaks with more space between letters', (
      tester,
    ) async {
      Future<Set<String>> wordsWith(double? space) async {
        await tester.pumpWidget(const SizedBox());
        await showComponent(
          tester,
          name,
          (page) => app(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).applyTextStyleOverrides(
                  letterSpacingOverride: space,
                  wordSpacingOverride: space,
                  lineHeightScaleFactorOverride: null,
                  paragraphSpacingOverride: null,
                ),
                child: SizedBox(width: 320, child: page),
              ),
            ),
          ),
        );
        return _broken();
      }

      final usual = await wordsWith(null);
      expect((await wordsWith(2)).difference(usual), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
