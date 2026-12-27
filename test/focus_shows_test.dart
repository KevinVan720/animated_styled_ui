@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/pixels.dart';

/// How many pixels in this place are at least three times as light or dark as
/// before.
int _clearChanges(Pixels before, Pixels now, Rect place) {
  final Rect(:left, :top, :right, :bottom) = place.intersect(
    Offset.zero & Size(now.width.toDouble(), now.height.toDouble()),
  );
  var count = 0;
  for (var y = top.floor(); y < bottom; y++) {
    for (var x = left.floor(); x < right; x++) {
      final pixel = Offset(x.toDouble(), y.toDouble());
      if (contrast(before.at(pixel), now.at(pixel)) >= 3) count++;
    }
  }
  return count;
}

void main() {
  StyledThemeData all(Style style, [Style? indicator]) => themeOf({
    for (final MapEntry(key: name, value: part) in parts.entries)
      if (part.kind case PartKind.box || PartKind.mark || PartKind.track)
        name: style
      else if (part.kind == PartKind.indicator)
        name: ?indicator,
  });
  final looks = {
    'on a light page': (const StyledThemeData(), false),
    // The accent is almost as dark as the page. It still has to show the focus
    // of a field.
    'on a dark page': (const StyledThemeData(accentColor: blue), true),
    // The next ones have the color of the line that shows the focus.
    'beside wide borders': (
      all(const Style(side: BorderSide(color: ink, width: 3))),
      false,
    ),
    'on dark boxes': (all(const Style(color: ink)), false),
    'on what is chosen': (
      all(const Style(selected: Style(color: ink)), const Style(color: ink)),
      false,
    ),
  };
  for (final MapEntry(key: look, value: (theme, isDark)) in looks.entries) {
    for (final MapEntry(key: name, value: build) in components.entries) {
      // Its field only has a cursor, which blinks.
      if (name == 'command palette') continue;
      testWidgets('Whoever uses the tab key sees where the focus is $look: '
          '$name', (tester) async {
        tester.resize(const Size(420, 520));
        final start = FocusNode();
        addTearDown(start.dispose);
        await tester.pumpWidget(
          pictured(
            StyledApp(
              theme: theme,
              brightness: isDark ? Brightness.dark : Brightness.light,
              home: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Focus(focusNode: start, child: const SizedBox(height: 10)),
                    Row(children: [Flexible(child: build())]),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        Future<Pixels> see() async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          return picture(tester);
        }

        start.requestFocus();
        final before = await see();
        final seen = {start};
        while (seen.length < 12) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          final focus = FocusManager.instance.primaryFocus!;
          if (!seen.add(focus)) break;
          // A field also has a border around its text.
          final place = focus.rect.inflate(16);
          expect(
            _clearChanges(before, await see(), place),
            // About a ring of 2 pixels around the smallest thumb. Half of the
            // one around a chosen day is in front of a range of the same color.
            greaterThan(look == 'on what is chosen' ? 80 : 120),
            reason: 'number ${seen.length - 1}, at ${focus.rect}',
          );
        }
        // Whatever has appeared for the focus goes away again.
        await tester.pump(const Duration(seconds: 6));
      });
    }
  }
}
