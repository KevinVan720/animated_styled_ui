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
  }) : _onShown = null;

  /// Shows a name that a screen reader already says for the [child]. On an
  /// iPhone and in a browser, it would say it twice.
  const StyledTooltip._ofName(
    this.message, {
    required this.placement,
    required ValueChanged<bool> this._onShown,
    required this.child,
  }) : style = null;

  /// Called with true when a name appears, and with false when it has gone.
  final ValueChanged<bool>? _onShown;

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
    return RawTooltipSemantics(
      child: RawTooltipPlacement(
        placement: placement,
        builder: (context, place) => RawTooltip(
          semanticsTooltip: _onShown != null || message.isEmpty
              ? null
              : message,
          hoverDelay: const Duration(milliseconds: 500),
          positionDelegate: place,
          animationStyle: animationStyleOf(motion, hidden?.motion ?? motion),
          tooltipBuilder: (context, open) => ExcludeSemantics(
            child: _Tip(
              message: message,
              onShown: _onShown,
              builder: (context, message) => InPopup(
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

/// A [StyledTooltip] with the name of a component, as long as that needs one. A
/// screen reader has to say the name anyway, so it doesn't say the tooltip.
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

  /// The name. Without one, there is no tooltip.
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

  /// Whether the tooltip is open. Then it still has to close, also if it has
  /// nothing to say any more.
  bool _isShown = false;

  void _onShown(bool isShown) {
    _isShown = isShown;
    if (isShown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (widget.message ?? '').isEmpty) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final OptionalTooltip(:message, :placement, :child) = widget;
    final kept = KeyedSubtree(key: _child, child: child);
    if (!_isShown && (message ?? '').isEmpty) return kept;
    return StyledTooltip._ofName(
      message ?? '',
      placement: placement,
      onShown: _onShown,
      child: kept,
    );
  }
}

/// What appears, unless something has opened in the meantime. If it is there
/// already, it closes as usual.
class _Tip extends StatefulWidget {
  const _Tip({
    required this.message,
    required this.onShown,
    required this.builder,
  });

  /// What it says. If this gets empty, it closes with what it has said before.
  final String message;

  /// Called with true when it appears, and with false when it has gone.
  final ValueChanged<bool>? onShown;

  final Widget Function(BuildContext context, String message) builder;

  @override
  State<_Tip> createState() => _TipState();
}

class _TipState extends State<_Tip> {
  bool _hasLooked = false;

  /// What it says now. Null if nobody sees it.
  String? _message;

  @override
  void initState() {
    super.initState();
    widget.onShown?.call(true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isQuiet = QuietTooltips.isQuietAt(context);
    if (_hasLooked) return;
    _hasLooked = true;
    if (!isQuiet && widget.message.isNotEmpty) {
      _message = widget.message;
    } else {
      // It would still take the next escape key, which should close the menu.
      _close();
    }
  }

  @override
  void didUpdateWidget(_Tip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_message == null) return;
    if (widget.message.isEmpty) {
      _close();
    } else {
      _message = widget.message;
    }
  }

  @override
  void dispose() {
    widget.onShown?.call(false);
    super.dispose();
  }

  void _close() => WidgetsBinding.instance.addPostFrameCallback(
    (_) => RawTooltip.dismissAllToolTips(),
  );

  @override
  Widget build(BuildContext context) => switch (_message) {
    final message? => widget.builder(context, message),
    null => const SizedBox.shrink(),
  };
}
