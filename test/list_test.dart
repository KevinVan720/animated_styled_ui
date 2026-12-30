import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/line.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/pixels.dart';

void main() {
  final tile = find.byType(StyledListTile);

  Widget inBox(Widget child, {double width = 320}) =>
      app(SizedBox(width: width, child: child));

  group('A StyledListTile', () {
    testWidgets('can be tapped everywhere', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        inBox(
          StyledListTile(
            leading: const Icon(homeIcon),
            title: const Text('Language'),
            subtitle: const Text('Of the whole app'),
            trailing: const Text('English'),
            showArrow: true,
            onPressed: () => log.add('tap'),
          ),
        ),
      );
      final place = tester.getRect(tile);
      expect(place.width, 320);
      expect(place.height, greaterThanOrEqualTo(48));
      for (final spot in [
        tester.getCenter(find.byType(Icon)),
        tester.getCenter(find.text('Of the whole app')),
        tester.getCenter(find.text('English')),
        place.centerRight - const Offset(4, 0),
        place.topLeft + const Offset(1, 1),
      ]) {
        log.clear();
        await tester.tapAt(spot);
        await tester.pumpAndSettle();
        expect(log, ['tap'], reason: '$spot');
      }
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['tap', 'tap']);
    });

    testWidgets('has its things in the reading direction', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          app(
            direction: direction,
            SizedBox(
              width: 320,
              child: StyledListTile(
                leading: const Icon(homeIcon),
                title: const Text('Language'),
                subtitle: const Text('Of the app'),
                trailing: const Text('English'),
                showArrow: true,
                onPressed: () {},
              ),
            ),
          ),
        );
        final places = [
          for (final finder in [
            find.byType(Icon),
            find.text('Language'),
            find.text('English'),
            find.byType(StyledGlyph),
          ])
            tester.getCenter(finder).dx,
        ];
        expect(places, [
          ...direction == TextDirection.ltr
              ? (places.toList()..sort())
              : (places.toList()..sort()).reversed,
        ]);
        // Both texts start at the same place.
        final title = tester.getRect(find.text('Language'));
        final subtitle = tester.getRect(find.text('Of the app'));
        direction == TextDirection.ltr
            ? expect(title.left, subtitle.left)
            : expect(title.right, subtitle.right);
      }
    });

    testWidgets('shows a text at its end like the second one', (tester) async {
      await tester.pumpWidget(
        inBox(
          const StyledListTile(
            title: Text('Language'),
            subtitle: Text('Of the app'),
            trailing: Text('English'),
            subtitleStyle: Style(textStyle: TextStyle(color: red)),
          ),
        ),
      );
      for (final text in ['Of the app', 'English']) {
        expect(tester.textStyleOf(text).color, red);
        expect(tester.textStyleOf(text).fontSize, 12.5);
        // A box around it is only as wide as the text.
        expect(
          tester.getSize(find.text(text)).width,
          moreOrLessEquals(12.5 * text.length, epsilon: 0.1),
        );
      }
      expect(tester.textStyleOf('Language').color, isNot(red));
    });

    testWidgets('has less space around a control than around its texts', (
      tester,
    ) async {
      const high = SizedBox(width: 20, height: 80);
      for (final (given, space, around) in [
        (null, const EdgeInsets.symmetric(horizontal: 12, vertical: 8), 4 + 4),
        (
          const EdgeInsets.fromLTRB(20, 12, 16, 2),
          const EdgeInsets.fromLTRB(20, 12, 16, 2),
          4 + 2,
        ),
      ]) {
        final style = Style(padding: given);
        await tester.pumpWidget(
          inBox(StyledListTile(style: style, title: high)),
        );
        await tester.pumpAndSettle();
        final row = tester.getRect(tile), texts = space.deflateRect(row);
        expect(row.height, 80 + space.vertical);
        expect(tester.getTopLeft(find.byWidget(high)), texts.topLeft);
        await tester.pumpWidget(
          inBox(
            StyledListTile(
              style: style,
              title: const Text('Volume'),
              trailing: high,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(tile).height, 80 + around);
        expect(tester.getRect(find.byWidget(high)).right, texts.right);
      }
    });

    testWidgets('has what is at its end below, if there is no space', (
      tester,
    ) async {
      const picture = SizedBox(width: 90, height: 20);
      for (final (child, finder) in [
        (const Text('English'), find.text('English')),
        (picture, find.byWidget(picture)),
      ]) {
        Future<(Rect, Rect)> places(double width) async {
          await tester.pumpWidget(
            inBox(
              width: width,
              StyledListTile(title: const Text('Language'), trailing: child),
            ),
          );
          await tester.pumpAndSettle();
          return (
            tester.getRect(find.text('Language')),
            tester.getRect(finder),
          );
        }

        final (title, end) = await places(320);
        expect(end.left, greaterThan(title.right));
        expect(end.center.dy, moreOrLessEquals(title.center.dy, epsilon: 1));
        final (narrow, below) = await places(130);
        expect(below.top, greaterThanOrEqualTo(narrow.bottom));
        // There is the same space at both ends of the row.
        final all = tester.getRect(tile);
        expect(all.bottom - below.bottom, narrow.top - all.top);
      }
    });

    testWidgets('has parts that come and go', (tester) async {
      Widget page({required bool hasParts}) => inBox(
        StyledListTile(
          leading: hasParts ? const Icon(homeIcon) : null,
          title: const Text('Language'),
          subtitle: hasParts ? const Text('Of the app') : null,
          trailing: hasParts ? const Text('English') : null,
          showArrow: hasParts,
          onPressed: () {},
        ),
      );
      (double, double, double) places() => (
        tester.getTopLeft(find.text('Language')).dx,
        tester.getTopLeft(find.text('Language')).dy,
        tester.getSize(tile).height,
      );

      await tester.pumpWidget(page(hasParts: false));
      final start = places();
      await tester.pumpWidget(page(hasParts: true));
      // It starts where it was.
      expect(places(), start);
      await tester.pump(const Duration(milliseconds: 60));
      final (left, _, height) = places();
      expect(left, greaterThan(start.$1));
      await tester.pumpAndSettle();
      expect(places().$1, greaterThan(left));
      expect(places().$3, greaterThanOrEqualTo(height));
      final icon = tester.getSize(find.byType(Icon)).width;
      expect(places().$1, start.$1 + icon + 12);

      final end = places();
      await tester.pumpWidget(page(hasParts: false));
      expect(places(), end);
      // Whoever goes away can still be seen.
      for (final text in ['Of the app', 'English']) {
        expect(find.text(text), findsOne);
      }
      await tester.pumpAndSettle();
      expect(places(), start);
      for (final part in [
        find.text('Of the app'),
        find.text('English'),
        find.byType(Icon),
        find.byType(StyledGlyph),
      ]) {
        expect(part, findsNothing);
      }
    });

    testWidgets('changes one thing into another one', (tester) async {
      Widget page({required bool isChoosing}) => inBox(
        StyledListTile(
          leading: isChoosing
              ? StyledCheckbox(value: true, onChanged: (_) {})
              : const SizedBox.square(dimension: 40, child: Text('A')),
          title: const Text('Ana'),
          onPressed: isChoosing ? null : () {},
        ),
      );
      double left() => tester.getTopLeft(find.text('Ana')).dx;
      await tester.pumpWidget(page(isChoosing: false));
      final start = left();
      await tester.pumpWidget(page(isChoosing: true));
      expect(left(), start);
      await tester.pump(const Duration(milliseconds: 60));
      final middle = left();
      expect(middle, lessThan(start));
      // The old one fades out while the new one fades in.
      expect(find.text('A'), findsOne);
      expect(find.byType(StyledCheckbox), findsOne);
      await tester.pumpAndSettle();
      expect(left(), start - 40 + 20);
      expect(find.text('A'), findsNothing);
    });

    testWidgets('keeps its content while it becomes something else', (
      tester,
    ) async {
      Widget page({required bool isButton, required bool hasSwitch}) => inBox(
        StyledListTile(
          title: const StyledTextField(hintText: 'Name'),
          trailing: hasSwitch
              ? StyledSwitch(
                  value: true,
                  onChanged: (_) {},
                  semanticLabel: 'On',
                )
              : null,
          onPressed: isButton ? () {} : null,
        ),
      );
      await tester.pumpWidget(page(isButton: false, hasSwitch: false));
      await tester.enterText(find.byType(EditableText), 'Ana');
      final field = tester.state(find.byType(EditableText));
      for (final (isButton, hasSwitch) in [
        (true, false),
        (true, true),
        (false, true),
        (false, false),
      ]) {
        await tester.pumpWidget(page(isButton: isButton, hasSwitch: hasSwitch));
        await tester.pumpAndSettle();
        expect(tester.state(find.byType(EditableText)), field);
        expect(find.text('Ana'), findsOne);
      }
    });

    testWidgets('can be the chosen one', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget row({required bool? isChosen, VoidCallback? onPressed}) => inBox(
        StyledListTile(
          title: const Text('Inbox'),
          subtitle: const Text('3 new'),
          selected: isChosen,
          onPressed: onPressed,
        ),
      );
      await tester.pumpWidget(row(isChosen: null));
      final usual = tester.lookIn(tile).color;
      expect(
        tester.heard(RegExp('Inbox')),
        isSemantics(label: 'Inbox\n3 new', hasSelectedState: false),
      );
      for (final onPressed in [null, () {}]) {
        for (final isChosen in [false, true]) {
          await tester.pumpWidget(
            row(isChosen: isChosen, onPressed: onPressed),
          );
          expect(tester.lookIn(tile).color == usual, !isChosen);
          expect(
            tester.heard(RegExp('Inbox')),
            isSemantics(
              label: 'Inbox\n3 new',
              hasSelectedState: true,
              isSelected: isChosen,
              isButton: onPressed != null,
              hasTapAction: onPressed != null,
            ),
          );
        }
      }
      semantics.dispose();
    });

    testWidgets('has a line around the chosen one for strong contrasts', (
      tester,
    ) async {
      Future<BorderSide?> line({required bool isChosen}) async {
        await tester.pumpWidget(
          app(
            // Nobody could see this color on a white page.
            theme: const StyledThemeData(accentColor: yellow),
            StyledListTile(title: const Text('Inbox'), selected: isChosen),
          ),
        );
        await tester.pumpAndSettle();
        return tester.lookIn(tile).side;
      }

      expect(await line(isChosen: true), isNull);
      tester.wantContrast();
      expect(await line(isChosen: false), isNull);
      final chosen = await line(isChosen: true);
      expect(contrast(chosen!.color, paper), greaterThan(3));
    });

    testWidgets('can be disabled', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final hasCallback in [true, false]) {
        var taps = 0;
        await tester.pumpWidget(
          inBox(
            StyledListTile(
              title: const Text('Bluetooth'),
              enabled: false,
              onPressed: hasCallback ? () => taps++ : null,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(tile, warnIfMissed: false);
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.enter);
        expect(taps, 0);
        expect(tester.lookIn(tile).opacity, 0.4);
        expect(
          tester.heard('Bluetooth'),
          isSemantics(hasEnabledState: true, isEnabled: false),
        );
      }
      semantics.dispose();
    });

    testWidgets('can get the focus', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        inBox(
          StyledListTile(
            title: const Text('Inbox'),
            focusNode: node,
            autofocus: true,
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(node.hasPrimaryFocus, isTrue);
    });
  });

  group('A StyledListTile with a control', () {
    final controls = <String, Widget Function(bool, ValueChanged<bool>?)>{
      'switch': (value, onChanged) => StyledListTile(
        title: const Text('Dark mode'),
        subtitle: const Text('It saves power'),
        trailing: StyledSwitch(value: value, onChanged: onChanged),
      ),
      'checkbox': (value, onChanged) => StyledListTile(
        leading: StyledCheckbox(value: value, onChanged: onChanged),
        title: const Text('Dark mode'),
        subtitle: const Text('It saves power'),
      ),
    };

    for (final MapEntry(key: name, value: build) in controls.entries) {
      final isSwitch = name == 'switch';
      testWidgets('is that $name', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(inBox(Keeper(false, builder: build)));
        void expectHeard({required bool isOn}) =>
            expect(tester.semantics.simulatedAccessibilityTraversal(), [
              isSemantics(
                label: 'Dark mode\nIt saves power',
                hasTapAction: true,
                hasEnabledState: true,
                isEnabled: true,
                hasToggledState: isSwitch,
                hasCheckedState: !isSwitch,
                isToggled: isSwitch && isOn,
                isChecked: !isSwitch && isOn,
                isButton: false,
              ),
            ]);
        expectHeard(isOn: false);
        await tester.tap(find.text('Dark mode'));
        await tester.pumpAndSettle();
        expect(tester.kept<bool>(), isTrue);
        expectHeard(isOn: true);
        await tester.tapAt(tester.getTopLeft(tile) + const Offset(2, 2));
        await tester.pumpAndSettle();
        expect(tester.kept<bool>(), isFalse);
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pressKey(LogicalKeyboardKey.space);
        expect(tester.kept<bool>(), isTrue);
        // There is nothing else in it that could have the focus.
        await tester.pressTabAtTheEnd();
        await tester.pressKey(LogicalKeyboardKey.space);
        expect(tester.kept<bool>(), isFalse);
        semantics.dispose();
      });

      testWidgets('is disabled if the $name is', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(inBox(build(false, null)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dark mode'), warnIfMissed: false);
        expect(
          tester.heard(RegExp('Dark mode')),
          isSemantics(hasEnabledState: true, isEnabled: false),
        );
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    testWidgets('is that radio button', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        inBox(
          Keeper(
            'Small',
            builder: (size, onChanged) => StyledRadioGroup.custom(
              value: size,
              onChanged: onChanged,
              semanticLabel: 'Size',
              child: StyledListSection(
                children: [
                  for (final size in ['Small', 'Large'])
                    StyledListTile(
                      title: Text(size),
                      trailing: StyledRadio(value: size),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      void expectHeard(String chosen) {
        for (final size in ['Small', 'Large']) {
          expect(
            tester.heard(size),
            isSemantics(
              label: size,
              isInMutuallyExclusiveGroup: true,
              hasCheckedState: true,
              isChecked: size == chosen,
            ),
          );
        }
      }

      expectHeard('Small');
      await tester.tap(find.text('Large'));
      await tester.pumpAndSettle();
      expect(tester.kept<String>(), 'Large');
      expectHeard('Large');
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(tester.kept<String>(), 'Small');
      semantics.dispose();
    });

    testWidgets('does something else with its own callback', (tester) async {
      final semantics = tester.ensureSemantics();
      final log = <Object>[];
      await tester.pumpWidget(
        inBox(
          StyledListTile(
            title: const Text('Dark mode'),
            onPressed: () => log.add('open'),
            trailing: StyledSwitch(
              value: false,
              semanticLabel: 'On',
              onChanged: log.add,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Dark mode'));
      await tester.tap(find.byType(StyledSwitch));
      await tester.pumpAndSettle();
      expect(log, ['open', true]);
      expect(tester.semantics.simulatedAccessibilityTraversal(), [
        isSemantics(label: 'Dark mode', isButton: true),
        isSemantics(label: 'On', hasToggledState: true),
      ]);
      // Each of them can have the focus.
      log.clear();
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(log, ['open', true]);
      semantics.dispose();
    });

    testWidgets('has the same place for it as without', (tester) async {
      Widget row(VoidCallback? onPressed) => inBox(
        StyledListTile(
          title: const Text('Dark mode'),
          onPressed: onPressed,
          trailing: StyledSwitch(
            value: false,
            semanticLabel: 'On',
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpWidget(row(null));
      final size = tester.getSize(tile);
      final title = tester.getRect(find.text('Dark mode'));
      await tester.pumpWidget(row(() {}));
      expect(tester.getSize(tile), size);
      expect(tester.getRect(find.text('Dark mode')), title);
    });
  });

  group('A StyledListSection', () {
    Widget rows(
      List<String> names, {
      String? headerText,
      String? footerText,
      Style? style,
    }) => StyledListSection(
      headerText: headerText,
      footerText: footerText,
      style: style,
      children: [
        for (final name in names)
          StyledListTile(
            key: ValueKey(name),
            title: Text(name),
            onPressed: () {},
          ),
      ],
    );

    testWidgets('has a line between its rows', (tester) async {
      await tester.pumpWidget(inBox(rows(['A'])));
      final one = tester.getSize(find.byType(StyledListSection)).height;
      expect(one, tester.getSize(tile).height);
      await tester.pumpWidget(inBox(rows(['A', 'B', 'C'])));
      await tester.pumpAndSettle();
      final all = tester.getSize(find.byType(StyledListSection)).height;
      expect(all, 3 * one + 2);
      // Those of the last two can be seen.
      final places = [
        for (var i = 0; i < 3; i++) tester.getRect(find.byType(Line).at(i)),
      ];
      for (final (index, place) in places.indexed.skip(1)) {
        expect(place.top, tester.getRect(tile.at(index - 1)).bottom);
        expect(place.bottom, tester.getRect(tile.at(index)).top);
        expect(place.width, 320);
      }
    });

    testWidgets('is read in order, and has a heading', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        inBox(
          rows(['A', 'B'], headerText: 'Letters', footerText: 'There are more'),
        ),
      );
      expect(tester.semantics.simulatedAccessibilityTraversal(), [
        isSemantics(label: 'Letters', isHeader: true),
        isSemantics(label: 'A', isButton: true),
        isSemantics(label: 'B', isButton: true),
        isSemantics(label: 'There are more', isHeader: false),
      ]);
      semantics.dispose();
    });

    testWidgets('opens and closes its rows', (tester) async {
      const all = ['A', 'B', 'C', 'D'];
      double height() => tester.getSize(find.byType(StyledListSection)).height;
      Future<double> freshHeight(List<String> names) async {
        await tester.pumpWidget(
          app(key: UniqueKey(), SizedBox(width: 320, child: rows(names))),
        );
        await tester.pumpAndSettle();
        return height();
      }

      for (final (before, after) in [
        (all, ['A', 'C', 'D']),
        (all, ['B', 'C', 'D']),
        (all, ['A', 'B', 'C']),
        (all, <String>[]),
        (['B'], all),
        (['A', 'D'], all),
      ]) {
        final end = await freshHeight(after);
        final start = await freshHeight(before);
        await tester.pumpWidget(
          app(
            key: tester.widget(find.byType(WidgetsApp)).key,
            SizedBox(width: 320, child: rows(after)),
          ),
        );
        await tester.pump();
        expect(height(), start);
        final heights = [start];
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          heights.add(height());
        }
        expect(heights.last, end, reason: '$before to $after');
        for (var i = 1; i < heights.length; i++) {
          final step = (heights[i] - heights[i - 1]) / (end - start);
          expect(step, inInclusiveRange(0, 0.4), reason: '$heights');
        }
        expect([
          for (final name in all)
            if (find.text(name).hitTestable().evaluate().isNotEmpty) name,
        ], after);
      }
    });

    testWidgets('lets a row go to somewhere else at once', (tester) async {
      // For example to another list. It keeps its state on the way there.
      final row = GlobalKey();
      Widget lists({required bool isDone}) => inBox(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final has in [!isDone, isDone])
              StyledListSection(
                children: [
                  const StyledListTile(title: Text('A')),
                  if (has) StyledListTile(key: row, title: const Text('B')),
                ],
              ),
          ],
        ),
      );
      await tester.pumpWidget(lists(isDone: false));
      for (final isDone in [true, false, true]) {
        await tester.pumpWidget(lists(isDone: isDone));
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.byKey(row), findsOne);
        await tester.pumpAndSettle();
        expect(find.text('B'), findsOne);
      }
    });

    testWidgets('has the same color in all of its rows', (tester) async {
      // Two layers of this would be darker than one.
      await tester.pumpWidget(
        pictured(
          inBox(rows(['A', 'B'], style: const Style(color: Color(0x40FF0000)))),
        ),
      );
      await tester.pumpAndSettle();
      Future<Color> color() async =>
          (await exactPicture(tester))
              .at(tester.getRect(tile.first).centerRight.translate(-20, 0));
      final before = await color();
      expect(before.g, moreOrLessEquals(0.75, epsilon: 0.01));
      await tester.pumpWidget(
        pictured(
          inBox(rows(['B', 'A'], style: const Style(color: Color(0x40FF0000)))),
        ),
      );
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        // The line between them can be there, too.
        expect((await color()).g, greaterThan(0.7));
      }
    });

    testWidgets('has rows with the corners of its box', (tester) async {
      Future<List<ShapeBorder?>> shapes(
        ShapeBorder shape, {
        EdgeInsets padding = EdgeInsets.zero,
        TextDirection direction = TextDirection.ltr,
      }) async {
        await tester.pumpWidget(
          app(
            direction: direction,
            rows(['A', 'B', 'C'], style: Style(shape: shape, padding: padding)),
          ),
        );
        await tester.pumpAndSettle();
        return [for (var i = 0; i < 3; i++) tester.lookIn(tile.at(i)).shape];
      }

      const one = Radius.circular(20), two = Radius.circular(12);
      const three = Radius.circular(8), four = Radius.circular(4);
      const top = BorderRadius.only(topLeft: one, topRight: two);
      const bottom = BorderRadius.only(bottomLeft: three, bottomRight: four);
      for (final (shape, inside) in <(OutlinedBorder, _WithCorners)>[
        (
          const RoundedRectangleBorder(side: BorderSide(color: red)),
          (corners) => RoundedRectangleBorder(borderRadius: corners),
        ),
        (
          const RoundedSuperellipseBorder(side: BorderSide(color: red)),
          (corners) => RoundedSuperellipseBorder(borderRadius: corners),
        ),
        (
          const ContinuousRectangleBorder(side: BorderSide(color: red)),
          (corners) => ContinuousRectangleBorder(borderRadius: corners),
        ),
        (
          const BeveledRectangleBorder(side: BorderSide(color: red)),
          (corners) => BeveledRectangleBorder(borderRadius: corners),
        ),
        (
          const RectangleShapeBorder(side: BorderSide(color: red)),
          (corners) => RectangleShapeBorder(borderRadius: corners),
        ),
        (
          const RoundedRectangleShapeBorder(side: BorderSide(color: red)),
          (corners) => RoundedRectangleShapeBorder(borderRadius: corners),
        ),
      ]) {
        final box = switch (inside(top + bottom)) {
          final OutlinedBorder all => all.copyWith(side: shape.side),
        };
        expect(await shapes(box), [
          inside(top),
          inside(BorderRadius.zero),
          inside(bottom),
        ]);
      }
      // One of the corners can be at the start.
      const atStart = BorderRadiusDirectional.only(topStart: one);
      expect(
        await shapes(
          const BeveledRectangleBorder(borderRadius: atStart),
          direction: TextDirection.rtl,
        ),
        const [
          BeveledRectangleBorder(
            borderRadius: BorderRadius.only(topRight: one),
          ),
          BeveledRectangleBorder(),
          BeveledRectangleBorder(),
        ],
      );
      // This cuts off the rows by itself.
      expect(
        await shapes(const StadiumBorder(side: BorderSide(color: red))),
        everyElement(const RoundedRectangleBorder()),
      );
      // They don't touch the box any more.
      expect(
        await shapes(
          const BeveledRectangleBorder(borderRadius: top),
          padding: const EdgeInsets.all(4),
        ),
        everyElement(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    });

    testWidgets('shows which row has the focus beside any border', (
      tester,
    ) async {
      Future<List<Color>> colors(BorderSide side) async {
        await tester.pumpWidget(
          filmed(
            app(
              key: ValueKey(side),
              StyledListSection(
                style: Style(side: side),
                children: [
                  StyledListTile(
                    title: const Text('A'),
                    style: const Style(color: yellow),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pressKey(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        final edge = tester.getRect(tile).centerLeft;
        return [
          for (var x = 0; x < 7; x++)
            await colorAt(tester, edge + Offset(x + 0.5, 0)),
        ];
      }

      expect(await colors(const BorderSide(color: red, width: 4)), [
        ...[red, red, red, red],
        ...[ink, ink],
        yellow,
      ]);
      // This one is around the box.
      expect(
        await colors(
          const BorderSide(
            color: red,
            width: 4,
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
        [ink, ink, yellow, yellow, yellow, yellow, yellow],
      );
      expect(await colors(BorderSide.none), [
        ...[ink, ink],
        ...[yellow, yellow, yellow, yellow, yellow],
      ]);
      // The line can be seen through this one.
      final faint = await colors(
        BorderSide(color: red.withValues(alpha: 0.1), width: 1),
      );
      expect(faint.skip(1), [ink, yellow, yellow, yellow, yellow, yellow]);
    });

    testWidgets('has a border in front of its rows', (tester) async {
      await tester.pumpWidget(
        filmed(
          inBox(
            StyledListSection(
              style: const Style(side: BorderSide(color: red, width: 4)),
              children: [
                for (final name in ['A', 'B'])
                  StyledListTile(
                    title: Text(name),
                    style: const Style(color: blue),
                  ),
              ],
            ),
          ),
        ),
      );
      for (var i = 0; i < 2; i++) {
        final row = tester.getRect(tile.at(i));
        final edge = row.centerLeft;
        expect(await colorAt(tester, edge + const Offset(2, 0)), red);
        expect(await colorAt(tester, edge + const Offset(6, 0)), blue);
      }
    });

    testWidgets('has texts that come and go', (tester) async {
      Widget page({required bool hasTexts}) => inBox(
        rows(
          ['A'],
          headerText: hasTexts ? 'Letters' : null,
          footerText: hasTexts ? 'There are more' : null,
        ),
      );
      double height() => tester.getSize(find.byType(StyledListSection)).height;
      await tester.pumpWidget(page(hasTexts: false));
      final start = height();
      await tester.pumpWidget(page(hasTexts: true));
      await tester.pump(const Duration(milliseconds: 60));
      final middle = height();
      expect(middle, greaterThan(start));
      await tester.pumpAndSettle();
      expect(height(), greaterThan(middle));
      await tester.pumpWidget(page(hasTexts: false));
      await tester.pumpAndSettle();
      expect(height(), start);
      expect(find.text('Letters'), findsNothing);
    });

    testWidgets('makes space for a longer text', (tester) async {
      tester.resize(const Size(420, 420));
      const long =
          'There are 3 more of them, but nobody has written them down until '
          'now, so you have to ask.';
      Widget page(String text) => filmed(
        app(
          fontFamily: 'Roboto',
          SizedBox(
            width: 320,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                rows(['A'], headerText: 'Letters', footerText: text),
                const Text('below'),
              ],
            ),
          ),
        ),
      );
      double place() => tester.getTopLeft(find.text('below')).dy;
      await tester.pumpWidget(page('There are 2 more'));
      for (final text in [long, 'There are 2 more']) {
        final places = [place()];
        final change = await film(
          tester,
          () => tester.pumpWidget(page(text)),
          onFrame: (_) => places.add(place()),
        );
        expectSmooth(change, text);
        final all = places.last - places.first;
        expect(all.abs(), greaterThan(10));
        for (var i = 1; i < places.length; i++) {
          expect(
            (places[i] - places[i - 1]) / all,
            inInclusiveRange(0, 0.4),
            reason: '$places',
          );
        }
      }
      // Numbers just go on, because that can be in each frame.
      await tester.pumpWidget(page('There are 12 more'));
      expect(find.text('There are 2 more'), findsNothing);
      expect(find.text('There are 12 more'), findsOne);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('has rows that move when they are sorted', (tester) async {
      tester.resize(const Size(420, 420));
      Widget page(List<String> names) =>
          filmed(inBox(rows(names, style: const Style(color: paper))));
      double top(String name) => tester.getTopLeft(find.text(name)).dy;
      await tester.pumpWidget(page(['A', 'B', 'C']));
      final box = tester.getSize(find.byType(StyledListSection));
      final places = {
        for (final name in ['A', 'B', 'C']) name: top(name),
      };
      for (final names in [
        ['C', 'A', 'B'],
        ['A', 'B', 'C'],
        ['C', 'B', 'A'],
      ]) {
        final last = {...places};
        final change = await film(
          tester,
          () => tester.pumpWidget(page(names)),
          onFrame: (_) {
            for (final name in names) {
              expect((top(name) - last[name]!).abs(), lessThan(30));
              last[name] = top(name);
            }
            expect(tester.getSize(find.byType(StyledListSection)), box);
          },
        );
        expectSmooth(change, '$names');
        await tester.pumpAndSettle();
        for (final name in names) {
          places[name] = top(name);
        }
        expect(
          (names.toList()..sort((a, b) => places[a]!.compareTo(places[b]!))),
          names,
        );
        // There is no line above the first one.
        expect(
          tester.getRect(find.byType(StyledListSection)).top,
          tester
              .getRect(
                find.ancestor(of: find.text(names.first), matching: tile),
              )
              .top,
        );
      }
    });

    testWidgets('hides a row behind another one on the way', (tester) async {
      Widget mark(String name, Color color, double left) => Padding(
        key: ValueKey(name),
        padding: EdgeInsets.only(left: left, top: 10, bottom: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox.square(
            key: ValueKey(color),
            dimension: 20,
            child: ColoredBox(color: color),
          ),
        ),
      );
      final one = mark('one', blue, 0), two = mark('two', green, 60);
      for (final isPlain in [true, false]) {
        Widget page({required bool isSorted}) => pictured(
          inBox(
            StyledListSection(
              style: isPlain
                  ? const Style(color: yellow)
                  : const Style(
                      gradient: LinearGradient(colors: [yellow, paper]),
                    ),
              children: isSorted ? [one, two] : [two, one],
            ),
          ),
        );
        await tester.pumpWidget(page(isSorted: true));
        await tester.pumpAndSettle();
        await tester.pumpWidget(page(isSorted: false));
        // The first one is behind the other one when both are at one place.
        Rect place(Color color) => tester.getRect(find.byKey(ValueKey(color)));
        while ((place(blue).top - place(green).top).abs() > 6) {
          await tester.pump(const Duration(milliseconds: 4));
        }
        final pixels = await exactPicture(tester);
        final seen = {
          for (final color in [blue, green])
            color: pixels.at(place(color).center),
        };
        expect(
          seen.entries.where((entry) => entry.key == entry.value),
          // Behind a gradient, a row can't know its color. So both can be seen.
          hasLength(isPlain ? 1 : 2),
          reason: '$seen',
        );
        await tester.pumpAndSettle();
      }
    });

    testWidgets('keeps the state of a row that moves', (tester) async {
      Widget page(List<String> names) => inBox(
        StyledListSection(
          children: [
            for (final name in names)
              StyledTextField(key: ValueKey(name), hintText: name),
          ],
        ),
      );
      await tester.pumpWidget(page(['A', 'B', 'C']));
      await tester.enterText(find.byType(EditableText).at(1), 'something');
      await tester.pumpWidget(page(['C', 'B']));
      await tester.pumpAndSettle();
      expect(find.text('something'), findsOne);
      expect(
        tester.getTopLeft(find.text('something')).dy,
        greaterThan(tester.getTopLeft(find.text('C')).dy),
      );
    });
  });

  group('A StyledSectionHeader', () {
    testWidgets('has something at its end that comes and goes', (tester) async {
      tester.resize(const Size(420, 420));
      for (final direction in TextDirection.values) {
        Widget page({required bool hasButton}) => filmed(
          app(
            direction: direction,
            fontFamily: 'Roboto',
            SizedBox(
              width: 320,
              child: Column(
                children: [
                  StyledSectionHeader(
                    title: 'Photos',
                    trailing: hasButton
                        ? StyledButton.plain(
                            onPressed: () {},
                            child: const Text('Show all'),
                          )
                        : null,
                  ),
                  const Text('below'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpWidget(page(hasButton: false));
        final start = tester.getRect(find.text('below'));
        late double edge;
        for (final hasButton in [true, false]) {
          final places = <double>[];
          final change = await film(
            tester,
            () => tester.pumpWidget(page(hasButton: hasButton)),
            onFrame: (_) {
              places.add(tester.getTopLeft(find.text('below')).dy);
              final button = find.byType(StyledButton);
              if (!tester.any(button)) return;
              // It stays at the end, also while it goes away.
              final place = tester.getRect(button);
              edge = direction == TextDirection.ltr ? place.right : place.left;
              expect(edge, direction == TextDirection.ltr ? 370 : 50);
            },
          );
          expectSmooth(change, 'a button: $hasButton');
          expect(places.toSet().length, greaterThan(5), reason: '$places');
          await tester.pumpAndSettle();
        }
        expect(tester.getRect(find.text('below')), start);
        expect(find.byType(StyledButton), findsNothing);
      }
    });

    testWidgets('has a width of its own in a row', (tester) async {
      for (final (trailing, width) in [
        (null, 84.0),
        (const Text('12'), 240.0),
      ]) {
        await tester.pumpWidget(
          app(
            Row(
              children: [
                StyledSectionHeader(title: 'Photos', trailing: trailing),
                const Text('beside'),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final header = tester.getRect(find.byType(StyledSectionHeader));
        expect(header.width, width);
        expect(tester.getRect(find.text('beside')).left, header.right);
      }
    });

    testWidgets('is a heading with a level', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        inBox(
          StyledSectionHeader(
            title: 'Photos',
            headingLevel: 2,
            trailing: StyledButton.plain(
              onPressed: () {},
              child: const Text('Show all'),
            ),
          ),
        ),
      );
      final title = tester.heard('Photos');
      expect(title, isSemantics(label: 'Photos', isHeader: true));
      expect(title.headingLevel, 2);
      expect(tester.heard('Show all'), isSemantics(isButton: true));
      semantics.dispose();
    });

    testWidgets('has something at its end, or below', (tester) async {
      for (final direction in TextDirection.values) {
        Future<(Rect, Rect, Rect)> places(double width) async {
          await tester.pumpWidget(
            app(
              direction: direction,
              SizedBox(
                width: width,
                child: StyledSectionHeader(
                  title: 'All of our photos',
                  trailing: StyledButton.plain(
                    onPressed: () {},
                    child: const Text('Show all'),
                  ),
                ),
              ),
            ),
          );
          return (
            tester.getRect(find.byType(StyledSectionHeader)),
            tester.getRect(find.text('All of our photos')),
            tester.getRect(find.byType(StyledButton)),
          );
        }

        final isRight = direction == TextDirection.rtl;
        final (all, title, button) = await places(500);
        expect(
          isRight ? title.right : title.left,
          isRight ? all.right : all.left,
        );
        expect(
          isRight ? button.left : button.right,
          isRight ? all.left : all.right,
        );
        // With a margin of 16, its text ends where one in an app bar does.
        final text = tester.getRect(find.text('Show all'));
        expect(isRight ? text.left - all.left : all.right - text.right, 8);
        expect(button.center.dy, moreOrLessEquals(title.center.dy, epsilon: 1));
        final (_, narrow, below) = await places(260);
        expect(below.top, greaterThanOrEqualTo(narrow.bottom));
      }
    });
  });
}

typedef _WithCorners = OutlinedBorder Function(BorderRadius corners);
