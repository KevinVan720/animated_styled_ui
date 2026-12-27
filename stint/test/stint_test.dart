import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stint_core/stint_core.dart';
import 'package:stint_styled/stint_styled.dart';

const _words = StintWords();

/// Shows the app in a window of this [width], at the page that the [query]
/// says: `page=tasks&preset=sketch`.
Future<StintRepository> _open(
  WidgetTester tester,
  String query, {
  double width = 390,
  double height = 900,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
  final repository = StintRepository(clock: () => studyMorning);
  await tester.pumpWidget(
    StintStyled(
      key: UniqueKey(),
      launch: StintLaunch.fromUri(Uri.parse('https://stint.example/?$query')),
      repository: repository,
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Future<void> _press(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool withControl = false,
}) async {
  if (withControl) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  }
  await tester.sendKeyEvent(key);
  if (withControl) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

/// The field with this [text] in it.
Finder _field(String text) => find.byWidgetPredicate(
  (widget) => widget is EditableText && widget.controller.text == text,
);

/// The space that all texts take together that somebody can see in a [place].
Rect _textsIn(Finder place) => find
    .descendant(of: place, matching: find.byType(RichText))
    .hitTestable()
    .evaluate()
    .map((text) => text.renderObject! as RenderBox)
    .where((text) => !text.size.isEmpty)
    .map(
      (text) => MatrixUtils.transformRect(
        text.getTransformTo(null),
        Offset.zero & text.size,
      ),
    )
    .reduce((a, b) => a.expandToInclude(b));

StyledThemeData _themeOf(WidgetTester tester) =>
    StyledTheme.of(tester.element(find.byType(StyledAppBar).first));

void main() {
  for (final look in ['plain', 'round', 'soft', 'print', 'cut', 'sketch']) {
    testWidgets('Every page fits in $look', (tester) async {
      for (final width in [390.0, 1440.0]) {
        for (final page in [
          'today',
          'tasks',
          'tasks&layout=table&status=done',
          'detail',
          'comments',
          'time',
          'report',
          'settings',
          'projects',
          'project',
          'team',
        ]) {
          for (final options in ['', '&theme=dark&lang=ar&scale=2']) {
            await _open(
              tester,
              'page=$page&preset=$look$options',
              width: width,
            );
            expect(tester.takeException(), isNull, reason: '$page$options');
          }
        }
      }
    });
  }

  testWidgets('A new look moves everything, wherever somebody is', (
    tester,
  ) async {
    await _open(tester, 'page=today&preset=round', width: 1440);
    final before = _themeOf(tester);
    await _press(tester, LogicalKeyboardKey.keyK, withControl: true);
    await tester.enterText(find.byType(EditableText).last, 'sketch');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    // What happens on the way there is in looks_test.dart.
    await tester.pump();
    await tester.pumpAndSettle();
    expect(_themeOf(tester).accentColor, isNot(before.accentColor));
    expect(find.text(_words.greeting), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A window can get wider and narrower again', (tester) async {
    for (final page in ['today', 'detail', 'project', 'time', 'settings']) {
      await _open(tester, 'page=$page');
      for (final width in [1440.0, 390.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: '$page at $width');
      }
    }
  });

  testWidgets('Today fits in every language', (tester) async {
    for (final language in ['en', 'es', 'zh', 'ar']) {
      for (final width in [360.0, 600.0, 840.0, 1024.0, 1280.0, 1440.0]) {
        for (final scale in [1.0, 1.5]) {
          final options = 'lang=$language&scale=$scale';
          await _open(tester, 'page=today&$options', width: width);
          expect(tester.takeException(), isNull, reason: '$options at $width');
        }
      }
    }
  });

  testWidgets('The line below a tab moves over to the team', (tester) async {
    for (final width in [390.0, 700.0, 1440.0, 2000.0]) {
      await _open(tester, 'page=projects', width: width);
      final tabs = find.byType(StyledTabBar);
      final before = tester.element(tabs), place = tester.getRect(tabs);
      await tester.tap(find.text(_words.team).last);
      await tester.pumpAndSettle();
      expect(find.text(_words.text(team.first.name)), findsWidgets);
      expect(tester.element(tabs), same(before), reason: 'at $width');
      expect(tester.getRect(tabs), place, reason: 'at $width');
    }
  });

  testWidgets('The words at the side are right below each other', (
    tester,
  ) async {
    for (final look in ['plain', 'print', 'sketch']) {
      for (final language in ['en', 'ar']) {
        await _open(
          tester,
          'page=today&preset=$look&lang=$language',
          width: 1440,
        );
        final isMirrored = language == 'ar';
        double startOf(Finder it) => isMirrored
            ? 1440 - tester.getRect(it).right
            : tester.getRect(it).left;
        final words = StintWords(
          isMirrored ? StintLanguage.ar : StintLanguage.en,
        );
        final line = startOf(find.text(words.place(Place.settings)));
        for (final text in [
          find.text(words.place(Place.tasks)),
          find.text('Stint'),
          find.descendant(
            of: find.byType(StyledPopover),
            matching: find.byType(Text),
          ),
        ]) {
          expect(startOf(text.first), moreOrLessEquals(line, epsilon: 0.5));
        }
      }
    }
  });

  testWidgets('In a very wide window, a page stays in the middle', (
    tester,
  ) async {
    for (final MapEntry(key: page, value: widest) in {
      'today': 1200.0,
      'tasks&layout=table': 1200.0,
      'detail': 760.0,
      'project': 760.0,
      'time': 1200.0,
      'report': 1200.0,
      'settings': 760.0,
    }.entries) {
      for (final width in [1920.0, 2560.0]) {
        for (final language in ['en', 'ar']) {
          await _open(tester, 'page=$page&lang=$language', width: width);
          final pane = find.byWidgetPredicate(
            (widget) =>
                widget is StintPane &&
                widget.kind ==
                    (page == 'detail' || page == 'project'
                        ? StintPaneKind.detail
                        : StintPaneKind.body),
          );
          final space = tester.getRect(pane), all = _textsIn(pane);
          final reason = '$page, $language: $all in $space';
          expect(all.width, lessThanOrEqualTo(widest), reason: reason);
          final (left, right) = (
            all.left - space.left,
            space.right - all.right,
          );
          expect((left - right).abs(), lessThan(80), reason: reason);
        }
      }
    }
  });

  testWidgets('What somebody types survives a wider window', (tester) async {
    final repository = await _open(tester, 'page=detail');
    await tester.enterText(_field('Proof the studio map'), 'Hang the map');
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(_field('Hang the map'), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.keyS, withControl: true);
    expect(repository.snapshot.tasks.first.title.$1, 'Hang the map');
    expect(find.text(_words.saved), findsOneWidget);
  });

  testWidgets('A message is beside what it is about', (tester) async {
    Rect pane(StintPaneKind kind) => tester.getRect(
      find.byWidgetPredicate((it) => it is StintPane && it.kind == kind),
    );
    double middleOf(String text) => tester.getCenter(find.text(text)).dx;

    Future<void> delete() async {
      await tester.tap(
        find
            .descendant(
              of: find.byType(StyledListTile),
              matching: find.byType(StyledMenuButton),
            )
            .hitTestable()
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(_words.delete));
      await tester.pumpAndSettle();
      expect(find.text(_words.undo), findsOneWidget);
    }

    for (final width in [390.0, 700.0, 1024.0, 1440.0]) {
      await _open(tester, 'page=detail', width: width);
      await tester.enterText(_field('Proof the studio map'), 'Hang the map');
      await tester.pumpAndSettle();
      await _press(tester, LogicalKeyboardKey.keyS, withControl: true);
      final detail = pane(StintPaneKind.detail);
      final isBeside = width > 1000;
      expect(
        middleOf(_words.saved),
        isBeside
            ? inInclusiveRange(detail.left + 100, detail.right - 100)
            : closeTo(width / 2, 60),
        reason: 'at $width',
      );
      await _open(tester, 'page=tasks', width: width);
      await delete();
      final list = pane(StintPaneKind.list);
      expect(
        middleOf(_words.deleted),
        inInclusiveRange(list.left, list.right),
        reason: 'at $width',
      );
    }
  });

  testWidgets('Nobody loses what they typed', (tester) async {
    final repository = await _open(tester, 'page=detail');
    String title() => repository.snapshot.tasks.first.title.$1;
    final before = title();
    await tester.enterText(_field(before), 'Hang the map');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_words.leaveMessage), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.text(_words.leaveMessage), findsNothing);
    expect(_field('Hang the map'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text(_words.save).last);
    await tester.pumpAndSettle();
    expect(title(), 'Hang the map');
  });

  testWidgets('The timer runs, stops, and starts with another task', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 960);
    addTearDown(tester.view.reset);
    var now = studyMorning;
    final repository = StintRepository(clock: () => now);
    await tester.pumpWidget(StintStyled(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('01:42:00'), findsOneWidget);
    now = now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('01:42:02'), findsOneWidget);

    await tester.tap(find.text(_words.switchTask));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).last, 'walking route');
    await tester.pumpAndSettle();
    await _press(tester, LogicalKeyboardKey.enter);
    expect(repository.snapshot.timer?.taskId, 'ST-102');

    await tester.tap(find.text(_words.stopTimer));
    await tester.pumpAndSettle();
    expect(repository.snapshot.timer, isNull);
  });

  testWidgets('A row of the plan is one checkbox', (tester) async {
    final semantics = tester.ensureSemantics();
    final repository = await _open(tester, 'page=today', height: 2400);
    bool isDone() => repository.snapshot.tasks
        .singleWhere((task) => task.id == 'ST-102')
        .done;
    final row = find.byKey(const ValueKey('plan-ST-102'));
    expect(isDone(), isFalse);
    await tester.tap(
      find.descendant(of: row, matching: find.text('Edit the walking route')),
    );
    await tester.pumpAndSettle();
    expect(isDone(), isTrue);
    expect(
      tester.getSemantics(row),
      isSemantics(hasCheckedState: true, isChecked: true, hasTapAction: true),
    );
    semantics.dispose();
  });
}
