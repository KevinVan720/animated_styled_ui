import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core/ui_core.dart' show RawButton;

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';

void main() {
  setUpAll(loadFonts);

  /// What has been done.
  final log = <String>[];
  setUp(log.clear);

  final items = [
    StyledMenuItem(label: 'Save as', onPressed: () => log.add('save as')),
    StyledMenuItem(label: 'Save a copy', onPressed: () => log.add('copy')),
  ];

  StyledSplitButton split({
    bool isEnabled = true,
    bool hasMenu = true,
    Style? style,
    Style? menuStyle,
    Style? itemStyle,
    String text = 'Save',
    String? semanticLabel,
    String? menuSemanticLabel,
    FocusNode? focusNode,
    bool autofocus = false,
  }) => StyledSplitButton(
    onPressed: isEnabled ? () => log.add('save') : null,
    items: hasMenu ? items : const [],
    style: style,
    menuStyle: menuStyle,
    itemStyle: itemStyle,
    semanticLabel: semanticLabel,
    menuSemanticLabel: menuSemanticLabel,
    focusNode: focusNode,
    autofocus: autofocus,
    child: Text(text),
  );

  /// The button and the arrow.
  Finder half(int index) => find
      .descendant(
        of: find.byType(StyledSplitButton),
        matching: find.byType(RawButton),
      )
      .at(index);

  /// Where they are, without the space for a finger around them.
  Rect placeOf(WidgetTester tester, int index) => tester.getRect(
    find.descendant(of: half(index), matching: find.byType(Part)),
  );

  Style lookOf(WidgetTester tester, int index) => tester.lookIn(half(index));

  /// Whether the button or the arrow has the focus.
  bool hasFocus(int index) {
    final context = FocusManager.instance.primaryFocus?.context;
    final button = context?.findAncestorWidgetOfExactType<RawButton>();
    return button != null && button == half(index).evaluate().single.widget;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('does one thing, and has a menu with others', (tester) async {
    await tester.pumpWidget(app(split()));
    await tap(tester, find.text('Save'));
    expect(log, ['save']);
    expect(find.text('Save as'), findsNothing);
    await tap(tester, half(1));
    expect(find.text('Save as'), findsOne);
    await tap(tester, find.text('Save a copy'));
    expect(log, ['save', 'copy']);
    expect(find.text('Save as'), findsNothing);
  });

  testWidgets('only closes its menu if somebody taps beside that', (
    tester,
  ) async {
    for (final isEnabled in [true, false]) {
      await tester.pumpWidget(app(split(isEnabled: isEnabled)));
      for (final place in [
        placeOf(tester, 0).center,
        placeOf(tester, 1).center,
        Offset.zero,
      ]) {
        await tap(tester, half(1));
        expect(find.text('Save as'), findsOne);
        await tester.tapAt(place);
        await tester.pumpAndSettle();
        expect(find.text('Save as'), findsNothing, reason: '$place');
      }
      expect(log, isEmpty);
    }
  });

  testWidgets('has no place where a tap is lost', (tester) async {
    await tester.pumpWidget(app(split()));
    final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
    expect(arrow.left - button.right, 2);
    await tester.tapAt(button.centerRight + const Offset(0.5, 0));
    expect(log, ['save']);
    await tester.tapAt(arrow.centerLeft - const Offset(0.5, 0));
    await tester.pumpAndSettle();
    expect(find.text('Save as'), findsOne);
  });

  group('With a keyboard, it', () {
    testWidgets('stops at both, and opens the menu from both', (tester) async {
      await tester.pumpWidget(app(split()));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(hasFocus(0), isTrue);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['save']);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(find.text('Save as'), findsOne);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, ['save', 'copy']);
      expect(hasFocus(0), isTrue);

      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(hasFocus(1), isTrue);
      for (final key in [
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.space,
        LogicalKeyboardKey.arrowDown,
      ]) {
        await tester.pressKey(key);
        expect(find.text('Save as'), findsOne, reason: '$key');
        await tester.pressKey(LogicalKeyboardKey.escape);
        expect(find.text('Save as'), findsNothing, reason: '$key');
        expect(hasFocus(1), isTrue, reason: '$key');
      }
      expect(log, ['save', 'copy']);
    });

    testWidgets('goes on from the arrow after a tap on it', (tester) async {
      await tester.pumpWidget(app(split()));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tap(tester, half(1));
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(find.text('Save as'), findsNothing);
      // Nobody wants to save because of that.
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(log, isEmpty);
      expect(find.text('Save as'), findsOne);
    });

    testWidgets('does nothing if there is no menu', (tester) async {
      await tester.pumpWidget(app(split(hasMenu: false)));
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(hasFocus(0), isTrue);
      await tester.pressKey(LogicalKeyboardKey.arrowDown);
      expect(find.text('Save as'), findsNothing);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(hasFocus(1), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('can have the focus from the start, or from outside', (
      tester,
    ) async {
      await tester.pumpWidget(app(split(autofocus: true)));
      await tester.pumpAndSettle();
      expect(hasFocus(0), isTrue);
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(app(key: UniqueKey(), split(focusNode: node)));
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(hasFocus(0), isTrue);
    });
  });

  testWidgets('has two names for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(split()));
    expect(
      tester.heard('Save'),
      isSemantics(
        label: 'Save',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        hasExpandedState: false,
      ),
    );
    expect(
      tester.heard('More options'),
      isSemantics(
        label: 'More options',
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );
    await tap(tester, half(1));
    expect(find.semantics.byLabel('Save as'), findsOne);
    await tap(tester, find.text('Save as'));

    await tester.pumpWidget(
      app(split(semanticLabel: 'Save the page', menuSemanticLabel: 'Others')),
    );
    expect(find.semantics.byLabel('Save'), findsNothing);
    expect(tester.heard('Save the page'), isSemantics(isButton: true));
    expect(tester.heard('Others'), isSemantics(isButton: true));
    semantics.dispose();
  });

  testWidgets('says all that is in it, and which item is selected', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(
        StyledSplitButton(
          onPressed: () {},
          items: [
            StyledMenuItem(
              label: 'Merge',
              onPressed: () {},
              selected: true,
              trailing: const Text('default'),
            ),
            StyledMenuItem(label: 'Squash', onPressed: () {}),
          ],
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [Text('Merge'), Text('3 commits')],
          ),
        ),
      ),
    );
    expect(tester.heard('Merge\n3 commits'), isSemantics(isButton: true));
    await tap(tester, half(1));
    expect(
      tester.heard('Merge\ndefault'),
      isSemantics(role: SemanticsRole.menuItem, isSelected: true),
    );
    expect(
      tester.heard('Squash'),
      isSemantics(role: SemanticsRole.menuItem, isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('can have only one half that does something', (tester) async {
    final semantics = tester.ensureSemantics();
    Matcher isOn(bool isEnabled) =>
        isSemantics(hasEnabledState: true, isEnabled: isEnabled);

    await tester.pumpWidget(app(split(isEnabled: false)));
    expect(tester.heard('Save'), isOn(false));
    expect(tester.heard('More options'), isOn(true));
    expect(lookOf(tester, 0).opacity, lessThan(1));
    expect(lookOf(tester, 1).opacity, anyOf(isNull, 1));
    await tap(tester, half(0));
    expect(log, isEmpty);
    await tap(tester, half(1));
    await tap(tester, find.text('Save as'));
    expect(log, ['save as']);

    await tester.pumpWidget(app(split(hasMenu: false)));
    await tester.pumpAndSettle();
    expect(tester.heard('Save'), isOn(true));
    expect(tester.heard('More options'), isOn(false));
    expect(lookOf(tester, 0).opacity, anyOf(isNull, 1));
    expect(lookOf(tester, 1).opacity, lessThan(1));
    await tap(tester, half(1));
    expect(find.text('Save as'), findsNothing);
    semantics.dispose();
  });

  group('It looks', () {
    /// A [StyledButton] and a [StyledSplitButton] with the same [style].
    Widget both({
      Style? style,
      bool isSecondary = false,
      bool isEnabled = true,
      StyledThemeData? theme,
    }) {
      void save() => log.add('save');
      const text = Text('Save');
      return filmed(
        app(
          theme: theme,
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 40,
            children: [
              if (isSecondary) ...[
                StyledButton.secondary(
                  onPressed: isEnabled ? save : null,
                  style: style,
                  child: text,
                ),
                StyledSplitButton.secondary(
                  onPressed: isEnabled ? save : null,
                  items: isEnabled ? items : const [],
                  style: style,
                  child: text,
                ),
              ] else ...[
                StyledButton(
                  onPressed: isEnabled ? save : null,
                  style: style,
                  child: text,
                ),
                StyledSplitButton(
                  onPressed: isEnabled ? save : null,
                  items: isEnabled ? items : const [],
                  style: style,
                  child: text,
                ),
              ],
            ],
          ),
        ),
      );
    }

    Rect buttonOf(WidgetTester tester) => tester.getRect(
      find.descendant(
        of: find.byType(StyledButton),
        matching: find.byType(Part),
      ),
    );

    testWidgets('like a button', (tester) async {
      for (final isSecondary in [false, true]) {
        await tester.pumpWidget(
          both(
            isSecondary: isSecondary,
            theme: const StyledThemeData(
              button: Style(
                color: blue,
                minHeight: 50,
                textStyle: TextStyle(fontSize: 17),
              ),
              secondaryButton: Style(color: yellow),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final button = tester.lookIn(find.byType(StyledButton));
        final place = buttonOf(tester);
        expect(button.color, isSecondary ? yellow : blue);
        for (final index in [0, 1]) {
          final look = lookOf(tester, index);
          expect(look.color, button.color);
          expect(look.textStyle, button.textStyle);
          expect(placeOf(tester, index).height, place.height);
        }
        expect(placeOf(tester, 0).width, place.width);
        expect(placeOf(tester, 1).width, lessThan(place.width));
      }
    });

    testWidgets('round only at the outside', (tester) async {
      const round = Radius.circular(8);
      BorderRadiusGeometry cornersOf(int index) =>
          (lookOf(tester, index).shape! as RoundedRectangleBorder).borderRadius;
      const left = BorderRadius.horizontal(left: round);
      const right = BorderRadius.horizontal(right: round);
      await tester.pumpWidget(app(split()));
      expect((cornersOf(0), cornersOf(1)), (left, right));
      expect(placeOf(tester, 1).left, greaterThan(placeOf(tester, 0).right));
      await tester.pumpWidget(app(direction: TextDirection.rtl, split()));
      await tester.pumpAndSettle();
      expect((cornersOf(0), cornersOf(1)), (right, left));
      expect(placeOf(tester, 1).right, lessThan(placeOf(tester, 0).left));
    });

    testWidgets('as if both had one border', (tester) async {
      const line = Color(0x661D4ED8);
      await tester.pumpWidget(
        both(
          style: const Style(
            color: paper,
            side: BorderSide(color: line, width: 4),
          ),
        ),
      );
      final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
      expect(button.right - arrow.left, 4);
      final edge = await colorAt(
        tester,
        buttonOf(tester).centerLeft + const Offset(2, 0),
      );
      expect(edge, isNot(paper));
      // It isn't darker where both borders are.
      for (final x in [1.0, 3.0]) {
        final middle = arrow.centerLeft + Offset(x, 0);
        expect(await colorAt(tester, middle), edge);
      }
      for (final x in [-1.0, 5.0]) {
        final beside = arrow.centerLeft + Offset(x, 0);
        expect(await colorAt(tester, beside), paper);
      }
    });

    testWidgets('as if both had one border, also if one is disabled', (
      tester,
    ) async {
      Future<Color> middle(Widget button) async {
        await tester.pumpWidget(filmed(app(button)));
        await tester.pumpAndSettle();
        return colorAt(
          tester,
          placeOf(tester, 1).centerLeft + const Offset(2, 0),
        );
      }

      const style = Style(
        color: paper,
        side: BorderSide(color: red, width: 4),
      );
      expect(await middle(split(style: style)), red);
      expect(await middle(split(style: style, isEnabled: false)), red);
      expect(await middle(split(style: style, hasMenu: false)), red);
      expect(
        await middle(split(style: style, isEnabled: false, hasMenu: false)),
        isNot(red),
      );
    });

    testWidgets('as if both had one gradient', (tester) async {
      await tester.pumpWidget(
        filmed(
          app(
            SizedBox(
              width: 242,
              child: split(
                text: '',
                style: const Style(
                  width: double.infinity,
                  gradient: LinearGradient(
                    colors: [Color(0xFF000000), Color(0xFFFFFFFF)],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final whole = placeOf(tester, 0).expandToInclude(placeOf(tester, 1));
      expect(whole.width, 242);
      for (final share in [0.1, 0.5, 0.8, 0.95]) {
        final color = await colorAt(
          tester,
          Offset(whole.left + whole.width * share, whole.top + 3),
        );
        expect(color.r, closeTo(share, 0.02), reason: '$share');
      }
    });

    testWidgets('and that gradient moves to another one', (tester) async {
      Future<List<Color>> colors(Color first, Color last, Duration time) async {
        await tester.pumpWidget(
          filmed(
            app(
              SizedBox(
                width: 242,
                child: split(
                  text: '',
                  style: Style(
                    width: double.infinity,
                    gradient: LinearGradient(colors: [first, last]),
                    motion: const StyleMotion.curve(
                      Duration(milliseconds: 200),
                      Curves.linear,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(time);
        final whole = placeOf(tester, 0).expandToInclude(placeOf(tester, 1));
        return [
          for (final share in [0.1, 0.5, 0.95])
            await colorAt(
              tester,
              Offset(whole.left + whole.width * share, whole.top + 3),
            ),
        ];
      }

      const black = Color(0xFF000000), white = Color(0xFFFFFFFF);
      final before = await colors(black, white, Duration.zero);
      expect([for (final color in before) color.r], isSorted<num>());
      // In the middle, both ends are the same gray, and so is what is between.
      final half = await colors(
        white,
        black,
        const Duration(milliseconds: 100),
      );
      for (final color in half) {
        expect(color.r, closeTo(0.5, 0.03));
      }
      final after = await colors(white, black, const Duration(seconds: 1));
      expect([for (final color in after) -color.r], isSorted<num>());
    });

    testWidgets('as if both had one shadow', (tester) async {
      const style = Style(
        color: yellow,
        side: BorderSide(color: yellow),
        shape: RoundedRectangleBorder(),
        shadows: [BoxShadow(color: ink, offset: Offset(10, 10))],
      );
      await tester.pumpWidget(both(style: style));
      final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
      // It is below all of both, but not on the other half.
      for (var x = button.left + 11; x < arrow.right + 9; x += 3) {
        final below = Offset(x, button.bottom + 5);
        expect(await colorAt(tester, below), ink, reason: '$x');
      }
      expect(
        await colorAt(tester, arrow.centerLeft + const Offset(4, 0)),
        yellow,
      );
      expect(
        await colorAt(tester, button.centerRight - const Offset(4, 0)),
        yellow,
      );

      // Nobody sees it through a disabled button.
      await tester.pumpWidget(both(style: style, isEnabled: false));
      await tester.pumpAndSettle();
      final faded = await colorAt(
        tester,
        buttonOf(tester).bottomRight - const Offset(4, 4),
      );
      expect(faded, isNot(yellow));
      for (final index in [0, 1]) {
        expect(
          await colorAt(
            tester,
            placeOf(tester, index).bottomRight - const Offset(4, 4),
          ),
          faded,
        );
      }
    });

    testWidgets('different where the focus is', (tester) async {
      await tester.pumpWidget(filmed(app(split())));
      await tester.pressKey(LogicalKeyboardKey.tab);
      final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
      // The ring is also in front of the other half.
      final behindButton = button.centerRight + const Offset(3, 0);
      final beforeArrow = arrow.centerLeft - const Offset(3, 0);
      await tester.pumpWidget(
        filmed(app(split(style: const Style(color: yellow)))),
      );
      await tester.pumpAndSettle();
      expect(await colorAt(tester, behindButton), ink);
      expect(await colorAt(tester, beforeArrow), yellow);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(await colorAt(tester, behindButton), yellow);
      expect(await colorAt(tester, beforeArrow), ink);
    });

    testWidgets('different while the menu is open', (tester) async {
      await tester.pumpWidget(
        app(
          split(
            style: const Style(selected: Style(color: green)),
          ),
        ),
      );
      await tap(tester, half(1));
      expect(lookOf(tester, 0).color, isNot(green));
      expect(lookOf(tester, 1).color, green);
      await tester.pressKey(LogicalKeyboardKey.escape);
      expect(lookOf(tester, 1).color, isNot(green));
    });
  });

  group('Its menu', () {
    testWidgets('looks like any other', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            menu: Style(color: yellow),
            menuItem: Style(textStyle: TextStyle(fontSize: 19)),
          ),
          split(
            menuStyle: const Style(width: 300),
            itemStyle: const Style(textStyle: TextStyle(color: blue)),
          ),
        ),
      );
      await tap(tester, half(1));
      final menu = find.byType(Surface);
      expect(tester.lookIn(menu).color, yellow);
      expect(tester.getSize(menu).width, 300);
      final text = tester.textStyleOf('Save as');
      expect((text.fontSize, text.color), (19, blue));
    });

    testWidgets('opens beside the button, and not beside its margin', (
      tester,
    ) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          app(
            key: UniqueKey(),
            direction: direction,
            split(style: const Style(margin: EdgeInsets.all(30))),
          ),
        );
        await tap(tester, half(1));
        final menu = tester.getRect(find.byType(Surface));
        final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
        expect(menu.top - arrow.bottom, 4);
        // Both end at the same place.
        final isLtr = direction == TextDirection.ltr;
        expect(
          isLtr ? menu.right : menu.left,
          isLtr ? arrow.right : arrow.left,
        );
        expect(
          menu.width,
          greaterThanOrEqualTo(button.expandToInclude(arrow).width),
        );
        await tester.pressKey(LogicalKeyboardKey.escape);
      }
    });
  });

  group('It has space', () {
    testWidgets('for a width of both together', (tester) async {
      Future<(double, double)> widths(Style style) async {
        await tester.pumpWidget(app(split(style: style)));
        await tester.pumpAndSettle();
        final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
        return (button.expandToInclude(arrow).width, arrow.width);
      }

      expect(await widths(const Style(width: 300)), (300, 40));
      expect(await widths(const Style(minWidth: 250)), (250, 40));
      expect(await widths(const Style(maxWidth: 90)), (90, 40));
      expect(await widths(const Style(width: double.infinity)), (800, 40));
    });

    testWidgets('for a long text, and for large letters', (tester) async {
      await tester.pumpWidget(
        app(
          textScale: 2,
          SizedBox(
            width: 280,
            child: Center(child: split(text: 'Save everything that is open')),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
      expect(button.expandToInclude(arrow).width, lessThanOrEqualTo(280));
      expect(button.height, greaterThan(90));
      expect(arrow.height, button.height);
      expect(arrow.width, greaterThanOrEqualTo(40));
    });

    testWidgets('for a finger in any design system', (tester) async {
      await tester.pumpWidget(
        RawTapTargetScope(
          targets: RawTapTargets.material,
          child: app(split(text: 'A')),
        ),
      );
      for (final index in [0, 1]) {
        final target = tester.getSize(
          find.ancestor(
            of: half(index),
            matching: find.byWidgetPredicate(
              (widget) => '${widget.runtimeType}' == 'RawTapTargetPadding',
            ),
          ),
        );
        expect(target.width, greaterThanOrEqualTo(48));
        expect(target.height, greaterThanOrEqualTo(48));
      }
      final button = placeOf(tester, 0), arrow = placeOf(tester, 1);
      expect(arrow.left - button.right, 2);
    });
  });

  group('It moves', () {
    testWidgets('when its text changes', (tester) async {
      await tester.pumpWidget(filmed(app(fontFamily: 'Roboto', split())));
      final short = placeOf(tester, 0).width;
      final widths = <double>{};
      final change = await film(
        tester,
        () => tester.pumpWidget(
          filmed(app(fontFamily: 'Roboto', split(text: 'Save everything'))),
        ),
        onFrame: (_) => widths.add(placeOf(tester, 0).width),
      );
      expectSmooth(change, 'another text');
      await tester.pumpAndSettle();
      expect(placeOf(tester, 0).width, greaterThan(short + 30));
      expect(widths, hasLength(greaterThan(8)));
      expect(widths.first, moreOrLessEquals(short, epsilon: 1));
    });

    testWidgets('when it gets a border', (tester) async {
      const thick = Style(side: BorderSide(color: red, width: 6));
      await tester.pumpWidget(app(split()));
      double overlap() => placeOf(tester, 0).right - placeOf(tester, 1).left;
      expect(overlap(), -2);
      await tester.pumpWidget(app(split(style: thick)));
      final steps = <double>[overlap()];
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 8));
        steps.add(overlap());
      }
      expect(steps.first, moreOrLessEquals(-2, epsilon: 0.1));
      expect(steps.last, moreOrLessEquals(6, epsilon: 0.1));
      for (final (index, step) in steps.skip(1).indexed) {
        expect((step - steps[index]).abs(), lessThan(1.5));
      }
    });
  });
}
