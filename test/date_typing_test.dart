import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/typing.dart';

void main() {
  final old = DateTime(2025, 3, 15, 9, 45);
  final day = DateTime(2026, 6, 20), late = DateTime(2026, 6, 20, 18, 30);

  /// A field that has the focus and keeps what somebody types, in a language.
  Future<void> show<T>(
    WidgetTester tester,
    T? value,
    Widget Function(T? value, ValueChanged<T?> onChanged) builder, {
    String language = 'en',
  }) async {
    await tester.showIn(
      language,
      Keeper<T?>(value, key: UniqueKey(), builder: builder),
      app,
    );
    if (tester.focusedPart == null) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
  }

  StyledDatePicker date(DateTime? value, ValueChanged<DateTime?> onChanged) =>
      StyledDatePicker(value: value, onChanged: onChanged, autofocus: true);

  StyledDateTimePicker both(
    DateTime? value,
    ValueChanged<DateTime?> onChanged,
  ) =>
      StyledDateTimePicker(value: value, onChanged: onChanged, autofocus: true);

  /// Types something with the keyboard of a phone, which only says what is in
  /// the text after each key.
  Future<void> typeOnPhone(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      final now = tester.testTextInput.editingState!['text']! as String;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: '$now$digit',
          selection: TextSelection.collapsed(offset: now.length + 1),
        ),
      );
      await tester.pumpAndSettle();
    }
  }

  testWidgets('A date can be typed over another one', (tester) async {
    for (final value in [null, old]) {
      for (final text in [
        '6/20/2026',
        '06/20/2026',
        '06202026',
        '6202026',
        '06 / 20 / 2026',
        '6-20-2026',
        '06\t20\t2026',
      ]) {
        await show(tester, value, date);
        await tester.type(text);
        expect(tester.kept<DateTime?>(), day, reason: '$text over $value');
      }
    }
    // Here, the first number could still get longer.
    await show(tester, old, date);
    await tester.type('1/2/2026');
    expect(tester.kept<DateTime?>(), DateTime(2026, 1, 2));
  });

  testWidgets('A time can be typed over another one', (tester) async {
    for (final value in [null, const RawTimeOfDay(hour: 9, minute: 45)]) {
      for (final text in ['6:30 PM', '06:30 pm', '630p', '6 30 P']) {
        await show<RawTimeOfDay>(
          tester,
          value,
          (value, onChanged) => StyledTimePicker(
            value: value,
            onChanged: onChanged,
            autofocus: true,
          ),
        );
        await tester.type(text);
        expect(
          tester.kept<RawTimeOfDay?>(),
          const RawTimeOfDay(hour: 18, minute: 30),
          reason: '$text over $value',
        );
      }
    }
  });

  testWidgets('A date with a time can be typed at once', (tester) async {
    for (final value in [null, old]) {
      for (final (language, texts) in [
        ('en', ['6/20/2026 6:30 PM', '06202026630p', '06202026\t0630P']),
        ('de', ['20.06.2026 18:30', '20.6.2026, 18:30', '200620261830']),
        // Here, the day is the last part.
        ('ja', ['2026/06/20 18:30', '2026/6/20 18:30', '202606201830']),
      ]) {
        for (final text in texts) {
          await show(tester, value, both, language: language);
          await tester.type(text);
          expect(tester.kept<DateTime?>(), late, reason: '$text over $value');
        }
      }
      for (final text in ['2026/6/5 9:30', '2026/06/05 09:30', '2026650930']) {
        await show(tester, value, both, language: 'ja');
        await tester.type(text);
        expect(
          tester.kept<DateTime?>(),
          DateTime(2026, 6, 5, 9, 30),
          reason: '$text over $value',
        );
      }
    }
  });

  testWidgets('Two dates can be typed at once', (tester) async {
    for (final value in [
      null,
      RawDateRange(DateTime(2025, 3, 15), DateTime(2025, 4)),
    ]) {
      for (final text in [
        '6/20/2026 - 7/1/2026',
        '06/20/2026-07/01/2026',
        '0620202607012026',
      ]) {
        await show<RawDateRange>(
          tester,
          value,
          (value, onChanged) => StyledDateRangePicker(
            values: value,
            onChanged: onChanged,
            autofocus: true,
          ),
        );
        await tester.type(text);
        expect(
          tester.kept<RawDateRange?>(),
          RawDateRange(day, DateTime(2026, 7)),
          reason: '$text over $value',
        );
      }
    }
  });

  testWidgets('Only typing goes on from a day to the time', (tester) async {
    for (final (language, part) in [('en', '2025'), ('ja', '15')]) {
      await show(tester, old, both, language: language);
      await tester.tapAndWait(find.text(part));
      for (final (key, change) in [
        (LogicalKeyboardKey.arrowUp, 1),
        (LogicalKeyboardKey.arrowUp, 1),
        (LogicalKeyboardKey.arrowDown, -1),
      ]) {
        final before = int.parse(tester.focusedPart!);
        await tester.pressKey(key);
        expect(int.parse(tester.focusedPart!), before + change);
      }
      // Without a number, there is nothing to go on from.
      await tester.pressKey(LogicalKeyboardKey.backspace);
      final empty = tester.focusedPart;
      expect(int.tryParse(empty!), isNull);
      await tester.type(' /');
      expect(tester.focusedPart, empty);
    }
  });

  testWidgets('A tab still goes on if somebody presses it again', (
    tester,
  ) async {
    await show(tester, old, date);
    await tester.type('06');
    expect(tester.focusedPart, '15');
    await tester.type('\t');
    expect(tester.focusedPart, '15');
    await tester.type('\t');
    expect(tester.focusedPart, '2025');

    // Nobody presses this out of habit.
    await show(tester, old, date);
    await tester.type('06');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(tester.focusedPart, '06');
  });

  testWidgets('A slash still goes on after an arrow key', (tester) async {
    await show(tester, old, date);
    await tester.type('6');
    expect(tester.focusedPart, '15');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(tester.focusedPart, '06');
    await tester.type('/');
    expect(tester.focusedPart, '15');
    await tester.type('/');
    expect(tester.focusedPart, '2025');
  });

  testWidgets('The keyboard of a phone goes on to the time, too', (
    tester,
  ) async {
    await show(tester, old, both);
    await typeOnPhone(tester, '062020260630');
    expect(tester.kept<DateTime?>(), DateTime(2026, 6, 20, 6, 30));
    expect(tester.focusedPart, 'AM');
  }, variant: TargetPlatformVariant.mobile());

  group('Days that not every month has', () {
    final leap = DateTime(2024, 2, 29);

    /// Those that make it hard, as they are in shorter months, or late in one.
    final others = [
      null,
      leap,
      DateTime(2025, 3, 15),
      DateTime(2026, 2, 28),
      DateTime(2026, 4, 30),
      DateTime(2025, 12, 31),
    ];

    /// How somebody types a day in a language, with and without separators.
    List<String> textsFor(DateTime day, String language) {
      String two(int number) => '$number'.padLeft(2, '0');
      final DateTime(year: y, month: m, day: d) = day;
      return switch (language) {
        'de' => ['${two(d)}.${two(m)}.$y', '${two(d)}${two(m)}$y', '$d.$m.$y'],
        'ja' => ['$y/${two(m)}/${two(d)}', '$y${two(m)}${two(d)}', '$y/$m/$d'],
        _ => ['${two(m)}/${two(d)}/$y', '${two(m)}${two(d)}$y', '$m/$d/$y'],
      };
    }

    for (final language in ['en', 'de', 'ja']) {
      testWidgets('can be typed over all others: $language', (tester) async {
        for (final day in [
          leap,
          DateTime(2026, 3, 31),
          DateTime(2024, 12, 30),
        ]) {
          for (final value in others) {
            for (final text in textsFor(day, language)) {
              await show(tester, value, date, language: language);
              await tester.type(text);
              expect(
                tester.kept<DateTime?>(),
                day,
                reason: '$text over $value',
              );
            }
          }
        }
      });
    }

    testWidgets('can be typed in fields for more than a day', (tester) async {
      await show(tester, DateTime(2026, 4, 30, 9, 45), both, language: 'de');
      await tester.type('29.02.2024 18:30');
      expect(tester.kept<DateTime?>(), DateTime(2024, 2, 29, 18, 30));

      await show<RawDateRange>(
        tester,
        RawDateRange(DateTime(2026, 4, 3), DateTime(2026, 4, 30)),
        (value, onChanged) => StyledDateRangePicker(
          values: value,
          onChanged: onChanged,
          autofocus: true,
        ),
        language: 'de',
      );
      await tester.type('29.02.2024 - 31.03.2024');
      expect(
        tester.kept<RawDateRange?>(),
        RawDateRange(leap, DateTime(2024, 3, 31)),
      );
    });

    testWidgets('can be typed with the keyboard of a phone', (tester) async {
      for (final (language, digits, day) in [
        // It has no slashes, so somebody types all digits.
        ('en', '02292024', leap),
        ('de', '29022024', leap),
        ('de', '31032026', DateTime(2026, 3, 31)),
        ('ja', '20240229', leap),
      ]) {
        for (final value in others) {
          await show(tester, value, date, language: language);
          await typeOnPhone(tester, digits);
          expect(tester.kept<DateTime?>(), day, reason: '$digits over $value');
        }
      }
    }, variant: TargetPlatformVariant.mobile());

    testWidgets('stay there until the month is', (tester) async {
      await show(tester, DateTime(2026, 4, 30), date, language: 'de');
      await tester.type('31');
      expect(tester.parts, ['31', '04', '2026']);
      expect(tester.kept<DateTime?>(), DateTime(2026, 4, 30));
      await tester.type('03');
      expect(tester.parts, ['31', '03', '2026']);
      expect(tester.kept<DateTime?>(), DateTime(2026, 3, 31));

      // Without another month, it is the last day of this one. A screen reader
      // hears what there is to see.
      await show(tester, DateTime(2026, 4, 12), date, language: 'de');
      await tester.type('31');
      expect(tester.parts, ['31', '04', '2026']);
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(tester.parts, ['30', '04', '2026']);
      expect(tester.kept<DateTime?>(), DateTime(2026, 4, 30));
      expect(
        tester.semantics.simulatedAccessibilityTraversal().map(
          (node) => node.value,
        ),
        containsAllInOrder(['30', 'April']),
      );
    });

    testWidgets('are still there after another leap year', (tester) async {
      for (final (year, day) in [
        ('2028', DateTime(2028, 2, 29)),
        ('2026', DateTime(2026, 2, 28)),
      ]) {
        await show(tester, leap, date);
        await tester.tapOnPart(2);
        await tester.type(year);
        expect(tester.kept<DateTime?>(), day);
        expect(tester.parts, ['02', '${day.day}', year]);
      }
    });

    testWidgets('are not there for the arrow keys', (tester) async {
      await show(tester, DateTime(2026, 2, 27), date);
      await tester.tapOnPart(1);
      final days = <String?>[];
      for (var i = 0; i < 3; i++) {
        await tester.pressKey(LogicalKeyboardKey.arrowUp);
        days.add(tester.focusedPart);
      }
      expect(days, ['28', '01', '02']);
      expect(tester.kept<DateTime?>(), DateTime(2026, 2, 2));
    });
  });

  group('A year of two digits', () {
    final now = DateTime.now().year;
    String two(int year) => '${year % 100}'.padLeft(2, '0');

    /// Shows a field that takes these years, and keeps what the app hears.
    Future<List<DateTime?>> hear(
      WidgetTester tester, {
      int? firstYear,
      int? lastYear,
      DateTime? value,
      String language = 'en',
    }) async {
      final heard = <DateTime?>[];
      await show<DateTime>(
        tester,
        value,
        (value, onChanged) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StyledDatePicker(
              value: value,
              onChanged: (day) {
                heard.add(day);
                onChanged(day);
              },
              firstDate: firstYear == null ? null : DateTime(firstYear),
              lastDate: lastYear == null ? null : DateTime(lastYear, 12, 31),
              autofocus: true,
            ),
            StyledButton(
              onPressed: () => heard.add(DateTime(1)),
              child: const Text('Save'),
            ),
          ],
        ),
        language: language,
      );
      return heard;
    }

    /// What the app has heard since the year isn't the old one any more.
    Iterable<DateTime?> news(List<DateTime?> heard) =>
        heard.skipWhile((day) => day?.year == 2025);

    testWidgets('is one from around now', (tester) async {
      for (final (typed, first, last, expected) in [
        (two(now + 1), null, null, now + 1),
        (two(now + 19), null, null, now + 19),
        (two(now + 20), null, null, now - 80),
        (two(now - 41), null, null, now - 41),
        // Nobody has been born in 5 years, and nothing is due 50 years ago.
        (two(now + 5), null, now, now - 95),
        (two(now + 50), now, now + 60, now + 50),
        // There is none that the app takes. So the field says that.
        (two(now + 5), now - 2, now, now + 5),
        ('5', null, null, 2005),
        ('${now - 1}', null, null, now - 1),
        // Somebody who means the real one writes all of it.
        ('27', 1, null, 2027),
        ('0027', 1, null, 27),
        // A letter that is much older than anybody.
        ('27', 1500, 1800, 1727),
      ]) {
        final heard = await hear(tester, firstYear: first, lastYear: last);
        await tester.type('6/20/$typed\t');
        expect(heard, [DateTime(expected, 6, 20)], reason: typed);
        expect(tester.parts, ['06', '20', '$expected']);
      }
    });

    testWidgets('is there for the app as soon as nothing else can follow', (
      tester,
    ) async {
      final old = DateTime(2025, 6, 20);
      for (final (language, before) in [
        ('en', '6/20/'),
        ('de', '20.6.'),
        ('ja', ''),
      ]) {
        for (final value in [if (before.isNotEmpty) null, old]) {
          var heard = await hear(tester, value: value, language: language);
          await tester.type('${before}27');
          expect(news(heard), [DateTime(2027, 6, 20)]);
          expect(tester.parts, contains('27'));

          // But 20 can be the start of 2027.
          heard = await hear(tester, value: value, language: language);
          await tester.type('${before}2027');
          expect(news(heard), [DateTime(2027, 6, 20)]);
        }
      }
      final heard = await hear(tester);
      await typeOnPhone(tester, '062027');
      expect(heard, [DateTime(2027, 6, 20)]);
    });

    testWidgets('is there when somebody presses a button', (tester) async {
      for (final value in [null, DateTime(2025, 6, 20)]) {
        final heard = await hear(tester, value: value);
        await tester.type('6/20/20');
        expect(news(heard), isEmpty);
        await tester.tap(find.text('Save'));
        await tester.pump();
        expect(news(heard), [DateTime(2020, 6, 20), DateTime(1)]);
        // On a phone, the focus is still here.
        expect(tester.focusedPart, '20');
        await tester.type('26');
        expect(news(heard).skip(2), [DateTime(2026, 6, 20)]);
      }
    });

    testWidgets('goes away if the app has another value', (tester) async {
      for (final (value, parts) in [
        (null, ['mm', 'dd', 'yyyy']),
        (DateTime(2026, 7), ['07', '01', '2026']),
      ]) {
        await show<DateTime>(
          tester,
          null,
          (now, onChanged) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              date(now, onChanged),
              StyledButton(
                onPressed: () => onChanged(value),
                child: const Text('Reset'),
              ),
            ],
          ),
        );
        for (final text in ['6/20/27', '6/20/20', '6/20/2027']) {
          await tester.tapOnPart(0);
          await tester.type(text);
          final finger = await tester.press(find.text('Reset'));
          await tester.pump();
          expect(tester.kept<DateTime?>(), isNot(value));
          await finger.up();
          await tester.pumpAndSettle();
          expect(tester.kept<DateTime?>(), value);
          expect(tester.parts, parts, reason: '$text, then $value');
        }
      }
    });

    testWidgets('is there after the enter key', (tester) async {
      final heard = await hear(tester);
      await tester.type('6/20/20');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(heard, [DateTime(2020, 6, 20)]);
      expect(tester.parts, ['06', '20', '2020']);
    });

    testWidgets('can have a February 29', (tester) async {
      for (final (year, expected) in [
        ('28', DateTime(2028, 2, 29)),
        ('27', DateTime(2027, 2, 28)),
        // 2019 isn't a leap year.
        ('1996', DateTime(1996, 2, 29)),
      ]) {
        await hear(tester);
        await tester.type('2/29/$year\t');
        expect(tester.kept<DateTime?>(), expected);
      }
    });

    testWidgets('can be typed in fields for more than a day', (tester) async {
      await show<DateTime>(tester, null, both);
      await tester.type('6/20/26 6:30 PM');
      expect(tester.kept<DateTime?>(), late);
      await show<RawDateRange>(
        tester,
        null,
        (value, onChanged) => StyledDateRangePicker(
          values: value,
          onChanged: onChanged,
          autofocus: true,
        ),
      );
      await tester.type('6/20/26 - 7/1/27\t');
      expect(
        tester.kept<RawDateRange?>(),
        RawDateRange(day, DateTime(2027, 7)),
      );
    });
  });

  testWidgets('The app hears of an unfinished part when somebody presses '
      'something else', (tester) async {
    final heard = <DateTime?>[];
    await show<DateTime>(
      tester,
      day,
      (value, onChanged) => date(value, (day) {
        heard.add(day);
        onChanged(day);
      }),
    );
    // There is a 0 to see instead of a month.
    await tester.type('0');
    expect(heard, isEmpty);
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    expect(heard, [null]);
    await tester.type('7');
    expect(heard.skip(1), [DateTime(2026, 7, 20)]);
  });

  testWidgets('What somebody types is still there after they have scrolled', (
    tester,
  ) async {
    for (final (field, text, parts) in <(Widget, String, List<String>)>[
      (date(null, (_) {}), '12', ['12', 'dd', 'yyyy']),
      (date(null, (_) {}), '6/20/20', ['06', '20', '20']),
      (both(null, (_) {}), '6/2', ['06', '02', 'yyyy', '––', '––', '––']),
      (
        StyledTimePicker(value: null, onChanged: (_) {}, autofocus: true),
        '6',
        ['06', '––', '––'],
      ),
    ]) {
      await tester.pumpWidget(
        app(
          ListView(
            key: UniqueKey(),
            primary: false,
            children: [field, const SizedBox(height: 4000)],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.type(text);
      final before = tester.parts, focused = tester.focusedPart;
      expect(before, parts);
      expect(focused, isNotNull);
      final list = find.byType(ListView);
      await tester.drag(list, const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(find.byWidget(field).hitTestable(), findsNothing);
      await tester.drag(list, const Offset(0, 1200));
      await tester.pumpAndSettle();
      expect(tester.parts, before);
      expect(tester.focusedPart, focused);

      // Without the focus, the list doesn't have to keep it.
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      await tester.drag(list, const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(find.byWidget(field, skipOffstage: false), findsNothing);
    }
  });

  testWidgets('The app does not hear of the 0 of a number', (tester) async {
    final heard = <Object?>[];
    ValueChanged<T?> hear<T>(ValueChanged<T?> onChanged) => (value) {
      heard.add(value);
      onChanged(value);
    };
    // There is no month 0, so ui_core makes it a day in December.
    await show<DateTime>(
      tester,
      DateTime(2026, 3, 8),
      (value, onChanged) => date(value, hear(onChanged)),
    );
    await tester.type('05');
    expect(heard, [DateTime(2026, 5, 8)]);
    await tester.type('07');
    expect(heard.skip(1), [DateTime(2026, 5, 7)]);

    // On this clock, there is no hour 0 either.
    heard.clear();
    await show<RawTimeOfDay>(
      tester,
      const RawTimeOfDay(hour: 9, minute: 45),
      (value, onChanged) => StyledTimePicker(
        value: value,
        onChanged: hear(onChanged),
        autofocus: true,
      ),
    );
    await tester.type('05');
    expect(heard, [const RawTimeOfDay(hour: 5, minute: 45)]);
  });
}
