import 'dart:math' show min;

import 'package:animated_styled_ui/src/above.dart';
import 'package:animated_styled_ui/src/continuing.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/grown_box.dart';
import 'package:animated_styled_ui/src/line.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/scrolled_under.dart';
import 'package:animated_styled_ui/src/surface_header.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Lets something that opens now in this [navigator] grow out of what somebody
/// has just pressed, if the app or its theme wants that, and if things can move.
/// Nothing else that opens later has to do with this anymore.
Growth? growthIn(
  BuildContext context, {
  required NavigatorState navigator,
  required bool? morphs,
}) {
  final opener = Opener.take();
  return (morphs ?? BaseLook.of(context).popupsMorph) && canSlide(context)
      ? opener?.growIn(navigator)
      : null;
}

/// Something in front of the page, with a content that scrolls if there is too
/// little space for it.
///
/// Its padding scrolls along, so nothing is cut off before the edge.
class Surface extends StatelessWidget {
  /// Creates a surface that is just there, or that opens along with [open].
  const Surface({
    super.key,
    required this.look,
    this.open,
    this.isScrollable = true,
    this.isPrimary = false,
    this.isAsWideAsRows = false,
    this.handle,
    this.title,
    this.closeButton,
    this.growth,
    required this.child,
  });

  /// What it looks like. This has to come from `lookInside`.
  final Style look;

  /// How open it is.
  final Animation<double>? open;

  /// Whether the [child] can scroll. If it does that itself, it only gets the
  /// padding.
  final bool isScrollable;

  /// Whether the keys scroll it, wherever the focus is. This is for something
  /// that has a route or a [PrimaryScrollController] of its own.
  final bool isPrimary;

  /// Whether it is only as wide as the widest row in it. Rows fill their width,
  /// so without this it would be as wide as it can.
  ///
  /// This measures all of it from the outside. An [IntrinsicWidth] in it would
  /// do the same at rest. But if the padding of the surface, that of a row and
  /// something in the row change at the same time, the row would jump.
  ///
  /// A [Style.width] without an end has no effect then. For an alert it should
  /// have one, so an alert measures its content on its own.
  final bool isAsWideAsRows;

  /// What a finger can pull. It stays above everything that scrolls, as the
  /// title does.
  final Widget? handle;

  /// The title, such as a [SurfaceTitle].
  final Widget? title;

  /// What closes it, beside the title.
  final Widget? closeButton;

  /// What it knows about the button that it has grown out of.
  final Growth? growth;

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final padding = paddingOf(context, look);
    // If something in there has the focus, there is a line around it. That
    // shouldn't be cut off below the title. If something else scrolls, that
    // starts right below the title.
    final gap = min(padding.top, 4.0);
    Widget content = MovingBox(
      style: Style(
        padding: title == null
            ? padding
            : padding.copyWith(top: isScrollable ? gap : 0),
        childAlignment: look.childAlignment,
        motion: look.motion,
      ),
      child: child,
    );
    if (isScrollable) {
      content = SingleChildScrollView(primary: isPrimary, child: content);
    }
    if (!isPrimary) {
      // On a phone, any list in there would take the scroll controller of the
      // page behind it. That can only have one.
      content = PrimaryScrollController.none(child: content);
    }
    Widget? header = switch (title) {
      null => null,
      final title => SurfaceHeader(
        title: title,
        button: closeButton,
        padding: padding.copyWith(bottom: isScrollable ? 0 : gap),
        motion: look.motion,
      ),
    };
    if (handle case final handle?) {
      header = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(heightFactor: 1, child: handle),
          ?header,
        ],
      );
    }
    if (header != null) {
      content = ScrollNotificationObserver(
        child: Below(
          header: _Lined(child: header),
          child: content,
        ),
      );
    }
    // The padding is in the content already.
    final box = withoutSpace(look).merge(
      Style(
        margin: look.margin,
        width: look.width,
        height: look.height,
        minWidth: look.minWidth,
        maxWidth: look.maxWidth,
        minHeight: look.minHeight,
        maxHeight: look.maxHeight,
        clipBehavior: look.clipBehavior ?? Clip.antiAlias,
        hidden: closedLookIn(context, look.hidden),
      ),
    );
    final ground = BaseLook.of(context).inside(look).page;
    if (growth case final growth?) {
      return Continuing(
        open!,
        builder: (context, open) => GrownBox(
          growth: growth,
          open: open,
          look: box,
          isAsWideAsRows: isAsWideAsRows,
          ground: ground,
          child: content,
        ),
      );
    }
    final surface = switch (open) {
      final open? => Part.opening(
        look: box,
        open: open,
        ground: ground,
        child: content,
      ),
      null => Part(look: box, ground: ground, child: content),
    };
    return isAsWideAsRows ? IntrinsicWidth(child: surface) : surface;
  }
}

/// What stays at the top. While the content goes below it, there is a line.
class _Lined extends StatelessWidget {
  const _Lined({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ScrolledUnder(
    builder: (context, isUnder) => Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: Line(style: isUnder ? null : const Style(opacity: 0)),
            ),
          ),
        ),
      ],
    ),
  );
}
