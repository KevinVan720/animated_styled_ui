import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/components/chip.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawChipGroup;

import 'support/app.dart';

/// The chip with this label.
Finder _chip(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(StyledChip));

/// The place of the box that can be seen of it.
Rect _box(WidgetTester tester, String label) => tester.getRect(
  find.descendant(of: _chip(label), matching: find.byType(Part)).first,
);

/// The place of its cross.
Rect _cross(WidgetTester tester, String label) => tester.getRect(
  find.descendant(of: _chip(label), matching: find.byType(StyledGlyph)),
);

/// The place of the button around that.
Rect _crossButton(WidgetTester tester, String label) => tester.getRect(
  find.descendant(
    of: find.descendant(of: _chip(label), matching: find.byType(InnerButton)),
    matching: find.byType(Part),
  ),
);

void main() {
  group('StyledChip', () {
    testWidgets('goes on and off', (tester) async {
      await tester.pumpWidget(
        app(
          Keeper(
            false,
            builder: (value, onChanged) => StyledChip(
              label: 'Music',
              selected: value,
              onSelected: onChanged,
            ),
          ),
        ),
      );
      final off = tester.lookIn(_chip('Music')).color;
      await tester.tap(find.text('Music'));
      await tester.pumpAndSettle();
      expect(tester.kept<bool>(), isTrue);
      expect(tester.lookIn(_chip('Music')).color, isNot(off));

      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(_chip('Music')).outline, isNotNull);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(tester.kept<bool>(), isFalse);
      await tester.pressKey(LogicalKeyboardKey.space);
      expect(tester.kept<bool>(), isTrue);
      // Nobody can remove it.
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(tester.kept<bool>(), isTrue);
    });

    testWidgets('can be removed', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        app(
          StyledChip(
            label: 'Music',
            onSelected: (value) => log.add('$value'),
            onDeleted: () => log.add('gone'),
          ),
        ),
      );
      await tester.tapAt(_cross(tester, 'Music').center);
      expect(log, ['gone']);
      await tester.tap(find.text('Music'));
      expect(log, ['gone', 'true']);
      log.clear();

      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(log, ['gone']);
      // Whoever holds the key too long doesn't lose the next one, too.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.backspace);
      expect(log, ['gone', 'gone']);
      // The cross is no stop of its own.
      expect(tester.lookIn(_chip('Music')).outline, isNotNull);
      await tester.pressTabAtTheEnd();
      expect(tester.lookIn(_chip('Music')).outline, isNotNull);
    });

    testWidgets('can be there only to be removed', (tester) async {
      final semantics = tester.ensureSemantics();
      var count = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        app(
          StyledChip(label: 'Music', onDeleted: () => count++, focusNode: node),
        ),
      );
      await tester.tap(find.text('Music'));
      expect(count, 0);
      expect(tester.heard(RegExp('^Music')), isSemantics(label: 'Music'));
      await tester.tapAt(_cross(tester, 'Music').center);
      expect(count, 1);

      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(node.hasPrimaryFocus, isTrue);
      expect(tester.lookIn(_chip('Music')).outline, isNull);
      await tester.pressKey(LogicalKeyboardKey.enter);
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(count, 3);
      semantics.dispose();
    });

    testWidgets('is not removed by a tap on a short name', (tester) async {
      var removed = 0;
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          app(
            direction: direction,
            StyledChip(label: 'C', onDeleted: () => removed++),
          ),
        );
        removed = 0;
        await tester.tap(find.text('C'));
        expect(removed, 0);
        await tester.tapAt(_cross(tester, 'C').center);
        expect(removed, 1);
      }
    });

    testWidgets('is disabled without anything to do', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(const StyledChip(label: 'Music')));
      expect(tester.lookIn(_chip('Music')).opacity, 0.4);
      expect(
        tester.heard('Music'),
        isSemantics(
          label: 'Music',
          isButton: true,
          hasEnabledState: true,
          hasSelectedState: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('says what it is, and what its cross does', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget page({String? semanticLabel}) => app(
        StyledChip(
          label: 'Music',
          semanticLabel: semanticLabel,
          selected: true,
          onSelected: (_) {},
          onDeleted: () {},
        ),
      );
      await tester.pumpWidget(page());
      final chip = tester.heard(RegExp('^Music'));
      expect(
        chip,
        isSemantics(
          label: 'Music',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      final cross = tester.heard('Remove Music');
      expect(
        cross,
        isSemantics(
          label: 'Remove Music',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      expect(cross.rect.size, const Size(40, 40));

      await tester.pumpWidget(page(semanticLabel: 'Songs'));
      expect(tester.heard('Songs'), isNotNull);
      expect(tester.heard('Remove Songs'), isNotNull);
      semantics.dispose();
    });

    testWidgets('has enough space for a finger, twice', (tester) async {
      final log = <String>[];
      Widget page({bool canGo = true, TextDirection? direction}) => app(
        direction: direction ?? TextDirection.ltr,
        StyledChip(
          label: 'A',
          onSelected: (_) => log.add('A'),
          onDeleted: canGo ? () => log.add('gone') : null,
        ),
      );
      await tester.pumpWidget(page(canGo: false));
      expect(tester.getSize(_chip('A')), const Size(40, 40));

      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      final place = tester.getRect(_chip('A'));
      expect(place.size, const Size(80, 40));
      expect(_box(tester, 'A').height, 32);
      Future<List<String>> tap(double x, double y) async {
        log.clear();
        await tester.tapAt(place.topLeft + Offset(x, y));
        return log;
      }

      expect(await tap(1, 1), ['A']);
      expect(await tap(39, 39), ['A']);
      expect(await tap(41, 1), ['gone']);
      expect(await tap(79, 39), ['gone']);
      expect(_cross(tester, 'A').left, greaterThan(place.center.dx));

      await tester.pumpWidget(page(direction: TextDirection.rtl));
      await tester.pumpAndSettle();
      expect(_cross(tester, 'A').right, lessThan(place.center.dx));
      expect(await tap(1, 1), ['gone']);
      expect(await tap(79, 39), ['A']);
    });

    testWidgets('has the focus from the start, or from outside', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      for (final onSelected in [(bool _) {}, null]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            StyledChip(
              label: 'Music',
              onSelected: onSelected,
              onDeleted: () {},
              focusNode: node,
              autofocus: true,
            ),
          ),
        );
        await tester.pump();
        expect(node.hasPrimaryFocus, isTrue);
        node.unfocus();
        await tester.pumpAndSettle();
        node.requestFocus();
        await tester.pumpAndSettle();
        expect(node.hasPrimaryFocus, isTrue);
      }
    });

    testWidgets('makes space for its cross', (tester) async {
      var count = 0;
      Widget page({required bool canGo}) => app(
        StyledChip(
          label: 'Music',
          onSelected: (_) {},
          onDeleted: canGo ? () => count++ : null,
        ),
      );
      await tester.pumpWidget(page(canGo: false));
      final small = _box(tester, 'Music').width;
      expect(find.byType(StyledGlyph), findsNothing);

      await tester.pumpWidget(page(canGo: true));
      final widths = <double>[];
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        widths.add(_box(tester, 'Music').width);
        // It stays off the text.
        final cross = _cross(tester, 'Music');
        expect(
          cross.left,
          greaterThan(tester.getRect(find.text('Music')).right - 3),
        );
        expect(cross.right, lessThan(_box(tester, 'Music').right));
      }
      expect(widths.first, closeTo(small, 3));
      expect(widths.last, greaterThan(small + 15));
      expect(widths, [...widths]..sort());

      // While it goes away, it can't be tapped anymore.
      await tester.pumpWidget(page(canGo: false));
      await tester.pump(const Duration(milliseconds: 32));
      await tester.tapAt(_cross(tester, 'Music').center);
      expect(count, 0);
      await tester.pumpAndSettle();
      expect(find.byType(StyledGlyph), findsNothing);
      expect(_box(tester, 'Music').width, small);
    });

    testWidgets('has no focus anymore when it is only a text', (tester) async {
      Widget page({required bool canSelect}) => app(
        StyledChip(
          label: 'Music',
          onSelected: canSelect ? (_) {} : null,
          onDeleted: () {},
        ),
      );
      await tester.pumpWidget(page(canSelect: true));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(_chip('Music')).outline, isNotNull);
      for (final canSelect in [false, true]) {
        await tester.pumpWidget(page(canSelect: canSelect));
        await tester.pumpAndSettle();
        expect(tester.lookIn(_chip('Music')).outline, isNull);
      }
    });

    testWidgets('fits any look of the small buttons', (tester) async {
      for (final style in const [
        Style(minWidth: 0, minHeight: 0, padding: EdgeInsets.all(1)),
        Style(width: 32, height: 32, padding: EdgeInsets.zero),
        Style(padding: EdgeInsets.all(8), textStyle: TextStyle(fontSize: 18)),
      ]) {
        for (final direction in TextDirection.values) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            app(
              theme: StyledThemeData(innerButton: style),
              direction: direction,
              StyledChip(label: 'Music', onDeleted: () {}),
            ),
          );
          final text = tester.getRect(find.text('Music'));
          final cross = _cross(tester, 'Music'), box = _box(tester, 'Music');
          expect(text.overlaps(cross), isFalse);
          expect(box.expandToInclude(cross), box);
          expect(cross.center.dy, closeTo(box.center.dy, 0.6));
        }
      }
    });

    testWidgets('has all of a large small button in it, beside the text', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        for (final (size, space) in const [
          (Size(26, 26), 4.0),
          (Size(48, 26), 4.0),
          (Size(30, 45), 20.0),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            app(
              direction: direction,
              theme: StyledThemeData(
                innerButton: Style(
                  minWidth: size.width,
                  minHeight: size.height,
                  padding: EdgeInsets.symmetric(horizontal: space, vertical: 4),
                ),
              ),
              StyledChip(label: 'Music', onDeleted: () {}),
            ),
          );
          final box = _box(tester, 'Music'), cross = _cross(tester, 'Music');
          final button = _crossButton(tester, 'Music');
          expect(button.center.dx, closeTo(cross.center.dx, 0.01));
          expect(box.expandToInclude(button.deflate(0.01)), box);
          final text = tester.getRect(find.text('Music'));
          final gap = direction == TextDirection.ltr
              ? button.left - text.right
              : text.left - button.right;
          expect(gap, greaterThanOrEqualTo(-0.01));
          // The usual one has the padding of the chip behind it.
          if (size.width != 26) continue;
          expect(box.height, 32);
          expect(
            direction == TextDirection.ltr
                ? box.right - cross.right
                : cross.left - box.left,
            closeTo(8, 0.6),
          );
        }
      }
    });

    testWidgets('moves its cross along, however large that is', (tester) async {
      Widget page({required double button, required double chip}) => app(
        theme: StyledThemeData(
          motion: const StyleMotion.curve(
            Duration(milliseconds: 200),
            Curves.linear,
          ),
          innerButton: Style(
            minWidth: button,
            padding: EdgeInsets.fromLTRB(button / 3, 4, button / 4, 4),
          ),
          chip: Style(
            padding: EdgeInsets.fromLTRB(9, 5, chip, 5),
            hovered: Style(padding: EdgeInsets.fromLTRB(9, 5, chip + 12, 5)),
          ),
        ),
        StyledChip(label: 'Music', onDeleted: () {}),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      /// Where the button is at each moment of a change, seen from the end.
      Future<void> expectNoJump(Future<void> Function() change) async {
        double place() =>
            _box(tester, 'Music').right -
            _crossButton(tester, 'Music').center.dx;
        final places = [place()];
        await change();
        for (var time = 0; time <= 204; time += 4) {
          await tester.pump(Duration(milliseconds: time == 0 ? 0 : 4));
          places.add(place());
        }
        final way = (places.last - places.first).abs();
        for (final (index, place) in places.skip(1).indexed) {
          expect((place - places[index]).abs(), lessThan(0.3 + way / 25));
        }
      }

      for (final button in [26.0, 38.0, 46.0]) {
        await tester.pumpWidget(page(button: button, chip: 4));
        await tester.pumpAndSettle();
        await expectNoJump(
          () => mouse.moveTo(tester.getCenter(find.text('Music'))),
        );
        await expectNoJump(() => mouse.moveTo(Offset.zero));
        // The theme can also change while it is there.
        await expectNoJump(
          () => tester.pumpWidget(page(button: button + 14, chip: 4)),
        );
        await expectNoJump(
          () => tester.pumpWidget(page(button: button, chip: 9)),
        );
      }
    });

    testWidgets('cuts off a text that is too long', (tester) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 100,
            child: StyledChip(
              label: 'Something that is much too long for this place',
              onDeleted: () {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(StyledChip)), const Size(100, 40));
    });

    testWidgets('can be a part of a field', (tester) async {
      var count = 0;
      Widget page({required bool isFocused}) => app(
        ChipBox(label: 'Music', isFocused: isFocused, onDeleted: () => count++),
      );
      Style look() => tester.lookIn(find.byType(ChipBox));
      await tester.pumpWidget(page(isFocused: false));
      expect(look().outline, isNull);
      // The field knows better what a key does.
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.delete);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(count, 0);
      await tester.tap(find.byType(StyledGlyph));
      expect(count, 1);

      await tester.pumpWidget(page(isFocused: true));
      expect(look().outline, isNotNull);
    });

    testWidgets('says how large it is in the group of ui_core', (tester) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 200,
            child: RawChipGroup(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final label in ['Music', 'Food', 'Something else'])
                  StyledChip(label: label, onSelected: (_) {}),
              ],
            ),
          ),
        ),
      );
      final first = _box(tester, 'Music');
      expect(_box(tester, 'Food').left - first.right, closeTo(8, 0.01));
      expect(_box(tester, 'Something else').top - first.bottom, 8);
    });
  });

  group('StyledChipGroup', () {
    const names = ['Music', 'Food', 'Sports', 'Books', 'Travel', 'Art'];

    Widget chips(
      List<String> names, {
      double width = 260,
      double spacing = 8,
      TextDirection direction = TextDirection.ltr,
      bool canSelect = false,
      ValueChanged<String>? onDeleted,
    }) => app(
      direction: direction,
      SizedBox(
        width: width,
        child: StyledChipGroup(
          spacing: spacing,
          children: [
            for (final name in names)
              StyledChip(
                label: name,
                onSelected: canSelect ? (_) {} : null,
                onDeleted: () => onDeleted?.call(name),
              ),
          ],
        ),
      ),
    );

    /// Where all of the chips are in the group.
    Map<String, Offset> places(WidgetTester tester) => {
      for (final name in names)
        if (find.text(name).evaluate().isNotEmpty)
          name:
              tester.getTopLeft(_chip(name)) -
              tester.getTopLeft(find.byType(StyledChipGroup)),
    };

    testWidgets('puts them into lines with the same space around', (
      tester,
    ) async {
      for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
        debugDefaultTargetPlatformOverride = platform;
        for (final spacing in [8.0, 14.0]) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(chips(names, spacing: spacing));
          final boxes = [for (final name in names) _box(tester, name)];
          final lines = {for (final box in boxes) box.top}.toList();
          expect(lines.length, greaterThan(1));
          expect(lines[1] - lines[0], 32 + spacing);
          expect(boxes[1].left - boxes[0].right, closeTo(spacing, 0.01));
        }
      }
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('starts at the right for a language from the right', (
      tester,
    ) async {
      await tester.pumpWidget(chips(names));
      final group = tester.getRect(find.byType(StyledChipGroup));
      final left = [for (final name in names) tester.getRect(_chip(name))];
      await tester.pumpWidget(chips(names, direction: TextDirection.rtl));
      await tester.pumpAndSettle();
      for (final (index, name) in names.indexed) {
        final rect = tester.getRect(_chip(name));
        expect(rect.top, left[index].top);
        expect(
          group.right - rect.right,
          closeTo(left[index].left - group.left, 0.01),
        );
      }
    });

    testWidgets('closes the gap of one that is gone', (tester) async {
      final semantics = tester.ensureSemantics();
      final log = <String>[];
      await tester.pumpWidget(chips(names));
      final before = places(tester), others = [...names]..remove('Food');
      await tester.pumpWidget(chips(others, onDeleted: log.add));
      // Nothing has moved yet.
      expect(places(tester), before);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final during = places(tester);
      expect(during, contains('Food'));
      // Nobody can do anything with it anymore.
      expect(find.semantics.byLabel('Remove Food'), findsNothing);
      await tester.tapAt(_cross(tester, 'Food').center);
      expect(log, isNot(contains('Food')));

      await tester.pumpAndSettle();
      final after = places(tester);
      expect(after.keys, others);
      expect(after['Music'], before['Music']);
      expect(after['Sports'], before['Food']);
      // It has been on the way from the second line to the first one.
      expect(before['Sports']!.dy, greaterThan(after['Sports']!.dy));
      expect(
        during['Sports']!.dy,
        inExclusiveRange(after['Sports']!.dy, before['Sports']!.dy),
      );
      semantics.dispose();
    });

    testWidgets('can give one to another group', (tester) async {
      final keys = {for (final name in names) name: GlobalKey()};
      Widget group(List<String> names) => StyledChipGroup(
        children: [
          for (final name in names) StyledChip(key: keys[name], label: name),
        ],
      );
      Widget view(int count) => app(
        SizedBox(
          width: 260,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 40,
            children: [
              group([...names.take(count)]),
              group([...names.skip(count)]),
            ],
          ),
        ),
      );
      for (final count in [3, 2, 4, 0, 6]) {
        await tester.pumpWidget(view(count));
        await tester.pump(const Duration(milliseconds: 40));
        expect(find.byType(StyledChip), findsNWidgets(names.length));
      }
      await tester.pumpAndSettle();
      expect(find.byType(StyledChip), findsNWidgets(names.length));
    });

    testWidgets('takes new ones and another order', (tester) async {
      await tester.pumpWidget(chips(['Sports', 'Music', 'Art']));
      final before = places(tester);
      await tester.pumpWidget(chips(['Art', 'Food', 'Music', 'Sports']));
      expect(places(tester)..remove('Food'), before);
      await tester.pumpAndSettle();
      final after = places(tester);
      expect(after['Art'], before['Sports']);
      expect(after['Food']!.dx, greaterThan(after['Art']!.dx));
      expect(after['Food']!.dy, after['Art']!.dy);
    });

    testWidgets('grows and shrinks along with its lines', (tester) async {
      await tester.pumpWidget(chips(names));
      Size size() => tester.getSize(find.byType(StyledChipGroup));
      final high = size().height;
      await tester.pumpWidget(chips([]));
      expect(size().height, high);
      final heights = <double>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        heights.add(size().height);
      }
      expect(heights.last, 0);
      expect(heights.reversed, [...heights]..sort());
      expect(find.byType(StyledChip), findsNothing);
    });

    testWidgets('moves one that does not fit into its line anymore', (
      tester,
    ) async {
      Widget page(String first) => app(
        SizedBox(
          width: 270,
          child: StyledChipGroup(
            children: [
              StyledChip(key: const ValueKey(1), label: first),
              const StyledChip(label: 'Food'),
              const StyledChip(label: 'Sports'),
            ],
          ),
        ),
      );
      await tester.pumpWidget(page('Art'));
      final before = places(tester)['Sports']!;
      await tester.pumpWidget(page('Something longer'));
      // With a key, it is still the same one.
      expect(find.byType(StyledChip), findsNWidgets(3));
      var last = before.dy, most = 0.0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = places(tester)['Sports']!.dy;
        most = most > (now - last).abs() ? most : (now - last).abs();
        last = now;
      }
      expect(last, before.dy + 40);
      expect(most, inExclusiveRange(1, 12));
    });

    testWidgets('has its places at once if only the window changes', (
      tester,
    ) async {
      await tester.pumpWidget(chips(names, width: 700));
      expect(
        {for (final MapEntry(:value) in places(tester).entries) value.dy},
        [places(tester)['Music']!.dy],
      );
      await tester.pumpWidget(chips(names, width: 200));
      final now = places(tester);
      await tester.pumpAndSettle();
      expect(places(tester), now);
    });

    testWidgets('doesn\'t glide for somebody who wants less motion', (
      tester,
    ) async {
      tester.wantLessMotion();
      await tester.pumpWidget(chips(names));
      await tester.pumpWidget(chips([...names]..remove('Food')));
      final now = places(tester);
      expect(now, isNot(contains('Food')));
      await tester.pumpAndSettle();
      expect(places(tester), now);
    });

    testWidgets('gives the focus to the next one', (tester) async {
      var left = names;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => chips(
            left,
            canSelect: true,
            onDeleted: (name) => setState(() => left = [...left]..remove(name)),
          ),
        ),
      );
      String focused() => tester
          .widget<StyledChip>(
            find.ancestor(
              of: find.byElementPredicate(
                (element) => element == primaryFocus!.context,
              ),
              matching: find.byType(StyledChip),
            ),
          )
          .label;

      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(), 'Food');
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(focused(), 'Sports');
      // The next key can come while the others are still on their way.
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      expect(focused(), 'Travel');
      await tester.pressKey(LogicalKeyboardKey.delete);
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(left, ['Music']);
      expect(focused(), 'Music');
      await tester.pressKey(LogicalKeyboardKey.delete);
      expect(left, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lets the arrow keys move between them', (tester) async {
      await tester.pumpWidget(chips(names, canSelect: true));
      String? focused() => names
          .where((name) => tester.lookIn(_chip(name)).outline != null)
          .singleOrNull;
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(focused(), 'Music');
      await tester.pressKey(LogicalKeyboardKey.arrowRight);
      expect(focused(), 'Food');
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(focused(), isNot(anyOf('Music', 'Food')));
      await tester.pressKey(LogicalKeyboardKey.arrowUp);
      expect(focused(), anyOf('Music', 'Food'));
      // In a browser, they scroll the page.
    }, skip: kIsWeb);

    testWidgets('can have the same label twice, and other things', (
      tester,
    ) async {
      Widget page(int count) => app(
        StyledChipGroup(
          children: [
            for (var i = 0; i < count; i++) const StyledChip(label: 'Music'),
            const StyledTag(label: 'New'),
            StyledIconButton(
              onPressed: () {},
              semanticLabel: 'Add',
              icon: const StyledGlyph(RawGlyph.add),
            ),
          ],
        ),
      );
      await tester.pumpWidget(page(2));
      expect(find.text('Music'), findsNWidgets(2));
      final middle = tester.getCenter(find.byType(StyledTag)).dy;
      expect(tester.getCenter(find.text('Music').first).dy, closeTo(middle, 1));
      expect(
        tester.getCenter(find.byType(StyledIconButton)).dy,
        closeTo(middle, 1),
      );
      await tester.pumpWidget(page(1));
      await tester.pumpAndSettle();
      expect(find.text('Music'), findsOneWidget);
    });
  });
}
