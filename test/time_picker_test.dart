import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawPicker;

import 'support/app.dart';
import 'support/typing.dart';

void main() {
  const alarm = RawTimeOfDay(hour: 9, minute: 30);
  final wheels = find.byType(RawPicker);

  /// What is in the middle of the wheels. It also has to look like that.
  List<String> middle(WidgetTester tester) {
    final center = tester.getCenter(wheels).dy;
    final result = [
      for (final text in tester.widgetList<Text>(
        find.descendant(of: wheels, matching: find.byType(Text)),
      ))
        if ((tester.getCenter(find.byWidget(text)).dy - center).abs() < 18)
          text.data!,
    ];
    expect(tester.chosenIn(wheels), result);
    return result;
  }

  /// A row of one of the wheels, from the left to the right.
  Finder row(int wheel, String text) => find.descendant(
    of: find
        .descendant(of: wheels, matching: find.byType(ListWheelScrollView))
        .at(wheel),
    matching: find.text(text),
  );

  group('StyledTimePicker', () {
    Widget field({
      RawTimeOfDay? value,
      bool? alwaysUse24HourFormat,
      int minuteInterval = 1,
      RawTimeOfDay? initialTime,
      StyledThemeData? theme,
      TextDirection direction = TextDirection.ltr,
    }) => app(
      theme: theme,
      direction: direction,
      Keeper<RawTimeOfDay?>(
        value,
        builder: (value, onChanged) => StyledTimePicker(
          labelText: 'Alarm',
          value: value,
          onChanged: onChanged,
          alwaysUse24HourFormat: alwaysUse24HourFormat,
          minuteInterval: minuteInterval,
          initialTime: initialTime,
        ),
      ),
    );

    Future<void> open(WidgetTester tester) =>
        tester.tapAndWait(find.bySemanticsLabel('Select time'));
    Future<void> takeIt(WidgetTester tester) =>
        tester.tapAndWait(find.text('OK'));

    testWidgets('can be typed, part by part', (tester) async {
      await tester.pumpWidget(field());
      expect(tester.parts, ['––', '––', '––']);
      await tester.tapAndWait(find.text('––').first);
      await tester.type('930');
      expect(tester.kept<RawTimeOfDay?>(), isNull);
      await tester.type('p');
      expect(tester.parts, ['09', '30', 'PM']);
      expect(
        tester.kept<RawTimeOfDay?>(),
        const RawTimeOfDay(hour: 21, minute: 30),
      );
      await tester.pressKey(LogicalKeyboardKey.backspace);
      expect(tester.kept<RawTimeOfDay?>(), isNull);
    });

    testWidgets('has as many hours as the device or the app wants', (
      tester,
    ) async {
      Widget show({bool? alwaysUse24HourFormat}) => app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: StyledTimePicker(
              value: const RawTimeOfDay(hour: 21, minute: 5),
              onChanged: (_) {},
              alwaysUse24HourFormat: alwaysUse24HourFormat,
            ),
          ),
        ),
      );
      await tester.pumpWidget(show());
      expect(tester.parts, ['21', '05']);
      await open(tester);
      expect(middle(tester), ['21', '05']);
      await tester.pumpWidget(show(alwaysUse24HourFormat: false));
      await tester.pumpAndSettle();
      expect(tester.parts, ['09', '05', 'PM']);
      expect(middle(tester), ['9', '05', 'PM']);
    });

    testWidgets('opens wheels, which wait for an OK', (tester) async {
      await tester.pumpWidget(field(value: alarm));
      await open(tester);
      expect(middle(tester), ['9', '30', 'AM']);
      await tester.tapAndWait(row(0, '10'));
      await tester.tapAndWait(row(1, '29'));
      await tester.tapAndWait(row(2, 'PM'));
      expect(middle(tester), ['10', '29', 'PM']);
      expect(tester.kept<RawTimeOfDay?>(), alarm);
      await takeIt(tester);
      expect(wheels, findsNothing);
      expect(
        tester.kept<RawTimeOfDay?>(),
        const RawTimeOfDay(hour: 22, minute: 29),
      );
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('closes without a choice', (tester) async {
      await tester.pumpWidget(field(value: alarm));
      for (final close in [
        () => tester.tap(find.text('Cancel')),
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () => tester.tapAt(const Offset(5, 5)),
      ]) {
        await open(tester);
        await tester.tapAndWait(row(0, '10'));
        await close();
        await tester.pumpAndSettle();
        expect(wheels, findsNothing);
        expect(tester.kept<RawTimeOfDay?>(), alarm);
      }
      // It starts again with what there is.
      await open(tester);
      expect(middle(tester), ['9', '30', 'AM']);
    });

    testWidgets('has wheels for the keyboard', (tester) async {
      await tester.pumpWidget(field(value: alarm));
      for (var i = 0; i < 4; i++) {
        await tester.pressKey(LogicalKeyboardKey.tab);
      }
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(middle(tester), ['10', '30', 'AM']);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.type('45');
      expect(middle(tester), ['10', '45', 'AM']);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(middle(tester), ['10', '45', 'PM']);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(wheels, findsNothing);
      expect(
        tester.kept<RawTimeOfDay?>(),
        const RawTimeOfDay(hour: 22, minute: 45),
      );
    });

    testWidgets('does not close with the key that has opened it', (
      tester,
    ) async {
      await tester.pumpWidget(field(value: alarm));
      for (var i = 0; i < 4; i++) {
        await tester.pressKey(LogicalKeyboardKey.tab);
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(wheels, findsOne);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(wheels, findsOne);
    });

    testWidgets('takes what is in the middle while a wheel still turns', (
      tester,
    ) async {
      await tester.pumpWidget(field(value: alarm));
      await open(tester);
      await tester.fling(row(1, '30'), const Offset(0, -60), 800);
      await tester.pump(const Duration(milliseconds: 100));
      final minute = int.parse(middle(tester)[1]);
      expect(minute, greaterThan(30));
      await tester.tap(find.text('OK'));
      await tester.pump();
      expect(
        tester.kept<RawTimeOfDay?>(),
        RawTimeOfDay(hour: 9, minute: minute),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('stops at a row', (tester) async {
      await tester.pumpWidget(field(value: alarm));
      await open(tester);
      final place = tester.getCenter(row(1, '30')).dy;
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(
        mouse.hover(tester.getCenter(row(1, '30'))),
      );
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 50)));
      await tester.pumpAndSettle();
      final minute = middle(tester)[1];
      expect(minute, isNot('30'));
      expect(
        tester.getCenter(row(1, minute)).dy,
        moreOrLessEquals(place, epsilon: 0.5),
      );
    });

    testWidgets('can leave out minutes', (tester) async {
      await tester.pumpWidget(
        field(
          value: const RawTimeOfDay(hour: 9, minute: 38),
          minuteInterval: 15,
        ),
      );
      await open(tester);
      expect(middle(tester), ['9', '30', 'AM']);
      expect(row(1, '15'), findsOne);
      expect(row(1, '31'), findsNothing);
      await tester.tapAndWait(row(1, '45'));
      await takeIt(tester);
      expect(
        tester.kept<RawTimeOfDay?>(),
        const RawTimeOfDay(hour: 9, minute: 45),
      );
      // Somebody can still type anything.
      await tester.tapAndWait(find.text('45'));
      await tester.type('07');
      expect(
        tester.kept<RawTimeOfDay?>(),
        const RawTimeOfDay(hour: 9, minute: 7),
      );
      for (final wrong in [0, 7, 90]) {
        expect(
          () => StyledTimePicker(
            value: null,
            onChanged: null,
            minuteInterval: wrong,
          ),
          throwsAssertionError,
        );
      }
    });

    testWidgets('starts with a time if it is empty', (tester) async {
      await tester.pumpWidget(
        field(initialTime: const RawTimeOfDay(hour: 8, minute: 15)),
      );
      await open(tester);
      expect(middle(tester), ['8', '15', 'AM']);
      expect(tester.kept<RawTimeOfDay?>(), isNull);
      await takeIt(tester);
      expect(
        tester.kept<RawTimeOfDay?>(),
        const RawTimeOfDay(hour: 8, minute: 15),
      );

      // Without one, it is the current time.
      final before = DateTime.now();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(field(alwaysUse24HourFormat: true));
      await open(tester);
      final after = DateTime.now();
      expect(
        middle(tester).join(':'),
        anyOf([
          for (final DateTime(:hour, :minute) in [before, after])
            [hour, minute].map((part) => '$part'.padLeft(2, '0')).join(':'),
        ]),
      );
    });

    testWidgets('has its wheels in the order of the language', (tester) async {
      const evening = RawTimeOfDay(hour: 21, minute: 5);
      Widget time() => StyledTimePicker(value: evening, onChanged: (_) {});
      double x(int wheel, String text) => tester.getCenter(row(wheel, text)).dx;
      List<String> stops() => [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.getSemanticsData() case SemanticsData(:final value)
              when value.isNotEmpty && node.role != SemanticsRole.dialog)
            value,
      ];
      await tester.showIn('ko', time(), app);
      await tester.tapAndWait(find.byType(StyledGlyph));
      expect(middle(tester), ['오후', '9', '05']);
      expect(stops().reversed.take(3).toList().reversed, ['오후', '9', '05']);

      // Everybody reads the digits of a time from the left to the right.
      await tester.pumpWidget(const SizedBox());
      await tester.showIn(
        'ar',
        time(),
        (child) => app(direction: TextDirection.rtl, child),
      );
      await tester.tapAndWait(find.byType(StyledGlyph));
      expect(middle(tester).toSet(), {'٠٥', '٩', 'م'});
      final left = [
        for (final text in ['م', '٩', '٠٥'])
          tester
              .getCenter(
                find.descendant(of: wheels, matching: find.text(text)).first,
              )
              .dx,
      ];
      expect(left, [...left]..sort());
      expect(stops().reversed.take(3).toList().reversed, ['٩', '٠٥', 'م']);
      expect(x(0, '٠٥'), greaterThan(x(1, '٩')));
    });

    testWidgets('has wheels that look like those of the theme', (tester) async {
      await tester.pumpWidget(
        field(
          value: alarm,
          theme: const StyledThemeData(
            wheelItem: Style(
              textStyle: TextStyle(color: blue),
              selected: Style(textStyle: TextStyle(color: red)),
            ),
            wheelIndicator: Style(color: yellow),
          ),
        ),
      );
      await open(tester);
      Color? color(String text) => tester
          .widget<RichText>(
            find.descendant(of: row(1, text), matching: find.byType(RichText)),
          )
          .text
          .style!
          .color;
      expect(color('30'), red);
      expect(color('31'), blue);
      expect(
        tester.looksIn(wheels).where((look) => look.color == yellow),
        hasLength(3),
      );
    });

    testWidgets('tells a screen reader everything once', (tester) async {
      await tester.pumpWidget(field(value: alarm));
      expect(tester.heard('Alarm'), isSemantics(value: '9:30\u202fAM'));
      expect(tester.heard('Hour'), isSemantics(value: '9'));
      await open(tester);
      final names = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.getSemanticsData().label,
      ];
      expect(
        names,
        containsAllInOrder(['Hour', 'Minute', 'AM/PM', 'Cancel', 'OK']),
      );
      final hours = find.semantics.byPredicate(
        (node) => node.label == 'Hour' && node.value == '9',
      );
      expect(
        hours.evaluate().last,
        isSemantics(
          hasIncreaseAction: true,
          hasDecreaseAction: true,
          increasedValue: '10',
          decreasedValue: '8',
        ),
      );
    });

    testWidgets('stays on its side of the field while it is open', (
      tester,
    ) async {
      tester.resize(const Size(400, 640));
      Widget show(double padding) => app(
        isCentered: false,
        theme: StyledThemeData(
          popover: Style(padding: EdgeInsets.all(padding)),
        ),
        Align(
          alignment: const Alignment(0, 0.08),
          child: StyledTimePicker(value: alarm, onChanged: (_) {}),
        ),
      );
      Rect popup() => tester.getRect(find.byType(Surface));
      await tester.pumpWidget(show(12));
      final field = tester.getRect(find.byType(StyledTimePicker));
      await open(tester);
      expect(popup().top, field.bottom + 6);
      // Now, there would only be enough space above the field.
      await tester.pumpWidget(show(28));
      await tester.pumpAndSettle();
      expect(popup().bottom, 632);
      await tester.tapAndWait(find.text('Cancel'));
      await open(tester);
      expect(popup().bottom, field.top - 6);
    });

    testWidgets('can change while it is open', (tester) async {
      final log = <RawTimeOfDay?>[];
      Widget show({bool isUsed = true, int minuteInterval = 1}) => app(
        StyledTimePicker(
          value: alarm,
          onChanged: isUsed ? log.add : null,
          minuteInterval: minuteInterval,
        ),
      );
      await tester.pumpWidget(show());
      await open(tester);
      await tester.tapAndWait(row(0, '10'));
      await tester.pumpWidget(show(minuteInterval: 15));
      await tester.pumpAndSettle();
      expect(middle(tester), ['10', '30', 'AM']);
      await tester.pumpWidget(show(isUsed: false));
      await tester.pumpAndSettle();
      if (find.text('OK').evaluate().isNotEmpty) {
        await tester.tap(find.text('OK'), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(log, isEmpty);
      await tester.pumpWidget(app(const Text('gone')));
      await tester.pumpAndSettle();
      expect(wheels, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('can go away while a finger turns a wheel', (tester) async {
      await tester.pumpWidget(field(value: alarm));
      await open(tester);
      final finger = await tester.startGesture(tester.getCenter(row(0, '9')));
      for (var i = 0; i < 3; i++) {
        await finger.moveBy(const Offset(0, -30));
        await tester.pump();
      }
      expect(middle(tester).first, '11');
      await tester.pumpWidget(app(const Text('gone')));
      await finger.moveBy(const Offset(0, -30));
      await finger.up();
      await tester.pumpAndSettle();
      expect(wheels, findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('StyledDateTimePicker', () {
    final today = DateTime(2026, 7, 9), meeting = DateTime(2026, 7, 17, 9, 30);

    Widget field({
      DateTime? value,
      ValueChanged<DateTime?>? onChanged,
      DateTime? firstDate,
      bool Function(DateTime day)? isDateEnabled,
      FocusNode? focusNode,
    }) => app(
      Keeper<DateTime?>(
        value,
        builder: (value, keep) => StyledDateTimePicker(
          labelText: 'Appointment',
          value: value,
          onChanged: (value) {
            keep(value);
            onChanged?.call(value);
          },
          currentDate: today,
          initialTime: const RawTimeOfDay(hour: 8, minute: 15),
          minuteInterval: 15,
          firstDate: firstDate,
          isDateEnabled: isDateEnabled,
          focusNode: focusNode,
        ),
      ),
    );

    Finder day(String name) =>
        find.bySemanticsLabel(RegExp('^[A-Za-z]+, $name, 2026'));
    Future<void> open(WidgetTester tester) =>
        tester.tapAndWait(find.bySemanticsLabel('Select date'));

    testWidgets('takes a day and a time', (tester) async {
      final log = <DateTime?>[];
      await tester.pumpWidget(field(onChanged: log.add));
      expect(tester.parts, ['mm', 'dd', 'yyyy', '––', '––', '––']);
      await tester.tapAndWait(find.text('mm'));
      await tester.type('7172026');
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.type('930');
      expect(log, isEmpty);
      await tester.type('a');
      expect(log, [meeting]);
      expect(tester.parts, ['07', '17', '2026', '09', '30', 'AM']);
      await tester.pressKey(LogicalKeyboardKey.backspace);
      expect(log, [meeting, null]);
    });

    testWidgets('opens a calendar and wheels, which wait for an OK', (
      tester,
    ) async {
      final log = <DateTime?>[];
      await tester.pumpWidget(field(value: meeting, onChanged: log.add));
      await open(tester);
      expect(middle(tester), ['9', '30', 'AM']);
      await tester.tapAndWait(day('July 20'));
      await tester.tapAndWait(row(1, '45'));
      expect(log, isEmpty);
      expect(tester.parts, ['07', '17', '2026', '09', '30', 'AM']);
      await tester.tapAndWait(find.text('OK'));
      expect(log, [DateTime(2026, 7, 20, 9, 45)]);
      expect(tester.parts, ['07', '20', '2026', '09', '45', 'AM']);
      expect(wheels, findsNothing);

      await open(tester);
      await tester.tapAndWait(day('July 21'));
      await tester.tapAndWait(find.text('Cancel'));
      expect(log, hasLength(1));
    });

    testWidgets('needs a day before somebody can take it', (tester) async {
      await tester.pumpWidget(
        field(isDateEnabled: (day) => day.weekday != DateTime.sunday),
      );
      await open(tester);
      expect(find.text('July 2026'), findsOne);
      expect(middle(tester), ['8', '15', 'AM']);
      expect(tester.heard('OK'), isSemantics(isEnabled: false));
      await tester.tapAndWait(day('July 19'));
      expect(tester.heard('OK'), isSemantics(isEnabled: false));
      await tester.tapAndWait(day('July 20'));
      expect(tester.heard('OK'), isSemantics(isEnabled: true));
      await tester.tapAndWait(find.text('OK'));
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 20, 8, 15));
    });

    testWidgets('goes on with the part that somebody has typed', (
      tester,
    ) async {
      await tester.pumpWidget(field());
      await tester.tapAndWait(find.text('mm'));
      await tester.type('7172026');
      expect(tester.kept<DateTime?>(), isNull);
      await open(tester);
      expect(tester.heard(RegExp('July 17')), isSemantics(isSelected: true));
      await tester.tapAndWait(find.text('OK'));
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 17, 8, 15));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(field());
      await tester.tapAndWait(find.text('––').first);
      await tester.type('930p');
      await open(tester);
      expect(middle(tester), ['9', '30', 'PM']);
      await tester.tapAndWait(day('July 20'));
      await tester.tapAndWait(find.text('OK'));
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 20, 21, 30));
    });

    testWidgets('says if somebody types a day that they cannot choose', (
      tester,
    ) async {
      await tester.pumpWidget(
        field(
          value: meeting,
          isDateEnabled: (day) => day.weekday != DateTime.sunday,
        ),
      );
      await tester.tapAndWait(find.text('17'));
      await tester.type('19');
      expect(find.text('Out of range.'), findsOne);
      await open(tester);
      expect(tester.heard('OK'), isSemantics(isEnabled: false));
      await tester.tapAndWait(day('July 20'));
      await tester.tapAndWait(find.text('OK'));
      expect(find.text('Out of range.'), findsNothing);
    });

    testWidgets('can be on the first day, whatever the time is now', (
      tester,
    ) async {
      final now = DateTime(2026, 7, 9, 14, 30);
      await tester.pumpWidget(field(firstDate: now));
      await open(tester);
      await tester.tapAndWait(day('July 9'));
      await tester.tapAndWait(find.text('OK'));
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 9, 8, 15));
      expect(find.text('Out of range.'), findsNothing);
    });

    testWidgets('shows what the app has got if the clock skips an hour', (
      tester,
    ) async {
      // The first half past an hour that isn't there, wherever this runs.
      final skipped = [
        for (var hour = 0; hour < 365 * 24; hour++)
          if (DateTime(2026, 1, 1, hour, 30).hour != hour % 24) hour,
      ].firstOrNull;
      if (skipped == null) return markTestSkipped('There is no summer time.');
      final hour = skipped % 24;
      DateTime at(int days, int hours) =>
          DateTime(2026, 1, 1 + skipped ~/ 24 + days, hour + hours, 30);
      final log = <DateTime?>[];
      await tester.pumpWidget(
        app(
          Keeper<DateTime?>(
            at(-1, 0),
            builder: (value, keep) => StyledDateTimePicker(
              value: value,
              onChanged: (value) {
                keep(value);
                log.add(value);
              },
              alwaysUse24HourFormat: true,
            ),
          ),
        ),
      );
      void isAt(int hour) {
        expect(tester.parts[3], '$hour'.padLeft(2, '0'));
        expect(tester.kept<DateTime?>()!.hour, hour);
      }

      isAt(hour);
      await tester.tapOnPart(1);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      isAt(hour + 1);
      // On the next day, it is there again.
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      isAt(hour);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      isAt(hour + 1);
      expect(log, [at(0, 1), at(1, 0), at(0, 1)]);

      // Nobody can type it on that day, either.
      await tester.tapOnPart(3);
      await tester.type('0$hour');
      isAt(hour + 1);
      await tester.tapOnPart(3);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      isAt(hour + 1);
      // This can still be the first of two digits.
      await tester.type('$hour');
      expect(tester.kept<DateTime?>(), at(0, 1));
      expect(tester.parts[3], '0$hour');
      await tester.type('2');
      isAt(hour * 10 + 2);
      await tester.tapOnPart(3);
      await tester.type('$hour\t');
      isAt(hour + 1);
      // The wheels are at the same time.
      await tester.tapAndWait(find.bySemanticsLabel('Select date'));
      expect(middle(tester).first, '0${hour + 1}');
    });

    testWidgets('goes back to what the app says', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      Widget show(DateTime? value) => app(
        StyledDateTimePicker(value: value, onChanged: (_) {}, focusNode: node),
      );
      await tester.pumpWidget(show(meeting));
      await tester.tapAndWait(find.text('30'));
      await tester.type('55');
      expect(tester.parts[4], '55');
      node.unfocus();
      await tester.pumpAndSettle();
      expect(tester.parts[4], '30');
      await tester.pumpWidget(show(DateTime(2027, 1, 2, 23, 4)));
      await tester.pumpAndSettle();
      expect(tester.parts, ['01', '02', '2027', '11', '04', 'PM']);
      await tester.pumpWidget(show(null));
      await tester.pumpAndSettle();
      expect(tester.parts, ['mm', 'dd', 'yyyy', '––', '––', '––']);
    });

    testWidgets('has the wheels beside the calendar if there is space', (
      tester,
    ) async {
      for (final (width, areBeside) in [(800.0, true), (400.0, false)]) {
        tester.resize(Size(width, 800));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(field(value: meeting));
        await open(tester);
        final title = tester.getRect(find.text('July 2026'));
        final time = tester.getRect(wheels);
        expect(time.left > title.right, areBeside);
        expect(time.top > tester.getRect(day('July 31')).bottom, !areBeside);
      }
    });

    testWidgets('opens something that can be seen completely', (tester) async {
      tester.resize(const Size(360, 640));
      for (final y in [-1.0, 0.0, 1.0]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            isCentered: false,
            Align(
              alignment: Alignment(0, y),
              child: StyledDateTimePicker(value: meeting, onChanged: (_) {}),
            ),
          ),
        );
        final field = tester.getRect(find.byType(StyledDateTimePicker));
        await open(tester);
        final popup = tester.getRect(find.byType(Surface));
        expect(popup.top, greaterThanOrEqualTo(8));
        expect(popup.bottom, lessThanOrEqualTo(640 - 8));
        expect(popup.contains(tester.getCenter(find.text('OK'))), isTrue);
        // It is only in front of the field if it has to be there.
        expect(popup.overlaps(field), y == 0);
        expect(popup.top > field.bottom, y == -1);
      }
    });

    testWidgets('has its buttons there, also if the rest scrolls', (
      tester,
    ) async {
      tester.resize(const Size(700, 300));
      await tester.pumpWidget(field(value: meeting));
      await open(tester);
      final popup = tester.getRect(find.byType(Surface));
      final button = tester.getRect(find.text('OK'));
      expect(popup.contains(button.topLeft), isTrue);
      expect(popup.contains(button.bottomRight), isTrue);
      await tester.dragFrom(
        tester.getCenter(find.text('July 2026')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tapAndWait(day('July 31'));
      expect(tester.getRect(find.text('OK')), button);
      await tester.tapAndWait(find.text('OK'));
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 31, 9, 30));
    });

    testWidgets('has as many hours as the app wants', (tester) async {
      await tester.pumpWidget(
        app(
          StyledDateTimePicker(
            value: DateTime(2026, 7, 17, 21, 5),
            onChanged: (_) {},
            alwaysUse24HourFormat: true,
          ),
        ),
      );
      expect(tester.parts, ['07', '17', '2026', '21', '05']);
      await open(tester);
      expect(middle(tester), ['21', '05']);
    });

    testWidgets('works with the keyboard', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(field(value: meeting, focusNode: node));
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(tester.focusedPart, '07');
      for (final part in ['17', '2026', '09', '30', 'AM', null]) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.focusedPart, part);
      }
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.kept<DateTime?>(), meeting);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(middle(tester), ['10', '30', 'AM']);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(wheels, findsNothing);
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 18, 10, 30));
    });

    testWidgets('goes from the days to the time, and then to the buttons', (
      tester,
    ) async {
      for (final width in [800.0, 400.0]) {
        tester.resize(Size(width, 800));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(field(value: meeting));
        await open(tester);
        for (final stop in [
          row(0, '9'),
          row(1, '30'),
          row(2, 'AM'),
          find.text('Cancel'),
          find.text('OK'),
        ]) {
          await tester.pressKey(LogicalKeyboardKey.tab);
          expect(
            FocusManager.instance.primaryFocus!.rect,
            predicate<Rect>((it) => it.contains(tester.getCenter(stop))),
            reason: '$stop, $width wide',
          );
        }
      }
    });

    testWidgets('tells a screen reader everything once', (tester) async {
      await tester.pumpWidget(field(value: meeting));
      final stops = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.getSemanticsData() case SemanticsData(
            :final label,
            :final value,
          ))
            '$label: $value',
      ];
      expect(stops, [
        'Appointment: ',
        ': Friday, July 17, 2026',
        'Month: July',
        'Day: 17',
        'Year: 2026',
        ': 9:30\u202fAM',
        'Hour: 9',
        'Minute: 30',
        'AM/PM: AM',
        'Select date: ',
      ]);
    });

    testWidgets('is disabled without a callback', (tester) async {
      await tester.pumpWidget(
        app(StyledDateTimePicker(value: meeting, onChanged: null)),
      );
      await tester.tapAndWait(find.text('30'));
      expect(tester.focusedPart, isNull);
      await open(tester);
      expect(wheels, findsNothing);
      expect(
        tester.widgetList<Part>(find.byType(Part)).first.states,
        isNot(contains(WidgetState.focused)),
      );
    });
  });
}
