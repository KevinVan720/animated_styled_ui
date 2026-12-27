import 'dart:math' show max;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The look of something that is in front of the page.
Style plainSurface(BaseLook base) => Style(
  color: base.surface,
  shape: base.corners(1.25),
  side: BorderSide(color: base.onSurface.withValues(alpha: 0.14)),
  shadows: BaseLook.shadows,
  textStyle: TextStyle(color: base.onSurface),
  motion: base.motion,
);

/// How such a surface looks before it opens on this [side] of something: a
/// little smaller, and closer to it.
Style plainClosed(RawPopoverSide? side, TextDirection direction) {
  final isMirrored = direction == TextDirection.rtl;
  final (x, y) = switch (side) {
    RawPopoverSide.below => (0.0, 1.0),
    RawPopoverSide.above => (0.0, -1.0),
    RawPopoverSide.start => (isMirrored ? 1.0 : -1.0, 0.0),
    RawPopoverSide.end => (isMirrored ? -1.0 : 1.0, 0.0),
    null => (0.0, 0.0),
  };
  return Style(
    transformAlignment: Alignment(-x, -y),
    hidden: Style(opacity: 0, scale: 0.96, offset: Offset(-x * 6, -y * 6)),
  );
}

/// One row of a menu or of a select, or one of the words [isInBar] that is
/// above a text.
Style plainItem(BaseLook base, {bool isInBar = false}) => Style(
  width: isInBar ? null : double.infinity,
  minWidth: isInBar ? base.target : null,
  // A finger needs a little more space than a mouse.
  minHeight: max(36, base.target),
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
  color: base.tint(0),
  shape: base.corners(0.75),
  textStyle: TextStyle(color: base.ink),
  motion: base.motion,
  selected: const Style(textStyle: TextStyle(fontWeight: FontWeight.w700)),
  disabled: BaseLook.disabled,
);

/// What is in such a row.
class ItemRow extends StatelessWidget {
  /// Creates the content of a row.
  const ItemRow({super.key, this.leading, this.trailing, required this.child});

  /// What is at the start and at the end.
  final Widget? leading, trailing;

  /// What is in between.
  final Widget child;

  @override
  Widget build(BuildContext context) => IconsLikeText(
    child: Row(
      spacing: 10,
      children: [
        ?leading,
        Expanded(child: child),
        ?trailing,
      ],
    ),
  );
}

/// Scrolls the list that something is in, so that it can be seen while it is
/// the active one there.
///
/// Flutter does that, too, but not if the focus goes on at the other end of the
/// list.
class KeepInView extends StatefulWidget {
  /// Creates something in a list.
  const KeepInView({super.key, required this.isActive, required this.child});

  /// Whether it is the one that somebody is at.
  final bool isActive;

  /// What is in the list.
  final Widget child;

  @override
  State<KeepInView> createState() => _KeepInViewState();
}

class _KeepInViewState extends State<KeepInView> {
  @override
  void didUpdateWidget(KeepInView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isActive || oldWidget.isActive) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final list = Scrollable.maybeOf(context)?.position;
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        list
            ?.ensureVisible(
              context.findRenderObject()!,
              alignmentPolicy: policy,
            )
            .ignore();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
