// Many apps still use the Material library that comes with Flutter.
// ignore_for_file: deprecated_member_use

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/material.dart' as old;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as material;

import 'support/app.dart';
import 'support/components.dart';

typedef _Host = Widget Function(
  Widget Function(Widget body) scaffold,
  Brightness,
);

/// Normal Material apps, which know nothing about this package.
final _hosts = <String, (_Host, Widget Function(Widget body))>{
  'the Material library of Flutter': (
    (page, brightness) => old.MaterialApp(
      theme: old.ThemeData(brightness: brightness),
      home: _Page(page),
    ),
    (body) => old.Scaffold(body: body),
  ),
  'material_ui': (
    (page, brightness) => material.MaterialApp(
      theme: material.ThemeData(brightness: brightness),
      home: _Page(page),
    ),
    (body) => material.Scaffold(body: body),
  ),
};

/// A page as almost everybody writes it: its [context] is above the `Scaffold`.
class _Page extends StatelessWidget {
  const _Page(this.scaffold);

  final Widget Function(Widget body) scaffold;

  @override
  Widget build(BuildContext context) => scaffold(
    SingleChildScrollView(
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
              actions: const [StyledAlertAction('Fine')],
            ),
            child: const Text('alert'),
          ),
          StyledButton(
            onPressed: () => showStyledSheet<void>(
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
            items: [StyledMenuItem('in a menu', onPressed: () {})],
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
          for (final build in components.values) build(),
          const Text('page'),
        ],
      ),
    ),
  );
}

void main() {
  for (final MapEntry(key: name, value: (host, scaffold)) in _hosts.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('Everything works with $name, ${brightness.name}', (
        tester,
      ) async {
        tester.resize(const Size(500, 3600));
        await tester.pumpWidget(host(scaffold, brightness));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Texts have the color of the page, and those on a button fit it.
        final page = tester.textStyleOf('page').color!;
        final isDark = brightness == Brightness.dark;
        expect(
          page.computeLuminance(),
          isDark ? greaterThan(0.5) : lessThan(0.5),
        );
        expect(tester.textStyleOf('Large').color!.withValues(alpha: 1), page);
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
    }
  }
}
