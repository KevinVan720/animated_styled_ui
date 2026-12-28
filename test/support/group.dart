import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app.dart';

/// Something that a person does.
typedef Doing = Future<void> Function(WidgetTester tester);

/// Some components for the tests that go through all of them. A component that
/// is in here is tested in many ways: see `CONTRIBUTING.md`.
class Group {
  const Group({
    this.onPage = const {},
    this.inFront = const {},
    this.parts = const {},
    this.moves = const {},
    this.scales = const {},
    this.size = const Size(300, 160),
    this.sizeInFront = const Size(400, 400),
  });

  /// Everything that is on a page, with everything that it can have. The names
  /// say what is special about them.
  final Map<String, Widget Function()> onPage;

  /// Everything that appears in front of a page.
  final Map<String, Opening> inFront;

  /// Every style that a theme has for them, by its name in there.
  final Map<String, ThemePart> parts;

  /// What changes a component on a page, and what changes it back.
  final Map<String, (Doing there, Doing back)> moves;

  /// The names of those for which the design check doesn't know what a drag is
  /// like. Somebody drags a ruler as a whole, and it would look for a thumb
  /// there. And a card of a board only comes along after a few pixels.
  final Set<String> scales;

  /// How much space the largest of them needs in a picture.
  final Size size;

  /// The same for what is [inFront] of a page, together with what opens it. In
  /// a picture, it must not cover any texts.
  final Size sizeInFront;
}

/// How something appears in front of a page.
class Opening {
  const Opening(
    this.open, {
    this.opener,
    required this.part,
    required this.text,
    this.close = closeWithEscape,
    this.isModal = false,
  });

  /// Makes it appear. If a function does that, it can take the context of the
  /// [pageIn] a test.
  final Doing open;

  /// The name of the component on the page that opens it, if there is one.
  final String? opener;

  /// The name of its style in a theme.
  final String part;

  /// A text in it.
  final String text;

  /// Makes it go away.
  final Doing close;

  /// Whether nobody can use the page behind it in the meantime.
  final bool isModal;
}

/// What can be different in a part of a component.
enum PartKind {
  /// Its padding: it has as much space as what is in it.
  box,

  /// Its width and its height, as for a thumb or a check mark.
  mark,

  /// Its height and its padding, as for a slider.
  track,

  /// Its height, as for the filled part of a slider.
  fill,

  /// Its margin: it lies behind something else, which gives it a size.
  indicator,

  /// The size of its text.
  text,

  /// Only its color.
  color,
}

/// One of the styles in a theme.
class ThemePart {
  const ThemePart(
    this.component, {
    this.kind = PartKind.box,
    this.usual,
    this.texts = const [],
    this.textsIn = const {},
    this.hasMargin = false,
    this.slides = false,
    this.isBox = true,
    this.least = Size.zero,
  });

  /// The name of a component that has it, or of something in front of a page.
  final String component;

  final PartKind kind;

  /// The sizes that it has without a theme. The docs of its field in
  /// [StyledThemeData] name the same ones.
  final Style? usual;

  /// The texts in it. They have to be easy to read on any color of it.
  final List<String> texts;

  /// The same for other components that have it.
  final Map<String, List<String>> textsIn;

  /// Whether it is a whole component, so that nobody can tap on its margin.
  final bool hasMargin;

  /// Whether it goes to another place when one of [Group.moves] changes the
  /// [component].
  final bool slides;

  /// Whether it is a box that is always there. A part of a text isn't, for
  /// example. Then a test of the component itself has to look at it.
  final bool isBox;

  /// The smallest size of a [PartKind.track] or a [PartKind.mark] that has
  /// enough space for what is in it.
  final Size least;

  /// Something that it can look like instead, with this [size] from 4 to 25.
  Style sized(double size, {bool hasLetters = false}) => switch (kind) {
    PartKind.box => Style(
      padding: EdgeInsets.fromLTRB(size + 6, size, size + 2, size + 1),
      textStyle: hasLetters ? TextStyle(fontSize: 10 + size / 3) : null,
    ),
    PartKind.mark => Style(
      width: least.width + size + 4,
      height: least.height + size + 3,
    ),
    PartKind.track => Style(
      width: least.width == 0 ? null : least.width + size,
      height: least.height + size,
      padding: EdgeInsets.fromLTRB(size, 2, size / 2, 4),
    ),
    PartKind.fill => Style(height: 6 + size),
    PartKind.indicator => Style(
      margin: EdgeInsets.fromLTRB(size / 2, size / 3, size / 4, size / 3),
    ),
    PartKind.text =>
      hasLetters
          ? Style(textStyle: TextStyle(fontSize: 10 + size / 3))
          : const Style(),
    PartKind.color => const Style(),
  };

  /// Something that it can look like instead, with another size.
  Style get other => switch (kind) {
    PartKind.box => const Style(
      padding: EdgeInsetsDirectional.fromSTEB(22, 13, 15, 9),
    ),
    PartKind.mark => Style(width: least.width + 14, height: least.height + 18),
    PartKind.track => Style(
      width: least.width == 0 ? null : least.width + 2,
      height: max(least.height - 8, 12),
      padding: const EdgeInsets.fromLTRB(9, 1, 4, 2),
    ),
    PartKind.fill => const Style(height: 7),
    PartKind.indicator => const Style(margin: EdgeInsets.all(2)),
    PartKind.text => const Style(textStyle: TextStyle(fontSize: 17)),
    PartKind.color => const Style(color: red),
  };
}

/// The page that is behind everything in front of it.
const behind = ValueKey('behind');

/// The context of the page, for a function that opens something.
BuildContext pageIn(WidgetTester tester) => tester.element(find.byKey(behind));

/// Taps on a text.
Doing tapOn(String text) =>
    (tester) => tester.tapAt(tester.getCenter(find.text(text).last));

/// Taps on this place in a window with 420 by 420 pixels.
Doing tapAt(double x, double y) =>
    (tester) => tester.tapAt(Offset(x, y));

/// Presses the escape key.
Future<void> closeWithEscape(WidgetTester tester) =>
    tester.sendKeyEvent(LogicalKeyboardKey.escape);
