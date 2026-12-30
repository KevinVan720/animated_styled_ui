import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app.dart';
import 'pixels.dart';
import 'seen.dart';

/// What has grown out of something, and its box.
final grown = find.byType(GrowingPopup);
final grownBox = find.descendant(
  of: grown,
  matching: find.byType(StyledContainer),
);

/// What is in each of [growing], and on the card that opens it.
final inside = find.text('Inside'), card = find.text('Card');

/// Everything that can grow out of what somebody has pressed. Menus and popovers
/// aren't here, because they open right at their button.
final growing =
    <String, Future<void> Function(BuildContext context, {bool? morphs})>{
      'A dialog': (context, {morphs}) => showStyledDialog(
        context: context,
        morphs: morphs,
        title: 'Title',
        builder: (_) => const Text('Inside'),
      ),
      'An alert': (context, {morphs}) => showStyledAlert<void>(
        context: context,
        morphs: morphs,
        title: 'Inside',
        actions: const [StyledAlertAction(label: 'OK')],
      ),
      'A bottom sheet': (context, {morphs}) => showStyledBottomSheet(
        context: context,
        morphs: morphs,
        dialogFrom: null,
        title: 'Title',
        builder: (_) => const SizedBox(height: 200, child: Text('Inside')),
      ),
      'A sheet in the middle': (context, {morphs}) => showStyledBottomSheet(
        context: context,
        morphs: morphs,
        title: 'Title',
        builder: (_) => const SizedBox(height: 200, child: Text('Inside')),
      ),
      'A sheet with heights': (context, {morphs}) => showStyledBottomSheet(
        context: context,
        morphs: morphs,
        dialogFrom: null,
        title: 'Title',
        heightFractions: const [0.5, 1],
        builder: (_) => const Text('Inside'),
      ),
      'A side sheet': (context, {morphs}) => showStyledSideSheet(
        context: context,
        morphs: morphs,
        title: 'Title',
        builder: (_) => const Text('Inside'),
      ),
      'An action sheet': (context, {morphs}) => showStyledActionSheet<void>(
        context: context,
        morphs: morphs,
        title: 'Inside',
        actions: const [StyledAlertAction(label: 'Share')],
      ),
      'A command palette': (context, {morphs}) => showStyledCommandPalette(
        context: context,
        morphs: morphs,
        commands: [StyledCommand(label: 'Inside', onPressed: () {})],
      ),
      'A page': (context, {morphs}) => Navigator.push(
        context,
        StyledPageRoute(
          morphs: morphs ?? false,
          builder: (_) => const Center(child: Text('Inside')),
        ),
      ),
    };

/// A card that opens something.
Widget cardThat(VoidCallback? open, {FocusNode? focusNode}) => StyledCard(
  onPressed: open,
  focusNode: focusNode,
  style: const Style(color: yellow, width: 150, height: 100),
  child: const Text('Card'),
);

/// An app with something on its first page.
Widget pageWith(
  WidgetBuilder builder, {
  Alignment alignment = const Alignment(-0.6, -0.5),
  StyledThemeData? theme,
  TextDirection direction = TextDirection.ltr,
  bool disableAnimations = false,
}) => pictured(
  app(
    isCentered: false,
    theme: theme,
    direction: direction,
    disableAnimations: disableAnimations,
    Align(
      alignment: alignment,
      child: Builder(builder: builder),
    ),
  ),
);

extension Growing on WidgetTester {
  /// Where the box is. If there are several, this is the one that was there
  /// first.
  Rect get grownRect => getRect(grownBox.first);

  /// Where the box around [inside] is.
  Rect get newRect => getRect(
    find
        .descendant(
          of: find.ancestor(of: inside, matching: grown),
          matching: find.byType(StyledContainer),
        )
        .first,
  );

  /// The box that somebody sees around this text or icon.
  Rect openerOf(Finder content) => getRect(
    find.ancestor(of: content, matching: find.byType(ButtonFrame)).first,
  );

  /// Where the box is in each frame, until nothing moves any more.
  Future<List<Rect>> followBox() async {
    final way = <Rect>[];
    void look() {
      if (any(grown)) way.add(grownRect);
    }

    look();
    await everyFrame(look);
    return way;
  }

  /// Closes what [inside] is in.
  void close() => Navigator.of(element(inside)).pop();
}

/// A box at the same place as another one.
Matcher isAt(Rect place) => within<Rect>(
  distance: 0.6,
  from: place,
  distanceFunction: (a, b) => [
    a.left - b.left,
    a.top - b.top,
    a.right - b.right,
    a.bottom - b.bottom,
  ].map((side) => side.abs()).reduce((a, b) => a > b ? a : b),
);

/// Each side of the box is on its way from the [start] to the [end], without a
/// jump. It can go a little too far for a moment.
void expectWay(List<Rect> way, Rect start, Rect end) {
  expect(way.length, greaterThan(10));
  expect(way.first, isAt(start));
  expect(way.last, isAt(end));
  for (final side in <double Function(Rect)>[
    (box) => box.left,
    (box) => box.top,
    (box) => box.right,
    (box) => box.bottom,
  ]) {
    final far = (side(end) - side(start)).abs();
    for (var i = 1; i < way.length; i++) {
      final step = (side(way[i]) - side(way[i - 1])).abs();
      expect(step, lessThan(far / 4 + 1), reason: '$i of $way');
    }
    for (final (index, box) in way.indexed) {
      final left = (side(end) - side(box)).abs();
      expect(left, lessThan(far * 1.1 + 1), reason: '$index of $way');
    }
  }
}
