import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// What somebody sees right now, also on the way from one look to another.
extension Seeing on WidgetTester {
  /// Looks at each frame until nothing moves any more.
  ///
  /// It fails if something never stops. [hasRunningAnimations] would never be
  /// false with Flutter 3.47 while a popup is open.
  Future<void> everyFrame(
    FutureOr<void> Function() look, {
    Duration step = const Duration(milliseconds: 16),
  }) async {
    for (var frame = 0; binding.hasScheduledFrame; frame++) {
      expect(frame, lessThan(300), reason: 'It never stops.');
      await pump(step);
      await look();
    }
  }

  /// What this container looks like in this frame.
  Style styleNow(Finder container) => _styleOf(renderObject(container))!;

  /// How well somebody can see something: 1 if nothing around it is
  /// translucent.
  double visibilityOf(Finder finder) {
    var visible = 1.0;
    for (
      RenderObject? box = renderObject(finder);
      box != null;
      box = box.parent
    ) {
      visible *= switch (box) {
        RenderOpacity(:final opacity) => opacity,
        RenderAnimatedOpacity(:final opacity) => opacity.value,
        _ => _styleOf(box)?.opacity ?? 1,
      };
    }
    return visible;
  }

  /// Where somebody sees something, also if it is scaled or turned.
  Rect paintedRectOf(Finder finder) {
    final box = renderObject<RenderBox>(finder);
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  /// How high the line is that the letters of a text stand on.
  double baselineOf(Finder text) {
    final box = renderObject<RenderBox>(text);
    final line = box.getDryBaseline(box.constraints, TextBaseline.alphabetic);
    return box.localToGlobal(Offset(0, line!)).dy;
  }
}

/// The class isn't public, so this has to look for its name.
Style? _styleOf(RenderObject box) => '${box.runtimeType}' == 'RenderStyledBox'
    ? (box as dynamic).style as Style
    : null;
