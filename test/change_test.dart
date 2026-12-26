import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';
import 'support/pixels.dart';

/// Something is changed while it is on the screen. When it has stopped moving,
/// it has to look like a new one that was like that from the start.
void main() {
  for (final MapEntry(key: name, value: build) in components.entries) {
    testWidgets('$name can change while it is on the screen', (tester) async {
      Future<Pixels> show(_Page page, Object key) async {
        tester.resize(Size(page.width, 300));
        await tester.pumpWidget(
          pictured(
            app(
              key: ValueKey(key),
              isDark: page.isDark,
              theme: page.theme,
              direction: page.direction,
              textScale: page.textScale,
              Padding(
                padding: const EdgeInsets.all(8),
                child: RawTapTargetScope(targets: page.targets, child: build()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return picture(tester);
      }

      for (final (what, page) in const [
        ('the theme', _Page(theme: _theme)),
        ('the direction', _Page(direction: TextDirection.rtl)),
        ('larger letters', _Page(textScale: 1.6)),
        ('larger targets', _Page(targets: RawTapTargets.material)),
        ('a dark page', _Page(isDark: true)),
        ('a wider window', _Page(width: 420)),
      ]) {
        // There, and back again.
        for (final (from, to) in [
          (const _Page(), page),
          (page, const _Page()),
        ]) {
          final before = await show(from, 'old');
          final changed = await show(to, 'old');
          final fresh = await show(to, 'new');
          expect(_differences(changed, fresh), 0, reason: what);
          // Otherwise, this wouldn't say anything.
          if (page.theme != null) {
            expect(_differences(before, fresh), isNot(0), reason: what);
          }
        }
      }
    });
  }
}

int _differences(Pixels a, Pixels b) {
  if (a.data.length != b.data.length) return -1;
  var count = 0;
  for (var i = 0; i < a.data.length; i++) {
    if (a.data[i] != b.data[i]) count++;
  }
  return count;
}

class _Page {
  const _Page({
    this.theme,
    this.direction = TextDirection.ltr,
    this.textScale = 1,
    this.targets = const RawTapTargets(),
    this.isDark = false,
    this.width = 300,
  });

  final StyledThemeData? theme;
  final TextDirection direction;
  final double textScale;
  final RawTapTargets targets;
  final bool isDark;
  final double width;
}

const _padding = EdgeInsetsDirectional.fromSTEB(22, 13, 15, 9);

/// Everything has another size.
const _theme = StyledThemeData(
  accentColor: blue,
  cornerRadius: 3,
  button: Style(padding: _padding),
  toggle: Style(padding: _padding),
  checkbox: Style(width: 26, height: 24),
  checkboxMark: Style(width: 9, height: 14),
  checkboxLabel: Style(padding: _padding),
  radio: Style(width: 26, height: 24),
  radioMark: Style(width: 9, height: 14),
  radioLabel: Style(padding: _padding),
  switchTrack: Style(width: 62, height: 32, padding: _padding),
  switchThumb: Style(width: 14, height: 18),
  switchLabel: Style(padding: _padding),
  slider: Style(height: 12, padding: EdgeInsets.fromLTRB(9, 1, 4, 2)),
  sliderFill: Style(height: 6),
  sliderThumb: Style(width: 14, height: 26),
  segmentedButton: Style(padding: _padding),
  segment: Style(padding: _padding),
  segmentIndicator: Style(margin: EdgeInsets.all(2)),
  tabBar: Style(padding: _padding),
  tab: Style(padding: _padding),
  tabIndicator: Style(color: red),
  navigationBar: Style(padding: _padding),
  navigationItem: Style(padding: _padding),
  navigationIndicator: Style(margin: EdgeInsets.all(2)),
  textField: Style(padding: _padding),
  select: Style(padding: _padding),
  fieldLabel: Style(padding: _padding),
  fieldHelper: Style(padding: _padding),
  accordion: Style(padding: _padding),
  accordionItem: Style(padding: _padding),
  accordionTitle: Style(padding: _padding),
  accordionBody: Style(padding: _padding),
  progressBar: Style(height: 14, padding: EdgeInsets.fromLTRB(9, 1, 4, 2)),
  progressFill: Style(height: 5),
);
