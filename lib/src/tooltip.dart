import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Says what something is, for example a button with only an icon.
///
/// ```dart
/// StyledTooltip(
///   message: 'Undo',
///   child: StyledButton(onPressed: undo, child: const Icon(undoIcon)),
/// )
/// ```
///
/// It appears while a mouse is over it, after a long press, and for the focus
/// of the keyboard. A screen reader says it, too.
class StyledTooltip extends StatelessWidget {
  /// Creates a tooltip.
  const StyledTooltip({
    super.key,
    required this.message,
    this.placement = RawTooltipPlacement.defaultPlacement,
    this.style,
    required this.child,
  });

  /// The text.
  final String message;

  /// Where the tooltip appears, if there is enough space.
  final RawPopoverPlacement placement;

  /// What it looks like, on top of [StyledThemeData.tooltip]. Its
  /// [Style.hidden] says how it appears.
  final Style? style;

  /// What the message is about.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style look(RawPopoverSide? side) => lookOf(
      context,
      base: base,
      plain: Style(
        maxWidth: 260,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        color: base.ink,
        shape: base.corners(0.75),
        textStyle: TextStyle(
          color: BaseLook.textOn(base.ink, base.surface),
          fontSize: 13,
        ),
        motion: base.motion,
      ).merge(plainClosed(side, Directionality.of(context))),
      part: (theme) => theme.tooltip,
      own: style,
    );
    final Style(:motion!, :hidden) = look(null);
    return MergeSemantics(
      child: RawTooltipPlacement(
        placement: placement,
        builder: (context, place) => RawTooltip(
          semanticsTooltip: message,
          hoverDelay: const Duration(milliseconds: 500),
          positionDelegate: place,
          animationStyle: animationStyleOf(motion, hidden?.motion ?? motion),
          tooltipBuilder: (context, open) => ExcludeSemantics(
            child: Part.opening(
              look: look(RawTooltipPlacement.sideOf(context)),
              open: open,
              child: Text(message),
            ),
          ),
          child: RawTooltipFocusTrigger(child: child),
        ),
      ),
    );
  }
}
