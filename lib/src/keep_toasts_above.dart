import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/in_front.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Keeps the messages of `showStyledToast` above its [child], which is
/// something at the bottom of a page.
///
/// ```dart
/// KeepToastsAbove(child: BottomAppBar(child: actions))
/// ```
///
/// A `StyledNavigationBar` does that by itself.
class KeepToastsAbove extends SingleChildRenderObjectWidget {
  /// Creates something that no message covers.
  const KeepToastsAbove({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderKeepToastsAbove(isVisible: _isVisible(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as RenderKeepToastsAbove).isVisible = _isVisible(context);

  /// A page can be behind another one, or hidden in an [IndexedStack].
  static bool _isVisible(BuildContext context) => !isHidden(context);
}

/// Knows where something is that no message should cover.
class RenderKeepToastsAbove extends RenderProxyBox {
  /// Creates the box around it.
  RenderKeepToastsAbove({required this.isVisible});

  static final _all = <RenderKeepToastsAbove>{};

  /// How much is covered at the bottom of an [area] of the [overlay], where
  /// messages with this [maxWidth] and this [alignment] would be.
  static double heightIn(
    RenderBox overlay,
    Rect area, {
    required Alignment alignment,
    required double maxWidth,
  }) {
    final width = min(maxWidth, area.width);
    final left = area.left + (area.width - width) * (alignment.x + 1) / 2;
    var height = 0.0;
    for (final bar in _all) {
      if (!bar.isVisible || !bar.hasSize || bar.owner != overlay.owner) {
        continue;
      }
      final rect = MatrixUtils.transformRect(
        bar.getTransformTo(overlay),
        Offset.zero & bar.size,
      );
      // Something beside them or in the middle of the screen isn't in the way.
      if (rect.center.dy > area.center.dy &&
          rect.left < left + width &&
          rect.right > left) {
        height = max(height, area.bottom - rect.top);
      }
    }
    return height;
  }

  /// Whether the page that it is on can be seen.
  bool isVisible;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _all.add(this);
  }

  @override
  void detach() {
    _all.remove(this);
    super.detach();
  }
}
