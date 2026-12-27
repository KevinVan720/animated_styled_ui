// Many apps still use the Material library that comes with Flutter.
// ignore_for_file: deprecated_member_use

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/material.dart' as old;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as material;

import 'support/app.dart';
import 'support/components.dart';

/// Normal Material apps, which know nothing about this package. The context of
/// a [page] is above the `Scaffold`, as almost everybody writes it.
final _hosts = <String, Widget Function(WidgetBuilder page, Brightness)>{
  'the Material library of Flutter': (page, brightness) => old.MaterialApp(
    theme: old.ThemeData(brightness: brightness),
    home: Builder(builder: (context) => old.Scaffold(body: page(context))),
  ),
  'material_ui': (page, brightness) => material.MaterialApp(
    theme: material.ThemeData(brightness: brightness),
    home: Builder(builder: (context) => material.Scaffold(body: page(context))),
  ),
};

/// A page with something that opens in front of it.
Widget _openers(BuildContext context) => SingleChildScrollView(
  padding: const EdgeInsets.all(16),
  child: Column(
    spacing: 16,
    children: [
      StyledButton(
        onPressed: () => showStyledDialog<void>(
          context: context,
          builder: (context) => const Text('in a dialog'),
        ),
        child: const Text('dialog'),
      ),
      StyledButton(
        onPressed: () => showStyledAlert<void>(
          context: context,
          title: 'in an alert',
          actions: const [StyledAlertAction(label: 'Fine')],
        ),
        child: const Text('alert'),
      ),
      StyledButton(
        onPressed: () => showStyledBottomSheet<void>(
          context: context,
          builder: (context) => const Text('in a sheet'),
        ),
        child: const Text('sheet'),
      ),
      StyledButton(
        onPressed: () => showStyledToast(
          context: context,
          message: 'in a toast',
          duration: const Duration(seconds: 2),
        ),
        child: const Text('toast'),
      ),
      StyledMenuButton(
        items: [StyledMenuItem(label: 'in a menu', onPressed: () {})],
        child: const Text('menu'),
      ),
      StyledPopover(
        builder: (context, close) => const Text('in a popover'),
        child: const Text('popover'),
      ),
      StyledSelect<String>(
        options: const {'a': 'select', 'b': 'in a select'},
        value: 'a',
        onChanged: (_) {},
      ),
      StyledTooltip(
        message: 'in a tooltip',
        child: StyledButton(onPressed: () {}, child: const Text('tooltip')),
      ),
      const Text('page'),
    ],
  ),
);

void main() {
  for (final MapEntry(key: name, value: host) in _hosts.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('Everything works with $name, ${brightness.name}', (
        tester,
      ) async {
        tester.resize(const Size(500, 1200));
        await tester.pumpWidget(host(_openers, brightness));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Texts have the color of the page, and those on a button fit it.
        final page = tester.textStyleOf('page').color!;
        final isDark = brightness == Brightness.dark;
        expect(
          page.computeLuminance(),
          isDark ? greaterThan(0.5) : lessThan(0.5),
        );
        expect(tester.textStyleOf('dialog').color, isNot(page));

        for (final what in [
          'dialog',
          'alert',
          'sheet',
          'toast',
          'menu',
          'popover',
          'select',
          'tooltip',
        ]) {
          if (what == 'tooltip') {
            await tester.longPress(find.text(what));
          } else {
            await tester.tap(find.text(what));
          }
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 700));
          final inside = RegExp('^in an? $what\$');
          expect(find.textContaining(inside), findsOne, reason: what);
          final text = tester.widget<Text>(find.textContaining(inside)).data!;
          final style = tester.textStyleOf(text);
          // Texts without a Material around them would be red and underlined.
          expect(
            style.decoration ?? TextDecoration.none,
            TextDecoration.none,
            reason: what,
          );
          expect(style.fontSize, lessThan(24), reason: what);
          expect(style.fontFamily, tester.textStyleOf('page').fontFamily);
          // These two are dark on a light page.
          final isTurned = what == 'toast' || what == 'tooltip';
          expect(
            style.color!.computeLuminance(),
            isDark != isTurned ? greaterThan(0.5) : lessThan(0.5),
            reason: what,
          );
          if (isTurned) {
            await tester.pump(const Duration(seconds: 4));
          } else {
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          }
          await tester.pumpAndSettle();
          expect(find.textContaining(inside), findsNothing, reason: what);
        }
      });

      for (final MapEntry(key: groupName, value: group) in groups.entries) {
        if (group.onPage.isEmpty) continue;
        testWidgets('The $groupName look as always with $name, '
            '${brightness.name}', (tester) async {
          tester.resize(const Size(500, 9000));
          Set<TextStyle> stylesOf(Finder texts) => {
            for (final text in tester.renderObjectList<RenderParagraph>(texts))
              text.text.style!,
          };
          await tester.pumpWidget(
            host(
              (context) => Column(
                children: [
                  for (final build in group.onPage.values)
                    Row(children: [Flexible(child: build())]),
                ],
              ),
              brightness,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (final style in stylesOf(find.byType(RichText))) {
            // Texts without a Material around them would have two yellow lines.
            expect(style.decorationStyle, isNot(TextDecorationStyle.double));
            expect(style.fontSize, lessThan(40));
          }
        });
      }
    }
  }
}
