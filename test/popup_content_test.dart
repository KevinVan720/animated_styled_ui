import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show AppBar, Material, MaterialApp, Scaffold, TextTheme, ThemeData;

import 'support/app.dart';
import 'support/components.dart';

/// A text in a popup.
const _message = 'All pictures in this folder go away for good.';

/// What each text on the screen looks like, but not its color.
Map<RenderParagraph, String> _texts() => {
  for (final element in find.byType(RichText, skipOffstage: false).evaluate())
    if (element.renderObject case final RenderParagraph text)
      text: [
        text.text.toPlainText(),
        text.text.style?.copyWith(color: ink),
        text.textAlign,
        text.softWrap,
        text.overflow,
        text.maxLines,
      ].join(', '),
};

void main() {
  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    testWidgets('A $name does not look like the title around its button', (
      tester,
    ) async {
      Future<Set<String>> textsIn(Widget Function(Widget page) around) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app(around(pageFor(opening))));
        final before = _texts();
        await opening.open(tester);
        // Some never stop moving.
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        return {
          for (final MapEntry(key: text, value: look) in _texts().entries)
            if (!before.containsKey(text)) look,
        };
      }

      final usual = await textsIn((page) => page);
      expect(usual, isNotEmpty);
      final inTitle = await textsIn(
        (page) => DefaultTextStyle.merge(
          // The numbers of a chart are a part of it, and have its letters.
          style: name.startsWith('n')
              ? null
              : const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
          textAlign: TextAlign.end,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          child: page,
        ),
      );
      // The buttons and charts on the page had too little space.
      tester.takeException();
      expect(inTitle, usual);
    });
  }

  /// Opens a popover and an alert from the same place.
  final buttons = Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      StyledPopover(
        builder: (_, _) => const Text(_message),
        child: const Text('Info'),
      ),
      Builder(
        builder: (context) => StyledButton(
          onPressed: () => showStyledAlert<void>(
            context: context,
            title: 'Delete it?',
            content: StyledPopover(
              builder: (_, _) => const Text('More'),
              child: const Text('Why?'),
            ),
            message: _message,
            actions: const [StyledAlertAction(label: 'OK', value: null)],
          ).ignore(),
          child: const Text('Delete'),
        ),
      ),
    ],
  );

  /// The style of the [_message] in the popover, of that in the alert, and of a
  /// text in a popover in there.
  Future<List<TextStyle>> open(WidgetTester tester) async {
    await tester.tap(find.text('Info'));
    await tester.pumpAndSettle();
    final all = [tester.textStyleOf(_message)];
    await tester.tapAt(const Offset(5, 595));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    all.add(tester.textStyleOf(_message));
    await tester.tap(find.text('Why?'));
    await tester.pumpAndSettle();
    all.add(tester.textStyleOf('More'));
    return all;
  }

  testWidgets('Popups have the letters of a page of Material', (tester) async {
    const text = TextStyle(fontSize: 15, fontFamily: 'Inter', height: 1.5);
    for (final host in [
      null,
      // The letters in there are those of the app, and not of the page.
      (BuildContext context, Widget? page) => StyledHost(child: page!),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(host),
          theme: ThemeData(textTheme: const TextTheme(bodyMedium: text)),
          builder: host,
          home: Scaffold(
            appBar: AppBar(title: buttons),
            body: const Text('Page'),
          ),
        ),
      );
      for (final style in await open(tester)) {
        expect((style.fontSize, style.height), (15, 1.5));
        expect(style.fontFamily, 'Inter');
        expect(style.fontWeight, isNot(FontWeight.w500));
      }
    }
  });

  testWidgets('Popups have the letters of a page of our own', (tester) async {
    for (final page in [
      (Widget child) => StyledScaffold(body: Center(child: child)),
      (Widget child) => Center(child: child),
    ]) {
      await tester.pumpWidget(
        StyledApp(
          key: ValueKey(page),
          theme: const StyledThemeData(
            textStyle: TextStyle(fontSize: 16, fontFamily: 'Inter'),
          ),
          home: page(
            StyledCard(
              style: const Style(
                textStyle: TextStyle(fontSize: 12, fontFamily: 'Mono'),
              ),
              child: DefaultTextStyle.merge(
                style: const TextStyle(fontWeight: FontWeight.w800),
                child: buttons,
              ),
            ),
          ),
        ),
      );
      for (final style in await open(tester)) {
        expect((style.fontSize, style.fontFamily), (16, 'Inter'));
        expect(style.fontWeight, isNot(FontWeight.w800));
      }
    }
  });

  testWidgets('Popups in an app without text styles are like their button', (
    tester,
  ) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: ink,
        pageRouteBuilder: <T>(settings, build) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => build(context),
        ),
        home: Center(
          child: DefaultTextStyle(
            style: const TextStyle(fontSize: 17, color: ink),
            child: buttons,
          ),
        ),
      ),
    );
    expect(
      [for (final style in await open(tester)) style.fontSize],
      [17, 17, 17],
    );
  });

  testWidgets('A popup gets the new letters when those of its page change', (
    tester,
  ) async {
    Future<void> show(double size) => tester.pumpWidget(
      MaterialApp(
        home: Material(
          textStyle: TextStyle(fontSize: size, color: ink),
          child: Center(
            child: DefaultTextStyle.merge(
              style: const TextStyle(fontSize: 30),
              child: buttons,
            ),
          ),
        ),
      ),
    );
    await show(14);
    final first = await open(tester);
    expect(first.map((style) => style.fontSize), everyElement(14));
    await show(18);
    await tester.pumpAndSettle();
    expect(tester.textStyleOf(_message).fontSize, 18);
    expect(tester.textStyleOf('More').fontSize, 18);
  });
}
