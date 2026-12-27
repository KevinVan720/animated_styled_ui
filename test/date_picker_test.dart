import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/typing.dart';

void main() {
  final today = DateTime(2026, 7, 9), flight = DateTime(2026, 7, 17);
  final holiday = RawDateRange(DateTime(2026, 7, 7), DateTime(2026, 7, 21));

  /// What a screen reader calls a day in the calendar.
  Finder named(String day) =>
      find.bySemanticsLabel(RegExp('^[A-Za-z]+, $day, 2026'));

  Future<void> open(WidgetTester tester, [String name = 'Select date']) =>
      tester.tapAndWait(find.bySemanticsLabel(name));

  Future<void> pressAltAndDown(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
  }

  /// The days that are chosen in the calendar.
  List<String> chosen(WidgetTester tester) =>
      tester.chosenIn(find.byType(Surface));

  group('StyledDatePicker', () {
    Widget field({
      Key? key,
      DateTime? value,
      DateTime? firstDate,
      DateTime? lastDate,
      bool Function(DateTime day)? isDateEnabled,
      FocusNode? focusNode,
      String? errorText,
      int months = 1,
      bool autofocus = false,
    }) => Keeper<DateTime?>(
      value,
      key: key,
      builder: (value, onChanged) => StyledDatePicker(
        labelText: 'Departure',
        value: value,
        onChanged: onChanged,
        currentDate: today,
        firstDate: firstDate,
        lastDate: lastDate,
        isDateEnabled: isDateEnabled,
        focusNode: focusNode,
        errorText: errorText,
        months: months,
        autofocus: autofocus,
      ),
    );

    testWidgets('can be typed, part by part', (tester) async {
      await tester.pumpWidget(app(field()));
      expect(tester.parts, ['mm', 'dd', 'yyyy']);
      await tester.tapAndWait(find.text('mm'));
      await tester.type('7');
      expect(tester.parts, ['07', 'dd', 'yyyy']);
      await tester.type('1720');
      // Only a day and a month get a zero in front of them.
      expect(tester.parts, ['07', '17', '20']);
      expect(tester.kept<DateTime?>(), isNull);
      await tester.type('26');
      expect(tester.parts, ['07', '17', '2026']);
      expect(tester.kept<DateTime?>(), flight);
    });

    testWidgets('has no value while a part is missing', (tester) async {
      await tester.pumpWidget(app(field(value: flight)));
      await tester.tapAndWait(find.text('17'));
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 18));
      await tester.pressKey(LogicalKeyboardKey.backspace);
      expect(tester.kept<DateTime?>(), isNull);
      expect(tester.parts, ['07', 'dd', '2026']);
      await tester.type('03');
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 3));
    });

    testWidgets('opens a calendar', (tester) async {
      await tester.pumpWidget(app(field(value: flight)));
      expect(find.text('July 2026'), findsNothing);
      await open(tester);
      expect(find.text('July 2026'), findsOne);
      expect(chosen(tester), ['17']);
      await tester.tapAndWait(named('July 20'));
      expect(find.text('July 2026'), findsNothing);
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 20));
      expect(tester.parts, ['07', '20', '2026']);
      // The keyboard of a phone stays away.
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('closes without a choice', (tester) async {
      await tester.pumpWidget(app(field(value: flight)));
      for (final close in [
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () => tester.tapAt(const Offset(5, 5)),
        () => tester.tap(find.bySemanticsLabel('Select date')),
      ]) {
        await open(tester);
        expect(find.text('July 2026'), findsOne);
        await close();
        await tester.pumpAndSettle();
        expect(find.text('July 2026'), findsNothing);
        expect(tester.kept<DateTime?>(), flight);
      }
    });

    testWidgets('works with the keyboard', (tester) async {
      await tester.pumpWidget(app(field(value: flight)));
      for (final part in ['07', '17', '2026', null]) {
        await tester.pressKey(LogicalKeyboardKey.tab);
        expect(tester.focusedPart, part);
      }
      // Now, the button has the focus.
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(find.text('July 2026'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.kept<DateTime?>(), DateTime(2026, 7, 18));
      expect(find.text('July 2026'), findsNothing);
      // It is there again.
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(find.text('July 2026'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('July 2026'), findsNothing);
    });

    testWidgets('opens like a list with the alt key', (tester) async {
      await tester.pumpWidget(app(field(value: flight, autofocus: true)));
      await tester.pumpAndSettle();
      expect(tester.focusedPart, '07');
      await pressAltAndDown(tester);
      expect(find.text('July 2026'), findsOne);
      expect(tester.kept<DateTime?>(), flight);
    });

    testWidgets('says if somebody types a day that they cannot choose', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          field(
            value: flight,
            // The time of a day doesn't matter. Many apps say "now" here.
            firstDate: DateTime(2026, 7, 10, 15),
            lastDate: DateTime(2026, 7, 30, 12),
            isDateEnabled: (day) => day.weekday != DateTime.sunday,
          ),
        ),
      );
      final error = find.text('Out of range.');
      expect(error, findsNothing);
      for (final (day, isWrong) in [
        ('19', true),
        ('20', false),
        ('08', true),
        ('10', false),
        ('31', true),
        ('30', false),
      ]) {
        await tester.tapAndWait(find.text(tester.parts[1]));
        await tester.type(day);
        expect(tester.kept<DateTime?>(), DateTime(2026, 7, int.parse(day)));
        expect(error, isWrong ? findsOne : findsNothing, reason: day);
      }
      await tester.pumpWidget(
        app(field(key: UniqueKey(), value: DateTime(1700), errorText: 'Full')),
      );
      expect(find.text('Full'), findsOne);
      expect(error, findsNothing);
    });

    testWidgets('goes back to what the app says', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      final log = <DateTime?>[];
      Widget show(DateTime? value) => app(
        StyledDatePicker(value: value, onChanged: log.add, focusNode: node),
      );
      await tester.pumpWidget(show(flight));
      await tester.tapAndWait(find.text('17'));
      await tester.type('20');
      expect(log.last, DateTime(2026, 7, 20));
      // The app doesn't want it, but somebody may still be typing.
      expect(tester.parts, ['07', '20', '2026']);
      node.unfocus();
      await tester.pumpAndSettle();
      expect(tester.parts, ['07', '17', '2026']);

      await tester.tapAndWait(find.text('17'));
      await tester.pumpWidget(show(DateTime(2027, 11, 3)));
      await tester.pumpAndSettle();
      expect(tester.parts, ['11', '03', '2027']);
      await tester.pumpWidget(show(null));
      await tester.pumpAndSettle();
      expect(tester.parts, ['mm', 'dd', 'yyyy']);

      // It can also go away.
      await tester.tapAndWait(find.text('mm'));
      await tester.type('1');
      await tester.pumpWidget(app(const Text('gone')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('has a calendar that changes along with the page', (
      tester,
    ) async {
      final log = <DateTime?>[];
      Widget show(DateTime? value, {bool isUsed = true}) => app(
        StyledDatePicker(
          labelText: 'Departure',
          value: value,
          onChanged: isUsed ? log.add : null,
          currentDate: today,
        ),
      );
      await tester.pumpWidget(show(flight));
      await open(tester);
      await tester.pumpWidget(show(DateTime(2026, 9, 3)));
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsOne);
      expect(chosen(tester), ['3']);
      // Now, nobody can choose anything.
      await tester.pumpWidget(show(DateTime(2026, 9, 3), isUsed: false));
      await tester.pumpAndSettle();
      if (named('September 8').evaluate().isNotEmpty) {
        await tester.tap(named('September 8'), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(log, isEmpty);
      await tester.pumpWidget(app(const Text('gone')));
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('only has several months if there is enough space', (
      tester,
    ) async {
      for (final (width, months) in [(800.0, 2), (400.0, 1)]) {
        tester.resize(Size(width, 800));
        await tester.pumpWidget(
          app(key: ValueKey(width), field(value: flight, months: 2)),
        );
        await open(tester);
        expect(find.text('August 2026'), findsExactly(months - 1));
      }
    });

    testWidgets('starts with a month if it is empty', (tester) async {
      await tester.pumpWidget(
        app(
          StyledDatePicker(
            labelText: 'Date of birth',
            value: null,
            onChanged: (_) {},
            initialMonth: DateTime(1990, 5, 20),
            markOf: (day) => day.day == 7 ? 'Full moon' : null,
          ),
        ),
      );
      await open(tester);
      expect(find.text('May 1990'), findsOne);
      expect(chosen(tester), isEmpty);
      expect(find.bySemanticsLabel('Monday, May 7, 1990, Full moon'), findsOne);
    });

    testWidgets('gets the focus at the first part that is empty', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(app(field(focusNode: node)));
      await tester.tapAndWait(find.text('Departure'));
      expect(tester.focusedPart, 'mm');
      expect(node.hasFocus, isTrue);
      await tester.type('7');
      node.unfocus();
      await tester.pumpAndSettle();
      expect(tester.focusedPart, isNull);
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(tester.focusedPart, 'dd');
      expect(tester.parts, ['07', 'dd', 'yyyy']);
      node.unfocus();
      await tester.pumpAndSettle();
      // In the empty space beside the parts.
      final box = tester.getRect(find.byType(StyledDatePicker));
      await tester.tapAt(Offset(box.center.dx + 100, box.bottom - 5));
      await tester.pumpAndSettle();
      expect(tester.focusedPart, 'dd');
    });

    testWidgets('can get and lose its focus node', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(app(field(value: flight)));
      await tester.tapAndWait(find.text('17'));
      await tester.pumpWidget(app(field(value: flight, focusNode: node)));
      await tester.pumpAndSettle();
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(tester.focusedPart, '07');
      await tester.pumpWidget(app(field(value: flight)));
      await tester.pumpAndSettle();
      expect(node.hasFocus, isFalse);
      await tester.tapAndWait(find.text('2026'));
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(tester.kept<DateTime?>(), DateTime(2027, 7, 17));
      expect(tester.takeException(), isNull);
    });

    testWidgets('has the keyboard of a phone while somebody types', (
      tester,
    ) async {
      await tester.pumpWidget(app(field(value: flight)));
      await tester.tapAndWait(find.text('17'));
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.focusedPart, isNull);
    });

    testWidgets('shows a mouse, the focus, an error, and an open calendar', (
      tester,
    ) async {
      const theme = StyledThemeData(accentColor: blue, errorColor: red);
      Future<Style> look({String? errorText}) async {
        await tester.pumpWidget(
          app(
            theme: theme,
            field(value: flight, errorText: errorText),
          ),
        );
        await tester.pumpAndSettle();
        return tester
            .looksIn(find.byType(StyledDatePicker))
            .firstWhere((look) => look.shape != null);
      }

      final plain = await look();
      final mouse = await tester.hover(find.text('2026'));
      expect(await look(), isNot(plain));
      await mouse.moveTo(Offset.zero);
      expect((await look()).side, plain.side);
      await tester.tapAndWait(find.text('2026'));
      expect((await look()).side!.color, blue);
      expect((await look(errorText: 'No')).side!.color, red);
      FocusManager.instance.primaryFocus!.unfocus();
      expect((await look()).side, plain.side);
      await open(tester);
      expect((await look()).side!.color, blue);
      await mouse.removePointer();
    });

    testWidgets('is disabled without a callback', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        app(
          StyledDatePicker(
            labelText: 'Departure',
            value: flight,
            onChanged: null,
            focusNode: node,
          ),
        ),
      );
      await tester.tapAndWait(find.text('17'));
      expect(tester.focusedPart, isNull);
      await open(tester);
      expect(find.text('July 2026'), findsNothing);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(node.hasFocus, isFalse);
      expect(tester.heard('Select date'), isSemantics(isEnabled: false));
      // Nothing in it is pale twice.
      for (final what in [find.text('17'), find.byType(StyledGlyph)]) {
        final around = tester.widgetList<Part>(
          find.ancestor(of: what, matching: find.byType(Part)),
        );
        final pale = around.where((box) => (box.look.opacity ?? 1) < 1);
        expect(pale, hasLength(1));
      }
    });

    testWidgets('tells a screen reader everything once', (tester) async {
      await tester.pumpWidget(
        app(
          StyledDatePicker(
            labelText: 'Departure',
            helperText: 'In your time zone.',
            required: true,
            value: flight,
            onChanged: (_) {},
          ),
        ),
      );
      List<String> stops() => [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.getSemanticsData() case SemanticsData(
            :final label,
            :final value,
          ))
            value.isEmpty ? label : '$label: $value',
      ];
      expect(stops().where((text) => text.contains('Departure')), [
        'Departure: Friday, July 17, 2026',
      ]);
      expect(
        stops(),
        containsAllInOrder([
          'Departure: Friday, July 17, 2026',
          'Month: July',
          'Day: 17',
          'Year: 2026',
          'Select date',
        ]),
      );
      expect(find.semantics.byHint('required, In your time zone.'), findsOne);
      final opener = tester.heard('Select date');
      expect(opener, isSemantics(isButton: true, isExpanded: false));

      await open(tester);
      expect(
        find.semantics.byPredicate(
          (node) =>
              node.role == SemanticsRole.dialog && node.label == 'Departure',
        ),
        findsOne,
      );
    });

    testWidgets('has a name that nobody sees, and one for what it opens', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          StyledDatePicker(
            semanticLabel: 'Due',
            value: null,
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.text('Due'), findsNothing);
      expect(tester.heard('Due'), isSemantics(label: 'Due'));
      expect(tester.heard('Day'), isSemantics(value: 'Empty'));
    });

    testWidgets('is in the order of the language', (tester) async {
      DateTime? typed;
      Widget birthday(DateTime? value) => StyledDatePicker(
        value: value,
        onChanged: (value) => typed = value,
        autofocus: true,
      );
      await tester.showIn('de', birthday(null), app);
      expect(tester.parts, ['tt', 'mm', 'jjjj']);
      await tester.type('17072026');
      expect(typed, flight);

      await tester.pumpWidget(const SizedBox());
      await tester.showIn(
        'fa',
        birthday(DateTime(2026, 7, 3)),
        (child) => app(direction: TextDirection.rtl, child),
      );
      expect(tester.parts, unorderedEquals(['۲۰۲۶', '۰۷', '۰۳']));
      await tester.tapAndWait(find.text('۰۳'));
      await tester.type('17');
      expect(typed, flight);
    });

    testWidgets('is mirrored in a language from right to left', (tester) async {
      await tester.pumpWidget(
        app(
          direction: TextDirection.rtl,
          SizedBox(width: 400, child: field(value: flight)),
        ),
      );
      double x(Finder finder) => tester.getCenter(finder).dx;
      final box = tester.getRect(find.byType(StyledDatePicker));
      expect(x(find.bySemanticsLabel('Select date')), lessThan(box.left + 40));
      expect(x(find.text('2026')), greaterThan(box.center.dx));
      // A date still goes from the left to the right.
      expect(x(find.text('07')), lessThan(x(find.text('17'))));
      expect(x(find.text('17')), lessThan(x(find.text('2026'))));
      await open(tester);
      final calendar = tester.getRect(find.byType(Surface));
      expect(calendar.right, moreOrLessEquals(box.right, epsilon: 1));
    });

    testWidgets('has a style for each of its parts', (tester) async {
      Style color(Color color) => Style(textStyle: TextStyle(color: color));
      await tester.pumpWidget(
        app(
          StyledDatePicker(
            labelText: 'Departure',
            helperText: 'In your time zone.',
            value: flight,
            onChanged: (_) {},
            currentDate: today,
            style: const Style(color: yellow),
            segmentStyle: color(blue),
            hintStyle: color(red),
            labelStyle: color(green),
            helperStyle: color(red),
            buttonStyle: const Style(color: green),
            popoverStyle: const Style(color: yellow),
            titleStyle: color(red),
            weekdayStyle: color(green),
            dayStyle: color(blue),
          ),
        ),
      );
      final field = find.byType(StyledDatePicker);
      expect(
        tester.looksIn(field).map((look) => look.color),
        containsAll([yellow, green]),
      );
      expect(tester.textStyleOf('17').color, blue);
      expect(tester.widgetList(find.text('/')), hasLength(2));
      expect(
        tester
            .widget<RichText>(
              find
                  .descendant(
                    of: find.text('/').first,
                    matching: find.byType(RichText),
                  )
                  .first,
            )
            .text
            .style!
            .color,
        red,
      );
      expect(tester.textStyleOf('Departure').color, green);
      expect(tester.textStyleOf('In your time zone.').color, red);
      await open(tester);
      expect(
        tester
            .widget<Part>(
              find
                  .ancestor(
                    of: find.text('July 2026'),
                    matching: find.byType(Part),
                  )
                  .last,
            )
            .look
            .color,
        yellow,
      );
      expect(tester.textStyleOf('July 2026').color, red);
      expect(tester.textStyleOf('Mo').color, green);
      expect(tester.textStyleOf('15').color, blue);
    });

    group('in a form', () {
      testWidgets('is checked, saved and reset', (tester) async {
        final form = GlobalKey<FormState>();
        DateTime? saved;
        await tester.pumpWidget(
          app(
            Form(
              key: form,
              child: FormField<DateTime>(
                validator: (day) => day == null ? 'Choose a day.' : null,
                onSaved: (day) => saved = day,
                builder: (field) => StyledDatePicker(
                  labelText: 'Departure',
                  value: field.value,
                  onChanged: field.didChange,
                  errorText: field.errorText,
                  currentDate: today,
                ),
              ),
            ),
          ),
        );
        expect(form.currentState!.validate(), isFalse);
        await tester.pumpAndSettle();
        expect(find.text('Choose a day.'), findsOne);
        await open(tester);
        await tester.tapAndWait(named('July 17'));
        expect(form.currentState!.validate(), isTrue);
        await tester.pumpAndSettle();
        expect(find.text('Choose a day.'), findsNothing);
        form.currentState!.save();
        expect(saved, flight);
        form.currentState!.reset();
        await tester.pumpAndSettle();
        expect(tester.parts, ['mm', 'dd', 'yyyy']);
      });

      testWidgets('is where the form goes if it is wrong', (tester) async {
        final form = GlobalKey<RawFormState>();
        final node = FocusNode();
        addTearDown(node.dispose);
        await tester.pumpWidget(
          app(
            RawForm(
              key: form,
              child: RawFormField<DateTime>(
                focusNode: node,
                validator: (day) => day == null ? 'Choose a day.' : null,
                builder: (field) => StyledDatePicker(
                  focusNode: node,
                  value: field.value,
                  onChanged: field.didChange,
                  errorText: field.errorText,
                ),
              ),
            ),
          ),
        );
        expect(form.currentState!.submit(), isFalse);
        await tester.pumpAndSettle();
        expect(find.text('Choose a day.'), findsOne);
        expect(tester.focusedPart, 'mm');
        await tester.type('7172026');
        expect(form.currentState!.submit(), isTrue);
      });
    });
  });

  group('StyledDateRangePicker', () {
    Widget field(
      RawDateRange? values, {
      ValueChanged<RawDateRange?>? onChanged,
      double? width,
    }) => Keeper<RawDateRange?>(
      values,
      builder: (values, keep) => StyledDateRangePicker(
        labelText: 'Holiday',
        values: values,
        onChanged: (values) {
          keep(values);
          onChanged?.call(values);
        },
        currentDate: today,
        style: Style(width: width),
      ),
    );

    testWidgets('takes two days', (tester) async {
      final log = <RawDateRange?>[];
      await tester.pumpWidget(app(field(null, onChanged: log.add)));
      expect(tester.parts, ['mm', 'dd', 'yyyy', 'mm', 'dd', 'yyyy']);
      await tester.tapAndWait(find.text('mm').first);
      await tester.type('7072026');
      expect(log, isEmpty);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.type('7212026');
      expect(tester.kept<RawDateRange?>(), holiday);
      expect(log, [holiday]);
    });

    testWidgets('says if the last day is before the first one', (tester) async {
      await tester.pumpWidget(app(field(holiday)));
      final error = find.text('Invalid range.');
      await tester.tapAndWait(find.text('21'));
      await tester.type('05');
      expect(error, findsOne);
      expect(tester.kept<RawDateRange?>(), isNull);
      expect(tester.parts, ['07', '07', '2026', '07', '05', '2026']);
      await tester.tapAndWait(find.text('05'));
      await tester.type('09');
      expect(error, findsNothing);
      expect(
        tester.kept<RawDateRange?>(),
        RawDateRange(DateTime(2026, 7, 7), DateTime(2026, 7, 9)),
      );
    });

    testWidgets('opens a calendar for both of them', (tester) async {
      final log = <RawDateRange?>[];
      await tester.pumpWidget(app(field(holiday, onChanged: log.add)));
      await open(tester, 'Select range');
      expect(chosen(tester), ['7', '21']);
      await tester.tapAndWait(named('July 10'));
      expect(find.text('July 2026'), findsOne);
      expect(log, isEmpty);
      await tester.tapAndWait(named('July 14'));
      expect(find.text('July 2026'), findsNothing);
      expect(log, [RawDateRange(DateTime(2026, 7, 10), DateTime(2026, 7, 14))]);
      expect(tester.parts, ['07', '10', '2026', '07', '14', '2026']);
    });

    testWidgets('goes on in the calendar after the first day', (tester) async {
      await tester.pumpWidget(app(field(null)));
      await tester.tapAndWait(find.text('mm').first);
      await tester.type('7072026');
      await open(tester, 'Select range');
      expect(chosen(tester), ['7']);
      await tester.tapAndWait(named('July 21'));
      expect(tester.kept<RawDateRange?>(), holiday);
    });

    testWidgets('has two months if there is enough space', (tester) async {
      tester.resize(const Size(800, 800));
      await tester.pumpWidget(app(field(holiday)));
      await open(tester, 'Select range');
      expect(find.text('July 2026'), findsOne);
      expect(find.text('August 2026'), findsOne);
    });

    testWidgets('goes back to what the app says', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        app(
          StyledDateRangePicker(
            values: holiday,
            onChanged: (_) {},
            focusNode: node,
          ),
        ),
      );
      await tester.tapAndWait(find.text('21'));
      await tester.type('05');
      expect(find.text('Invalid range.'), findsOne);
      node.unfocus();
      await tester.pumpAndSettle();
      expect(tester.parts, ['07', '07', '2026', '07', '21', '2026']);
      expect(find.text('Invalid range.'), findsNothing);
    });

    testWidgets('needs a second line if it is narrow', (tester) async {
      await tester.pumpWidget(app(field(holiday)));
      double y(String text) => tester.getCenter(find.text(text).first).dy;
      final height = tester.getSize(find.byType(StyledDateRangePicker)).height;
      expect(y('21'), y('07'));
      await tester.pumpWidget(app(field(holiday, width: 200)));
      await tester.pumpAndSettle();
      expect(y('21'), greaterThan(y('07')));
      expect(
        tester.getSize(find.byType(StyledDateRangePicker)).height,
        greaterThan(height),
      );
    });

    testWidgets('tells a screen reader which day is which', (tester) async {
      await tester.pumpWidget(app(field(holiday)));
      expect(tester.heard('Holiday'), isSemantics(label: 'Holiday'));
      expect(
        tester.heard('Start Date'),
        isSemantics(value: 'Tuesday, July 7, 2026'),
      );
      expect(
        tester.heard('End Date'),
        isSemantics(value: 'Tuesday, July 21, 2026'),
      );
      expect(find.bySemanticsLabel(RegExp('–')), findsNothing);
    });

    testWidgets('has a style for what connects the days', (tester) async {
      await tester.pumpWidget(
        app(
          StyledDateRangePicker(
            values: holiday,
            onChanged: (_) {},
            rangeStyle: const Style(color: yellow),
          ),
        ),
      );
      await open(tester, 'Select range');
      final bands = tester
          .widgetList<StyledContainer>(find.byType(StyledContainer))
          .where((box) => box.style.color == yellow && box.hidden != true);
      expect(bands, hasLength(3));
    });
  });
}
