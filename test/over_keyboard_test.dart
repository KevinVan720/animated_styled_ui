import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core_test/ui_core_test.dart';

import 'support/app.dart';

/// A phone with its keyboard, and what is at the edges of its screen. The same
/// with letters twice as large, a small one, and two on their side.
const _phones = {
  'a phone': (Size(402, 874), 336.0, FakeViewPadding(top: 62, bottom: 34), 1.0),
  'a phone with large letters': (
    Size(402, 874),
    336.0,
    FakeViewPadding(top: 62, bottom: 34),
    2.0,
  ),
  'a small phone': (Size(320, 568), 260.0, FakeViewPadding(top: 20), 1.0),
  'a phone on its side': (
    Size(844, 390),
    200.0,
    FakeViewPadding(left: 47, right: 47, bottom: 21),
    1.0,
  ),
  'a small phone on its side': (
    Size(800, 360),
    200.0,
    FakeViewPadding(top: 24),
    1.0,
  ),
};

const _open = ValueKey('open');

/// Whether [DesignListContentCheck] knows how many rows of a list this version
/// of Flutter builds ahead of time. From 3.52 on, a high list builds more of
/// them than ui_core_test 2.5.0 expects. Then even a list on a plain page isn't
/// right for it.
Future<bool> _knowsHowFarListsBuild(WidgetTester tester) async {
  final onPage = DesignListContentCheck(
    limitsHeight: true,
    open: (content) => tester.pumpWidget(app(isCentered: false, content)),
  );
  final report = await onPage.check(tester);
  return !report.problems.any(
    (problem) => problem.contains('rows where a screen holds'),
  );
}

Widget _button(String label, VoidCallback onPressed) =>
    StyledButton(onPressed: onPressed, child: Text(label));

Widget _opens(void Function(BuildContext context) show) => Builder(
  builder: (context) =>
      KeyedSubtree(key: _open, child: _button('Open', () => show(context))),
);

Widget _fields(int count) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: 12,
  children: [
    for (final label in ['Name', 'Note'].take(count))
      StyledTextField(labelText: label),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [_button('Cancel', () {}), _button('Save', () {})],
    ),
  ],
);

/// Everything that can have a text field in it, with what it gets and whether
/// that scrolls by itself.
final _parts =
    <String, Widget Function(Widget content, {required bool isScrollable})>{
      'dialog': (content, {required isScrollable}) => _opens(
        (context) => showStyledDialog<void>(
          context: context,
          title: 'Rename',
          isScrollable: isScrollable,
          builder: (context) => content,
        ),
      ),
      'alert': (content, {required isScrollable}) => _opens(
        (context) => showStyledAlert<void>(
          context: context,
          title: 'Rename',
          content: content,
          actions: const [
            StyledAlertAction(label: 'Cancel'),
            StyledAlertAction(label: 'Save'),
          ],
        ),
      ),
      'sheet': (content, {required isScrollable}) => _opens(
        (context) => showStyledBottomSheet<void>(
          context: context,
          title: 'Rename',
          isScrollable: isScrollable,
          builder: (context) => content,
        ),
      ),
      'side sheet': (content, {required isScrollable}) => _opens(
        (context) => showStyledSideSheet<void>(
          context: context,
          title: 'Rename',
          isScrollable: isScrollable,
          builder: (context) => content,
        ),
      ),
      'popover': (content, {required isScrollable}) => StyledPopover(
        key: _open,
        isScrollable: isScrollable,
        builder: (context, close) => content,
        child: const Text('Open'),
      ),
      'command palette': (content, {required isScrollable}) => _opens(
        (context) => showStyledCommandPalette(
          context: context,
          commands: [
            for (var i = 0; i < 12; i++)
              StyledCommand(label: 'Command $i', onPressed: () {}),
          ],
        ),
      ),
    };

/// Opens one of them from a button that is [down] on the page, from 0 to 1.
Future<void> _show(
  WidgetTester tester,
  String name,
  Widget content, {
  bool isScrollable = true,
  double down = 0.3,
}) async {
  final Size(:height) = tester.view.physicalSize;
  await tester.pumpWidget(
    StyledApp(
      home: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: height * down),
          child: _parts[name]!(content, isScrollable: isScrollable),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(_open));
  await tester.pumpAndSettle();
}

void main() {
  for (final MapEntry(key: phone, value: (size, height, edges, letters))
      in _phones.entries) {
    void take(WidgetTester tester) {
      tester.resize(size);
      tester.view
        ..padding = edges
        ..viewPadding = edges;
      tester.platformDispatcher.textScaleFactorTestValue = letters;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    for (final (name, down) in [
      for (final name in _parts.keys) (name, 0.3),
      ('popover', 0.65),
    ]) {
      final article = name == 'alert' ? 'an' : 'a';
      testWidgets('Above the keyboard of $phone, $article $name shows what '
          'somebody types${down > 0.5 ? ', also far down on the page' : ''}', (
        tester,
      ) async {
        take(tester);
        await _show(
          tester,
          name,
          _fields(name == 'popover' ? 1 : 2),
          down: down,
        );
        expect(
          await tester.runDesignCheck(DesignKeyboardCheck(height: height)),
          hasNoDesignProblems,
        );
      });
    }
  }

  for (final size in const [Size(402, 874), Size(1280, 900)]) {
    for (final name in ['dialog', 'sheet', 'side sheet', 'popover']) {
      for (final isScrollable in [true, false]) {
        testWidgets(
          'A $name can have a list in it, ${size.width.toInt()} wide, '
          'isScrollable: $isScrollable',
          (tester) async {
            tester.resize(size);
            if (!isScrollable && !await _knowsHowFarListsBuild(tester)) {
              return markTestSkipped('The check expects an older Flutter.');
            }
            final check = DesignListContentCheck(
              // It scrolls all of its content, or the list scrolls.
              limitsHeight: !isScrollable,
              group: isScrollable
                  ? (rows) => StyledListSection(children: rows)
                  : null,
              open: (content) =>
                  _show(tester, name, content, isScrollable: isScrollable),
            );
            expect(await check.check(tester), hasNoDesignProblems);
          },
        );
      }
    }
  }
}
