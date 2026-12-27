import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/chart_axes.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_readout.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app.dart';
import 'pixels.dart';

/// The first series is blue, the second one is red, and the third one green.
const colorful = StyledThemeData(chartColors: [blue, red, green]);

/// The box with the numbers of the place that somebody points at.
final readout = find.byType(ChartReadout);

/// A text in there.
Finder inReadout(String text) =>
    find.descendant(of: readout, matching: find.text(text));

/// The box in which a painter of this type draws.
Finder drawnBy<T extends StylePainter>() => find.descendant(
  of: _marksOf<T>(),
  matching: find.byWidgetPredicate(
    // While something fades, the painter isn't a `T`.
    (widget) =>
        widget is StyledContainer &&
        (widget.style.painter is T ||
            '${widget.style.painter.runtimeType}' == '_PainterMix'),
  ),
);

/// What gives something to such a painter.
Finder _marksOf<T extends StylePainter>() => find.byWidgetPredicate(
  (widget) => switch (widget) {
    ChartAxes(:final marks) || MarksBox(:final marks) => marks is T,
    _ => false,
  },
);

/// The smallest box around everything that has exactly this [color] in a
/// [part] of some [pixels].
Rect? colored(Pixels pixels, Color color, [Rect? part]) {
  final argb = color.toARGB32();
  final Rect(:left, :top, :right, :bottom) =
      part ??
      Rect.fromLTWH(0, 0, pixels.width.toDouble(), pixels.height.toDouble());
  Rect? all;
  for (var y = top.ceil(); y < bottom.floor(); y++) {
    for (var x = left.ceil(); x < right.floor(); x++) {
      final place = Offset(x.toDouble(), y.toDouble());
      if (pixels.at(place).toARGB32() != argb) continue;
      final pixel = place & const Size(1, 1);
      all = all?.expandToInclude(pixel) ?? pixel;
    }
  }
  return all;
}

/// What charts draw, and what they say.
extension Charts on WidgetTester {
  /// What a chart draws, or will draw soon.
  T painter<T extends StylePainter>() => switch (widget(_marksOf<T>())) {
    ChartAxes(:final marks) || MarksBox(:final marks) => marks as T,
    _ => throw StateError('There are no marks.'),
  };

  /// What it draws in this frame. While something fades, that isn't a `T`.
  StylePainter painterNow<T extends StylePainter>() =>
      widget<StyledContainer>(drawnBy<T>()).style.painter!;

  /// The place that is as far from the left and from the top of what it draws
  /// as this, from 0 to 1.
  Offset placeIn<T extends StylePainter>(double x, double y) {
    final box = getRect(drawnBy<T>());
    return box.topLeft + Offset(x * box.width, y * box.height);
  }

  /// All texts that the readout shows now, from the top.
  List<String> get read => [
    for (final text in widgetList<Text>(
      find.descendant(of: readout, matching: find.byType(Text)),
    ))
      text.data!,
  ];

  /// Moves a mouse to this place.
  Future<TestGesture> pointAt(Offset place) async {
    final mouse = await createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(place);
    await pumpAndSettle();
    return mouse;
  }
}
