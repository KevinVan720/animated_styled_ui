import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _segment = find.byWidgetPredicate(
  (widget) => '${widget.runtimeType}' == '_Segment',
);

/// How somebody uses a field for a date or for a time.
extension Typing on WidgetTester {
  /// Taps on something, and waits until everything has stopped.
  Future<void> tapAndWait(Finder finder) async {
    await tap(finder);
    await pumpAndSettle();
  }

  /// Taps on a part of a date or of a time. The first one is 0.
  Future<void> tapOnPart(int index) => tapAndWait(_segment.at(index));

  /// Types something with the keys of a computer.
  Future<void> type(String text) async {
    for (final code in text.codeUnits) {
      final character = String.fromCharCode(code);
      final lower = character.toLowerCase();
      final needsShift = character == ':' || lower != character;
      if (needsShift) await sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await sendKeyEvent(switch (character) {
        ':' => LogicalKeyboardKey.semicolon,
        '\t' => LogicalKeyboardKey.tab,
        _ => LogicalKeyboardKey(lower.codeUnitAt(0)),
      }, character: character);
      if (needsShift) await sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await pump();
    }
    await pumpAndSettle();
  }

  /// The boxes of what somebody can type.
  List<Part> get _boxes => [
    for (var i = 0; i < _segment.evaluate().length; i++)
      widget(
        find.descendant(of: _segment.at(i), matching: find.byType(Part)).first,
      ),
  ];

  /// The text that is in a box.
  String textIn(Widget box) => widget<Text>(
    find.descendant(of: find.byWidget(box), matching: find.byType(Text)),
  ).data!;

  /// What there is to see of a date or a time, part by part.
  List<String> get parts => _boxes.map(textIn).toList();

  /// The part that has the focus, as somebody sees it.
  String? get focusedPart => _boxes
      .where((box) => box.states.contains(WidgetState.focused))
      .map(textIn)
      .singleOrNull;

  /// The texts in something that are chosen there, such as a day.
  List<String> chosenIn(Finder finder) => [
    for (final box in widgetList<Part>(
      find.descendant(of: finder, matching: find.byType(Part)),
    ))
      if (box.states.contains(WidgetState.selected)) textIn(box),
  ];

  /// Shows something in another language.
  Future<void> showIn(
    String language,
    Widget child,
    Widget Function(Widget child) app,
  ) async {
    await pumpWidget(
      app(
        Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: Locale(language),
            delegates: const [RawWidgetsLocalizations.delegate],
            child: Directionality(
              textDirection: Directionality.of(context),
              // What this opens is in the overlay of the whole app.
              child: Overlay.wrap(child: Center(child: child)),
            ),
          ),
        ),
      ),
    );
    await pumpAndSettle();
  }
}
