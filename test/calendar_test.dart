import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';

void main() {
  final today = DateTime(2026, 7, 9);

  /// The boxes of the days, from the first one to the last one.
  List<Part> days(WidgetTester tester) => [
    for (final part in tester.widgetList<Part>(find.byType(Part)))
      if (part.look.width != null && part.child != null) part,
  ];

  /// The box of the first day with this number.
  Part dayOf(WidgetTester tester, String number) => tester.widget(
    find
        .ancestor(of: find.text(number).first, matching: find.byType(Part))
        .first,
  );

  /// The number of a day.
  String numberOf(WidgetTester tester, Part day) => tester
      .widget<Text>(
        find.descendant(of: find.byWidget(day), matching: find.byType(Text)),
      )
      .data!;

  /// The numbers of the days that are in this state.
  List<String> daysThatAre(WidgetTester tester, WidgetState state) => [
    for (final day in days(tester))
      if (day.states.contains(state)) numberOf(tester, day),
  ];

  List<String> chosen(WidgetTester tester) =>
      daysThatAre(tester, WidgetState.selected);

  /// What a screen reader calls a day in July 2026.
  Finder named(String day) =>
      find.bySemanticsLabel(RegExp('^[A-Za-z]+, $day, 2026'));

  /// All of that name.
  String heard(WidgetTester tester, String day) =>
      tester.heard(RegExp(' $day, 2026')).getSemanticsData().label;

  Future<void> tapOn(WidgetTester tester, String day) async {
    await tester.tap(named(day));
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String button) async {
    await tester.tap(find.bySemanticsLabel(button));
    await tester.pumpAndSettle();
  }

  group('StyledCalendar', () {
    Widget calendar({
      DateTime? value,
      DateTime? firstDate,
      DateTime? lastDate,
      bool Function(DateTime day)? isDateEnabled,
      ValueChanged<DateTime>? onMonthChanged,
      FocusNode? focusNode,
      int months = 1,
      Key? key,
    }) => Keeper<DateTime?>(
      value,
      key: key,
      builder: (value, onChanged) => StyledCalendar(
        value: value,
        onChanged: onChanged,
        currentDate: today,
        firstDate: firstDate,
        lastDate: lastDate,
        isDateEnabled: isDateEnabled,
        onMonthChanged: onMonthChanged,
        focusNode: focusNode,
        months: months,
      ),
    );

    testWidgets('chooses a day', (tester) async {
      await tester.pumpWidget(app(calendar(value: DateTime(2026, 7, 17))));
      expect(find.text('July 2026'), findsOne);
      expect(chosen(tester), ['17']);
      await tapOn(tester, 'July 20');
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 20));
      expect(chosen(tester), ['20']);
    });

    testWidgets('goes to the month of a day that somebody taps on', (
      tester,
    ) async {
      final months = <DateTime>[];
      await tester.pumpWidget(app(calendar(onMonthChanged: months.add)));
      await tester.tapAt(tester.getCenter(find.text('1').last));
      await tester.pumpAndSettle();
      expect(tester.kept<DateTime?>(), DateTime(2026, 8));
      expect(find.text('August 2026'), findsOne);
      expect(months, [DateTime(2026, 8)]);
    });

    testWidgets('only shows what the app says', (tester) async {
      final log = <DateTime>[];
      Widget show(DateTime? value) => app(
        StyledCalendar(value: value, onChanged: log.add, currentDate: today),
      );
      await tester.pumpWidget(show(DateTime(2026, 7, 17)));
      await tapOn(tester, 'July 20');
      // The app doesn't want it.
      expect(log, [DateTime(2026, 7, 20)]);
      expect(chosen(tester), ['17']);

      await tester.pumpWidget(show(DateTime(2026, 9, 3, 14, 30)));
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsOne);
      expect(chosen(tester), ['3']);
      await tester.pumpWidget(show(null));
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsOne);
      expect(chosen(tester), isEmpty);
    });

    testWidgets('goes on before the app has said what it wants', (
      tester,
    ) async {
      final log = <DateTime>[];
      await tester.pumpWidget(
        app(
          StyledCalendar(
            value: DateTime(2026, 7, 17),
            onChanged: log.add,
            currentDate: today,
          ),
        ),
      );
      await tester.tap(named('July 20'));
      await tester.pump();
      // The next tap comes before the next frame.
      await tester.tap(named('July 21'));
      await tester.pumpAndSettle();
      expect(log, [DateTime(2026, 7, 20), DateTime(2026, 7, 21)]);
      expect(chosen(tester), ['17']);
    });

    testWidgets('starts with a month', (tester) async {
      Future<String> title({DateTime? value, DateTime? initialMonth}) async {
        await tester.pumpWidget(
          app(
            StyledCalendar(
              key: UniqueKey(),
              value: value,
              onChanged: (_) {},
              currentDate: today,
              initialMonth: initialMonth,
            ),
          ),
        );
        return tester
            .widget<Text>(find.textContaining(RegExp(r'^[A-Z].+ 20\d\d$')))
            .data!;
      }

      expect(await title(), 'July 2026');
      expect(await title(value: DateTime(2025, 3, 8)), 'March 2025');
      expect(await title(initialMonth: DateTime(2027, 2, 9)), 'February 2027');
      expect(
        await title(
          value: DateTime(2025, 3, 8),
          initialMonth: DateTime(2027, 2, 9),
        ),
        'February 2027',
      );
    });

    testWidgets('turns to other months', (tester) async {
      final months = <DateTime>[];
      await tester.pumpWidget(app(calendar(onMonthChanged: months.add)));
      final height = tester.getSize(find.byType(StyledCalendar)).height;
      expect(months, isEmpty);
      await press(tester, 'Next month');
      expect(find.text('August 2026'), findsOne);
      expect(find.text('July 2026'), findsNothing);
      await press(tester, 'Previous month');
      await press(tester, 'Previous month');
      expect(find.text('June 2026'), findsOne);
      expect(months, [DateTime(2026, 8), DateTime(2026, 7), DateTime(2026, 6)]);
      // August has days in six weeks, and June in five.
      expect(tester.getSize(find.byType(StyledCalendar)).height, height);
      expect(tester.kept<DateTime?>(), isNull);
    });

    testWidgets('ends with its first and its last day', (tester) async {
      await tester.pumpWidget(
        app(
          calendar(
            firstDate: DateTime(2026, 7, 6),
            lastDate: DateTime(2026, 8, 20),
          ),
        ),
      );
      for (final button in ['Previous month', 'Next month']) {
        expect(
          tester.heard(button),
          isSemantics(isButton: true, isEnabled: button == 'Next month'),
        );
      }
      await tapOn(tester, 'July 5');
      expect(tester.kept<DateTime?>(), isNull);
      await tapOn(tester, 'July 6');
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 6));
      await press(tester, 'Next month');
      await tapOn(tester, 'August 21');
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 6));
      await tapOn(tester, 'August 20');
      expect(tester.kept<DateTime?>(), DateTime(2026, 8, 20));
      expect(tester.heard('Next month'), isSemantics(isEnabled: false));
    });

    testWidgets('leaves out days that nobody can choose', (tester) async {
      await tester.pumpWidget(
        app(calendar(isDateEnabled: (day) => day.weekday < 6)),
      );
      expect(dayOf(tester, '18').states, {WidgetState.disabled});
      expect(dayOf(tester, '17').states, isEmpty);
      await tapOn(tester, 'July 18');
      expect(tester.kept<DateTime?>(), isNull);
      await tapOn(tester, 'July 17');
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 17));
      // The keyboard gets there, but can't choose it either.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(dayOf(tester, '18').states, {
        WidgetState.disabled,
        WidgetState.focused,
      });
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 17));
    });

    testWidgets('marks today and what is special about a day', (tester) async {
      Widget show(String? Function(DateTime day)? markOf) => app(
        StyledCalendar(
          value: null,
          onChanged: (_) {},
          currentDate: today,
          markOf: markOf,
        ),
      );
      await tester.pumpWidget(show(null));
      expect(tester.textStyleOf('9').fontWeight, FontWeight.w700);
      expect(tester.textStyleOf('10').fontWeight, isNot(FontWeight.w700));
      // A line for today, and a dot for anything else.
      List<Size> marksOf(String day) => [
        for (final element
            in find
                .descendant(
                  of: find.byWidget(dayOf(tester, day)),
                  matching: find.byWidgetPredicate(
                    (widget) => widget is SizedBox && (widget.height ?? 9) < 9,
                  ),
                )
                .evaluate())
          if (tester
                  .widget<StyledContainer>(
                    find
                        .ancestor(
                          of: find.byElementPredicate((it) => it == element),
                          matching: find.byType(StyledContainer),
                        )
                        .first,
                  )
                  .hidden !=
              true)
            element.size!,
      ];
      expect(marksOf('9'), [const Size(12, 2)]);
      expect(marksOf('17'), isEmpty);
      await tester.pumpWidget(
        show((day) => day.day == 9 || day.day == 17 ? 'Payday' : null),
      );
      await tester.pumpAndSettle();
      expect(marksOf('9'), [const Size(12, 2), const Size(4, 4)]);
      expect(marksOf('17'), [const Size(4, 4)]);
      expect(marksOf('18'), isEmpty);
      expect(heard(tester, 'July 9'), 'Thursday, July 9, 2026, Today, Payday');
      expect(heard(tester, 'July 17'), 'Friday, July 17, 2026, Payday');
      expect(heard(tester, 'July 18'), 'Saturday, July 18, 2026');
    });

    testWidgets('has several months beside or below each other', (
      tester,
    ) async {
      tester.resize(const Size(800, 1000));
      await tester.pumpWidget(app(calendar(months: 2)));
      Offset title(String text) => tester.getCenter(find.text(text));
      expect(title('July 2026').dy, title('August 2026').dy);
      expect(title('July 2026').dx, lessThan(title('August 2026').dx));
      // No day is there twice.
      expect(find.text('1'), findsExactly(2));
      expect(find.text('31'), findsExactly(2));
      expect(find.text('30'), findsExactly(2));
      await press(tester, 'Next month');
      expect(find.text('July 2026'), findsNothing);
      expect(find.text('September 2026'), findsOne);
      await tapOn(tester, 'September 4');
      expect(tester.kept<DateTime?>(), DateTime(2026, 9, 4));
      expect(find.text('August 2026'), findsOne);

      tester.resize(const Size(400, 1000));
      await tester.pumpAndSettle();
      expect(title('August 2026').dx, title('September 2026').dx);
      expect(title('August 2026').dy, lessThan(title('September 2026').dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('works with the keyboard', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        app(calendar(value: DateTime(2026, 7, 17), focusNode: node)),
      );
      node.requestFocus();
      await tester.pumpAndSettle();
      for (final (key, day) in [
        (LogicalKeyboardKey.arrowRight, '18'),
        (LogicalKeyboardKey.arrowDown, '25'),
        (LogicalKeyboardKey.arrowLeft, '24'),
        (LogicalKeyboardKey.arrowUp, '17'),
        (LogicalKeyboardKey.home, '12'),
        (LogicalKeyboardKey.end, '18'),
      ]) {
        await tester.pressKey(key);
        expect(daysThatAre(tester, WidgetState.focused), [day]);
      }
      await tester.pressKey(LogicalKeyboardKey.pageDown);
      expect(find.text('August 2026'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.kept<DateTime?>(), DateTime(2026, 8, 18));
      await tester.pressKey(LogicalKeyboardKey.pageUp);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 18));
    });

    testWidgets('comes after its arrows for the tab key', (tester) async {
      final before = FocusNode(), days = FocusNode();
      addTearDown(before.dispose);
      addTearDown(days.dispose);
      await tester.pumpWidget(
        app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Focus(focusNode: before, child: const Text('before it')),
              calendar(value: DateTime(2026, 7, 17), focusNode: days),
            ],
          ),
        ),
      );
      before.requestFocus();
      await tester.pumpAndSettle();
      for (final month in ['June 2026', 'July 2026']) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.enter);
        expect(find.text(month), findsOne);
        expect(days.hasPrimaryFocus, isFalse);
      }
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(days.hasPrimaryFocus, isTrue);
    });

    testWidgets('scrolls to the day that the keyboard is at', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            height: 220,
            child: calendar(value: DateTime(2026, 7, 2), focusNode: node),
          ),
        ),
      );
      node.requestFocus();
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byType(StyledCalendar));
      for (final day in ['9', '16', '23', '30']) {
        await tester.pressKey(LogicalKeyboardKey.arrowDown);
        expect(daysThatAre(tester, WidgetState.focused), [day]);
        final place = tester.getRect(named('July $day'));
        expect(place.top, greaterThanOrEqualTo(box.top), reason: day);
        expect(place.bottom, lessThanOrEqualTo(box.bottom), reason: day);
      }
    });

    testWidgets('is mirrored in a language from right to left', (tester) async {
      await tester.pumpWidget(
        app(
          direction: TextDirection.rtl,
          StyledCalendar(
            value: DateTime(2026, 7, 14),
            onChanged: (_) {},
            currentDate: today,
            autofocus: true,
          ),
        ),
      );
      double x(Finder finder) => tester.getCenter(finder).dx;
      expect(x(find.text('13')), greaterThan(x(find.text('14'))));
      expect(
        x(find.bySemanticsLabel('Previous month')),
        greaterThan(x(find.bySemanticsLabel('Next month'))),
      );
      await tester.pressKey(LogicalKeyboardKey.arrowLeft);
      expect(dayOf(tester, '15').states, contains(WidgetState.focused));
    });

    testWidgets('speaks the language of the app', (tester) async {
      Future<void> show(String language) => tester.pumpWidget(
        app(
          Localizations.override(
            context: tester.element(find.byType(Placeholder)),
            locale: Locale(language),
            delegates: const [RawWidgetsLocalizations.delegate],
            child: StyledCalendar(
              value: null,
              onChanged: (_) {},
              currentDate: today,
            ),
          ),
        ),
      );
      List<String> texts() => [
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          text.data!,
      ];
      await tester.pumpWidget(app(const Placeholder()));
      await show('de');
      await tester.pump();
      expect(texts().take(8), [
        'Juli 2026',
        ...['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'],
      ]);
      // The first of July 2026 is a Wednesday.
      expect(texts().skip(8).take(4), ['29', '30', '1', '2']);

      await tester.pumpWidget(app(const Placeholder()));
      await show('fa');
      await tester.pump();
      expect(texts().first, contains('۲۰۲۶'));
      // There, a week starts on a Saturday.
      expect(texts().skip(8).take(5), ['۲۷', '۲۸', '۲۹', '۳۰', '۱']);
    });

    testWidgets('tells a screen reader everything once', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(calendar(value: DateTime(2026, 7, 17))));
      final heard = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.getSemanticsData().label,
      ];
      expect(heard.where((name) => name.contains('July 2026')), hasLength(1));
      expect(heard.where((name) => name.contains('17')), hasLength(1));
      expect(heard, hasLength(3 + 31));
      expect(
        tester.heard(RegExp('July 17')),
        isSemantics(
          label: 'Friday, July 17, 2026',
          isButton: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.heard(RegExp('July 18')),
        isSemantics(isButton: true, isSelected: false),
      );
      semantics.dispose();
    });

    testWidgets('tells a screen reader which months there are', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final (months, names, later) in [
        (1, 'July 2026', 'August 2026'),
        (2, 'July 2026\nAugust 2026', 'August 2026\nSeptember 2026'),
      ]) {
        await tester.pumpWidget(
          app(calendar(key: UniqueKey(), months: months)),
        );
        // It is a live region, so somebody also hears it after a tap on the
        // arrow.
        Matcher isTitle() => isSemantics(
          isLiveRegion: true,
          // In a browser, this would be the header of the whole page.
          isHeader: !kIsWeb,
          isFocusable: true,
        );
        expect(tester.heard(names), isTitle());
        await press(tester, 'Next month');
        expect(tester.heard(later), isTitle());
      }
      semantics.dispose();
    });

    testWidgets('tells a screen reader one month after the other', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.resize(const Size(1200, 800));
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          app(direction: direction, calendar(key: UniqueKey(), months: 2)),
        );
        final heard = [
          for (final node in tester.semantics.simulatedAccessibilityTraversal())
            ?RegExp(r'(July|August) (\d+),')
                .firstMatch(node.getSemanticsData().label),
        ];
        expect(
          [for (final day in heard) (day[1], day[2])],
          [
            for (final month in ['July', 'August'])
              for (var day = 1; day <= 31; day++) (month, '$day'),
          ],
        );
      }
      semantics.dispose();
    });

    testWidgets('is disabled without a callback', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        app(
          StyledCalendar(
            value: DateTime(2026, 7, 17),
            onChanged: null,
            currentDate: today,
            focusNode: node,
          ),
        ),
      );
      expect(tester.lookIn(find.byType(StyledCalendar)).opacity, 0.4);
      // It isn't pale twice.
      expect(dayOf(tester, '18').look.opacity ?? 1, 1);
      expect(tester.heard('Next month'), isSemantics(isEnabled: false));
      await press(tester, 'Next month');
      expect(find.text('July 2026'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(node.hasFocus, isFalse);
    });

    testWidgets('can change while somebody uses it', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      final log = <DateTime>[];
      Widget show({DateTime? lastDate, int months = 1, bool isUsed = true}) =>
          app(
            StyledCalendar(
              value: DateTime(2026, 7, 17),
              onChanged: isUsed ? log.add : null,
              currentDate: today,
              lastDate: lastDate,
              months: months,
              focusNode: node,
            ),
          );
      await tester.pumpWidget(show());
      node.requestFocus();
      await tester.pump();
      await tester.pressKey(LogicalKeyboardKey.pageDown);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(find.text('August 2026'), findsOne);
      // It stays where it is, and the keyboard, too.
      await tester.pumpWidget(show(lastDate: DateTime(2026, 9, 9)));
      await tester.pumpAndSettle();
      expect(find.text('August 2026'), findsOne);
      expect(dayOf(tester, '18').states, contains(WidgetState.focused));
      // Here, there is no August any more.
      await tester.pumpWidget(show(lastDate: DateTime(2026, 7, 20)));
      await tester.pumpAndSettle();
      expect(find.text('July 2026'), findsOne);
      tester.resize(const Size(1000, 800));
      await tester.pumpWidget(show(months: 3));
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsOne);
      // It goes away in the middle of a turn.
      await tester.tap(find.bySemanticsLabel('Next month'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(show(months: 3, isUsed: false));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(app(const Text('gone')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('has a style for each of its parts', (tester) async {
      await tester.pumpWidget(
        app(
          StyledCalendar(
            value: DateTime(2026, 7, 17),
            onChanged: (_) {},
            currentDate: today,
            style: const Style(color: yellow),
            titleStyle: const Style(textStyle: TextStyle(color: red)),
            weekdayStyle: const Style(textStyle: TextStyle(color: green)),
            dayStyle: const Style(
              textStyle: TextStyle(color: blue),
              selected: Style(color: red),
            ),
          ),
        ),
      );
      expect(tester.lookIn(find.byType(StyledCalendar)).color, yellow);
      expect(tester.textStyleOf('July 2026').color, red);
      expect(tester.textStyleOf('Mo').color, green);
      expect(tester.textStyleOf('15').color, blue);
      expect(dayOf(tester, '17').look.color, red);
    });

    testWidgets('moves to another month, or only fades', (tester) async {
      // Whether the 15 of the old month is still where it was, after a while.
      Future<bool> stays() async {
        await tester.pumpWidget(
          app(
            StyledCalendar(
              key: UniqueKey(),
              value: null,
              onChanged: (_) {},
              currentDate: today,
            ),
          ),
        );
        final place = tester.getCenter(find.text('15'));
        await tester.tap(find.bySemanticsLabel('Next month'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        final places = [
          for (final element in find.text('15').evaluate())
            tester.getCenter(find.byWidget(element.widget)),
        ];
        expect(places, hasLength(2));
        await tester.pumpAndSettle();
        expect(find.text('15'), findsOne);
        return places.any((now) => (now - place).distance < 0.01);
      }

      expect(await stays(), isFalse);
      tester.wantLessMotion();
      expect(await stays(), isTrue);
    });
  });

  group('StyledCalendar.range', () {
    final holiday = RawDateRange(DateTime(2026, 7, 7), DateTime(2026, 7, 21));

    Widget range(
      RawDateRange? values, {
      ValueChanged<RawDateRange>? onChanged,
    }) => Keeper<RawDateRange?>(
      values,
      builder: (values, keep) => StyledCalendar.range(
        values: values,
        onChanged: (values) {
          keep(values);
          onChanged?.call(values);
        },
        currentDate: today,
      ),
    );

    /// The first and the last day of what is yellow, in each week.
    List<(String, String)> connected(WidgetTester tester) {
      final result = <(String, String)>[];
      for (final element in find.byType(StyledContainer).evaluate()) {
        final band = element.widget as StyledContainer;
        if (band.style.color != yellow || band.hidden == true) continue;
        final place = tester.getRect(find.byWidget(band));
        final inside = [
          for (final day in days(tester))
            if (place.contains(tester.getCenter(find.byWidget(day))))
              numberOf(tester, day),
        ];
        result.add((inside.first, inside.last));
      }
      return result;
    }

    testWidgets('chooses the first and the last day', (tester) async {
      final log = <RawDateRange>[];
      await tester.pumpWidget(app(range(holiday, onChanged: log.add)));
      expect(chosen(tester), ['7', '21']);
      await tapOn(tester, 'July 10');
      // The app has to wait for the second one.
      expect(log, isEmpty);
      expect(chosen(tester), ['10']);
      await tapOn(tester, 'July 14');
      expect(log, [RawDateRange(DateTime(2026, 7, 10), DateTime(2026, 7, 14))]);
      expect(chosen(tester), ['10', '14']);

      // An earlier day is the first one.
      await tapOn(tester, 'July 20');
      await tapOn(tester, 'July 16');
      await tapOn(tester, 'July 16');
      expect(
        log.last,
        RawDateRange(DateTime(2026, 7, 16), DateTime(2026, 7, 16)),
      );
      expect(chosen(tester), ['16']);
    });

    testWidgets('keeps the first day while the page changes', (tester) async {
      Widget show(RawDateRange? values) => app(
        StyledCalendar.range(
          values: values,
          onChanged: (_) {},
          currentDate: today,
        ),
      );
      await tester.pumpWidget(show(holiday));
      await tapOn(tester, 'July 10');
      await tester.pumpWidget(show(holiday));
      await tester.pumpAndSettle();
      expect(chosen(tester), ['10']);
      // The app has another idea.
      await tester.pumpWidget(show(null));
      await tester.pumpAndSettle();
      expect(chosen(tester), isEmpty);
    });

    testWidgets('goes on before the app has said what it wants', (
      tester,
    ) async {
      final log = <RawDateRange>[];
      await tester.pumpWidget(
        app(
          StyledCalendar.range(
            values: holiday,
            onChanged: log.add,
            currentDate: today,
          ),
        ),
      );
      final mouse = await tester.hover(named('July 10'));
      await tapOn(tester, 'July 10');
      await tester.tap(named('July 14'));
      await tester.pump();
      // The mouse and the next tap come before the next frame.
      await mouse.moveTo(tester.getCenter(named('July 16')));
      await tester.tap(named('July 17'));
      await tester.pumpAndSettle();
      expect(log, [RawDateRange(DateTime(2026, 7, 10), DateTime(2026, 7, 14))]);
      expect(chosen(tester), ['17']);
    });

    testWidgets('connects the days, also below a mouse', (tester) async {
      await tester.pumpWidget(
        app(
          StyledCalendar.range(
            values: holiday,
            onChanged: (_) {},
            currentDate: today,
            rangeStyle: const Style(color: yellow),
          ),
        ),
      );
      expect(connected(tester), [('7', '11'), ('12', '18'), ('19', '21')]);
      await tapOn(tester, 'July 14');
      expect(connected(tester), isEmpty);
      await tester.hover(find.text('16'));
      expect(connected(tester), [('14', '16')]);
    });

    testWidgets('connects days of any shape', (tester) async {
      for (final shape in const <ShapeBorder>[
        CircleBorder(),
        StadiumBorder(),
        StarShapeBorder(corners: 8, insetFraction: 0.25),
        BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ]) {
        await tester.pumpWidget(
          app(
            StyledCalendar.range(
              values: holiday,
              onChanged: (_) {},
              currentDate: today,
              dayStyle: Style(shape: shape),
              rangeStyle: const Style(color: yellow),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final bars = [
          for (final element in find.byType(StyledContainer).evaluate())
            if (element.widget case final StyledContainer bar
                when bar.style.color == yellow && bar.hidden != true)
              bar,
        ];
        expect(bars, hasLength(3));
        for (final bar in bars) {
          final place = tester.getRect(find.byWidget(bar));
          final outline = bar.style.shape!.getOuterPath(place);
          for (final part in [0.1, 0.3, 0.5, 0.7, 0.9]) {
            expect(
              outline.contains(
                Offset(place.left + place.width * part, place.center.dy),
              ),
              isTrue,
              reason: '$shape',
            );
          }
        }
      }
    });

    testWidgets('connects the days where they are', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper<RawDateRange?>(
            null,
            builder: (values, onChanged) => StyledCalendar.range(
              values: values,
              onChanged: onChanged,
              currentDate: today,
              rangeStyle: const Style(color: yellow),
            ),
          ),
        ),
      );
      await tapOn(tester, 'July 14');
      await tester.tap(named('July 16'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(connected(tester), [('14', '16')]);
    });

    testWidgets('tells a screen reader where it starts and ends', (
      tester,
    ) async {
      await tester.pumpWidget(app(range(holiday)));
      expect(heard(tester, 'July 7'), 'Tuesday, July 7, 2026, Start Date');
      expect(heard(tester, 'July 21'), 'Tuesday, July 21, 2026, End Date');
      expect(tester.heard(RegExp('July 9,')), isSemantics(isSelected: true));
      expect(tester.heard(RegExp('July 22,')), isSemantics(isSelected: false));
    });

    testWidgets('works with the keyboard', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper<RawDateRange?>(
            holiday,
            builder: (values, onChanged) => StyledCalendar.range(
              values: values,
              onChanged: onChanged,
              currentDate: today,
              autofocus: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(
        tester.kept<RawDateRange?>(),
        RawDateRange(DateTime(2026, 7, 8), DateTime(2026, 7, 15)),
      );
    });
  });
}
