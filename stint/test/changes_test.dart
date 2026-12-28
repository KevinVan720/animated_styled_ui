import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stint_core/stint_core.dart';
import 'package:stint_core/studio.dart';

import 'support/edition.dart';
import 'support/screen.dart';

/// Where the middle of every text and icon is right now.
Map<Element, Offset> _places(WidgetTester tester) => {
  for (final text in find.byType(RichText).evaluate())
    if (text.renderObject case final RenderBox box when !box.size.isEmpty)
      text: box.localToGlobal(box.size.center(Offset.zero)),
};

/// All words, and the shape and the color of each box, also on pages that are
/// behind another one.
List<String> _parts() => [
  for (final text in find.byType(RichText, skipOffstage: false).evaluate())
    (text.widget as RichText).text.toPlainText(),
  for (final box
      in find.byType(StyledContainer, skipOffstage: false).evaluate())
    if ((box.widget as StyledContainer).style case final style
        when style.shape != null || style.color != null)
      'A box ${style.width} wide, ${style.shape}, ${style.color}',
];

/// What is special about our edition: it changes while it runs. All that is on a
/// page then moves to its new place.
void main() {
  const words = StintWords();

  for (final page in [
    'today',
    'tasks',
    'tasks&layout=list',
    'detail',
    'time',
    'report',
    'projects',
    'team',
    'project&id=guide',
    'chats',
    'chat&id=quill',
    'chat&id=new',
    'settings',
  ]) {
    testWidgets('Everything changes at once: $page', (tester) async {
      for (final width in [1440.0, 402.0]) {
        await studio.open(tester, 'page=$page&brightness=light', width: width);
        final settings = tester
            .element(find.byType(StyledAppBar).first)
            .crew
            .c
            .settings;
        for (final (what, change) in <(String, VoidCallback)>[
          ('a color', () => settings.accent = 'green'),
          ('dark', () => settings.appearance = Appearance.dark),
          // With this one, nothing in the bars moves, which would build a part
          // of the page again.
          ('another look', () => settings.preset = 'plain'),
          ('a third one', () => settings.preset = 'cut'),
          ('less space', () => settings.compact = true),
          // This can only be chosen on its own page.
          if (page == 'settings')
            ('Spanish', () => settings.language = StintLanguage.es),
        ]) {
          settings.update(change);
          await tester.pump();
          final parts = _parts();
          // This builds everything from the start, as in a hot reload.
          tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);
          await tester.pump();
          expect(parts, _parts(), reason: '$what at ${width.round()}');
        }
      }
    });
  }

  for (final (width, pages) in [
    // In a window of this width, there is only just enough space for everything
    // that is beside each other. So this is where a look with wider buttons could
    // move one of them to another line.
    (
      1024.0,
      [
        'today',
        'tasks',
        'tasks&layout=list',
        'detail',
        'time',
        'report',
        'projects',
        'team',
        'project&id=guide',
        'chat&id=quill',
        'settings',
      ],
    ),
    (402.0, ['today', 'tasks', 'time', 'chats', 'chat&id=quill', 'settings']),
  ]) {
    for (final page in pages) {
      testWidgets(
        'Nothing jumps on the way to another look: $page at ${width.round()}',
        (tester) async {
          await studio.open(tester, 'page=$page&preset=plain', width: width);
          final settings = tester
              .element(find.byType(StyledAppBar).first)
              .crew
              .c
              .settings;
          final window = Offset.zero & tester.view.physicalSize;
          for (final look in ['soft', 'print', 'cut']) {
            settings.update(() => settings.preset = look);
            await tester.pump();
            final film = [_places(tester)];
            for (var frame = 0; frame < 40; frame++) {
              await tester.pump(const Duration(milliseconds: 32));
              film.add(_places(tester));
            }
            for (final text in film.first.keys) {
              final places = [for (final frame in film) frame[text]];
              final seen = places.nonNulls.where(window.contains);
              if (seen.isEmpty) continue;
              final what =
                  'To $look, '
                  '${(text.widget as RichText).text.toPlainText()}';
              expect(places, isNot(contains(null)), reason: '$what is gone.');
              final way = (places.last! - places.first!).distance;
              var longest = 0.0;
              for (var i = 1; i < places.length; i++) {
                longest = max(longest, (places[i]! - places[i - 1]!).distance);
              }
              expect(
                longest,
                lessThan(max(24, way * 0.4)),
                reason: '$what jumps on its way of $way pixels.',
              );
            }
          }
        },
      );
    }
  }

  testWidgets('The line below a tab goes over to the next one', (tester) async {
    for (final (page, width, names) in [
      ('projects', 402.0, [words.team]),
      ('projects', 1440.0, [words.team]),
      ('projects', 1920.0, [words.team]),
      ('time', 402.0, [words.report]),
      ('time', 1440.0, [words.report]),
      ('project&id=guide', 402.0, [words.tasks, words.files, words.aboutIt]),
      ('project&id=guide', 1440.0, [words.tasks, words.files, words.talk]),
      ('chat&id=quill', 1440.0, [words.aboutIt]),
      ('detail', 402.0, [words.comments]),
    ]) {
      await studio.open(tester, 'page=$page', width: width);
      final tabs = find.byType(StyledTabBar);
      final before = tester.element(tabs), place = tester.getRect(tabs);
      for (final name in names) {
        final tab = find.descendant(of: tabs, matching: find.text(name));
        await tester.tap(tab.first);
        await settle(tester);
        final reason = '$page to $name at ${width.round()}';
        final bar = tester.widget<StyledTabBar>(tabs);
        expect(bar.tabs[bar.selectedIndex].label, name, reason: reason);
        expect(tester.element(tabs), same(before), reason: reason);
        expect(tester.getRect(tabs), place, reason: reason);
      }
    }
  });

  for (final page in [
    'today',
    'tasks',
    'tasks&layout=list',
    'detail',
    'time',
    'report',
    'projects',
    'team',
    'project&id=guide',
    'chats',
    'chat&id=tally',
    'chat&id=new',
    'settings',
  ]) {
    testWidgets('A window can get wider and narrower: $page', (tester) async {
      await studio.open(tester, 'page=$page');
      for (final width in [1440.0, 834.0, 1920.0, 402.0, 1024.0]) {
        studio.resize(tester, width);
        await settle(tester);
        fits(tester, '$page at ${width.round()}');
      }
    });
  }

  testWidgets('What somebody types survives another window', (tester) async {
    for (final page in ['detail', 'chat&id=quill', 'project&id=guide']) {
      await studio.open(tester, 'page=$page');
      final field = find.byType(EditableText).first;
      await tester.enterText(field, 'Hang the map');
      for (final width in [1440.0, 834.0, 402.0]) {
        studio.resize(tester, width);
        await settle(tester);
        expect(
          tester
              .widgetList<EditableText>(find.byType(EditableText))
              .where((field) => field.controller.text == 'Hang the map'),
          hasLength(1),
          reason: '$page at ${width.round()}',
        );
      }
    }
  });
}
