import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/quiet_tooltips.dart';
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

  /// The text. If it is empty, nothing appears.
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
          color: base.textOn(base.ink, base.surface),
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
          semanticsTooltip: message.isEmpty ? null : message,
          hoverDelay: const Duration(milliseconds: 500),
          positionDelegate: place,
          animationStyle: animationStyleOf(motion, hidden?.motion ?? motion),
          tooltipBuilder: (context, open) => ExcludeSemantics(
            child: _Tip(
              canOpen: message.isNotEmpty,
              builder: (context) => InPopup(
                child: Part.opening(
                  look: look(RawTooltipPlacement.sideOf(context)),
                  open: open,
                  child: Text(message),
                ),
              ),
            ),
          ),
          child: RawTooltipFocusTrigger(child: child),
        ),
      ),
    );
  }
}

/// A [StyledTooltip] that a component has around its [child], as long as there
/// is a message.
///
/// The [child] keeps its state and its focus when the tooltip comes or goes. An
/// empty one isn't enough: it would hide the tooltip that an app has around the
/// component.
class OptionalTooltip extends StatefulWidget {
  /// Creates a tooltip around a [child].
  const OptionalTooltip({
    super.key,
    required this.message,
    this.placement = RawTooltipPlacement.defaultPlacement,
    required this.child,
  });

  /// The text. Without one, there is no tooltip.
  final String? message;

  /// Where the tooltip appears, if there is enough space.
  final RawPopoverPlacement placement;

  /// What the message is about.
  final Widget child;

  @override
  State<OptionalTooltip> createState() => _OptionalTooltipState();
}

class _OptionalTooltipState extends State<OptionalTooltip> {
  final _child = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final OptionalTooltip(:message, :placement, :child) = widget;
    final kept = KeyedSubtree(key: _child, child: child);
    if (message == null || message.isEmpty) return kept;
    return StyledTooltip(message: message, placement: placement, child: kept);
  }
}

/// What appears, unless something has opened in the meantime. If it is there
/// already, it closes as usual.
class _Tip extends StatefulWidget {
  const _Tip({required this.canOpen, required this.builder});

  final bool canOpen;
  final WidgetBuilder builder;

  @override
  State<_Tip> createState() => _TipState();
}

class _TipState extends State<_Tip> {
  bool? _isShown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isQuiet = QuietTooltips.isQuietAt(context);
    if (_isShown != null) return;
    final isShown = _isShown = widget.canOpen && !isQuiet;
    if (isShown) return;
    // Nobody sees this one. But it would still take the next escape key, which
    // should close the menu.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => RawTooltip.dismissAllToolTips(),
    );
  }

  @override
  Widget build(BuildContext context) =>
      _isShown! ? widget.builder(context) : const SizedBox.shrink();
}
