import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui_example/looks/looks.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stint_core/stint_core.dart';
import 'package:stint_core/studio.dart';

import 'support/edition.dart';
import 'support/ends.dart';
import 'support/screen.dart';

/// What is our own on the pages: the looks that all of them can have, and the
/// edge where everything on them begins.
void main() {
  const words = StintWords();

  checkFacesAtEnds(studio);
  checkEnds(studio);

  for (final Look(:name) in Look.all) {
    testWidgets('Every page fits in the look $name', (tester) async {
      for (final width in [402.0, 1440.0]) {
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
          await studio.open(
            tester,
            'page=$page&preset=${name.toLowerCase()}',
            width: width,
          );
          expect(find.byType(StyledAppBar), findsWidgets);
          fits(tester, '$page in $name at ${width.round()}');
        }
      }
    });
  }

  testWidgets('A look can be chosen in three places', (tester) async {
    // In the settings.
    await studio.open(tester, 'page=settings', width: 402);
    BuildContext page() => tester.element(find.byType(StyledAppBar).first);
    String? look() => page().crew.c.settings.preset;
    await tester.tap(find.widgetWithText(StyledToggle, 'Print'));
    await settle(tester);
    expect(look(), 'print');
    expect(StyledTheme.of(page()).cornerRadius, 0);

    // On every page, at the side of a wide window.
    await studio.open(tester, 'page=today', width: 1440);
    await tester.tap(find.bySemanticsLabel('Look'));
    await settle(tester);
    await tester.tap(find.widgetWithText(StyledToggle, 'Bloom'));
    await settle(tester);
    expect(look(), 'bloom');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);

    // And with the search.
    await tester.tap(find.bySemanticsLabel(words.searchOrAsk));
    await settle(tester);
    await tester.enterText(find.byType(EditableText).hitTestable(), 'sketch');
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(look(), 'sketch');
  });

  testWidgets('A page begins where its title does', (tester) async {
    /// Where some words begin, also those that only begin like that.
    double startOf(Finder place, String text) {
      final words = find.descendant(
        of: place,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is RichText && widget.text.toPlainText().startsWith(text),
        ),
      );
      return tester.getTopLeft(words.hitTestable().first).dx;
    }

    for (final width in [402.0, 834.0, 1440.0, 1920.0, 2560.0]) {
      double? edge;
      for (final (page, title, first) in [
        ('today', words.today, words.needsYou),
        ('tasks&layout=list', words.tasks, words.thisWeek),
        ('projects', words.projects, words.delivered),
        ('team', words.projects, words.people),
        ('time', words.time, 'Nov'),
        ('report', words.time, 'Nov'),
        ('settings', words.settings, words.display),
      ]) {
        await studio.open(tester, 'page=$page', width: width, height: 1600);
        final start = startOf(find.byType(StyledAppBar), title);
        expect(
          startOf(find.byType(StyledScaffold), first),
          // There is a button before it that goes back from there.
          page == 'settings' && width == 402 ? 20 : start,
          reason: '$page at ${width.round()}',
        );
        // So nothing moves from one page to the next one.
        if (page == 'settings' && width == 402) continue;
        expect(start, edge ??= start, reason: '$page at ${width.round()}');
      }
    }
  });

  testWidgets('Two times are beside each other if they fit', (tester) async {
    for (final (width, scale, fit) in [
      (402.0, 1, true),
      (320.0, 2, false),
      (1440.0, 1, true),
    ]) {
      await studio.open(tester, 'page=time&scale=$scale', width: width);
      tester.element(find.byType(StyledAppBar).first).host.addTime().ignore();
      await settle(tester);
      final reason = '${width.round()}, and letters $scale times as large';
      final [from, to] = [
        for (final field in find.byType(StyledTimePicker).evaluate())
          tester.getRect(find.byWidget(field.widget)),
      ];
      final date = tester.getRect(find.byType(StyledDatePicker));
      final space = from.top - date.bottom;
      expect(space, greaterThan(8), reason: reason);
      if (fit) {
        expect(to.top, from.top, reason: reason);
        expect(to.left, greaterThan(from.right + 8), reason: reason);
        expect(to.right, date.right, reason: reason);
      } else {
        expect(to.top - from.bottom, space, reason: reason);
        expect(from.width, date.width, reason: reason);
      }
    }
  });

  testWidgets('The time of a reminder comes and goes smoothly', (tester) async {
    await studio.open(tester, 'page=detail', width: 402, height: 1600);
    final time = find.byType(StyledTimePicker);
    final toggle = find.bySemanticsLabel(words.reminder);
    final below = find.text(words.createdBy);
    final place = tester.getRect(toggle);
    expect(time, findsOneWidget);
    for (final isThere in [false, true]) {
      final before = tester.getTopLeft(below).dy;
      await tester.tap(toggle);
      final film = [before];
      for (var frame = 0; frame < 60; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        film.add(tester.getTopLeft(below).dy);
      }
      expect(time, isThere ? findsOneWidget : findsNothing);
      expect(tester.getRect(toggle), place);
      final way = (film.last - film.first).abs();
      expect(way, greaterThan(60));
      for (var i = 1; i < film.length; i++) {
        expect((film[i] - film[i - 1]).abs(), lessThan(way * 0.3));
      }
    }
  });

  testWidgets('What is said about an agent is in line', (tester) async {
    for (final width in [402.0, 1440.0]) {
      await studio.open(tester, 'page=chat&id=tally', width: width);
      await tester.tap(find.text(words.aboutIt).first);
      await settle(tester);
      final starts = [
        for (final text in ['Adds up the hours', words.mayDo('Tally')])
          tester.getTopLeft(find.textContaining(text)).dx,
      ];
      expect(starts.first, starts.last, reason: '${width.round()}');
      // What it did is in one box, and not in two.
      expect(
        find.ancestor(
          of: find.byType(StyledDisclosure).first,
          matching: find.byType(StyledCard),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('Only an answer that waits for Maya has the color of the app', (
    tester,
  ) async {
    await studio.open(tester, 'page=today', width: 1440, height: 1600);
    final accent = StyledTheme.of(
      tester.element(find.byType(StyledAppBar).first),
    ).accentColor!;
    final filled = [
      for (final button in find.byType(StyledButton).evaluate())
        if (tester
            .widgetList<StyledContainer>(
              find.descendant(
                of: find.byElementPredicate((element) => element == button),
                matching: find.byType(StyledContainer),
              ),
            )
            .any((box) => box.style.color == accent))
          if ((button.widget as StyledButton).child case Text(:final data))
            data,
    ];
    expect(filled, [words.sendNow, words.keep, words.saveBoth]);
  });
}
