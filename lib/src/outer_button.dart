import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/row_actions.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A button that can have other controls in it, such as a card with a menu.
///
/// A screen reader finds each of them on its own, and all other texts are the
/// name of the button. It doesn't look pressed while a finger is on one of
/// them.
///
/// `RawListRow` of ui_core does that for one control that it is told about. A
/// card doesn't know where the controls in it are, and a row can have one at
/// both ends.
class OuterButton extends StatefulWidget {
  /// Creates a button that is large enough for a finger.
  const OuterButton({
    super.key,
    required this.onPressed,
    this.enabled = true,
    this.selected,
    this.isOpen,
    this.onStatesChanged,
    this.focusNode,
    this.autofocus = false,
    this.opener,
    required this.builder,
  });

  /// What it does.
  final VoidCallback onPressed;

  /// Whether it can be used.
  final bool enabled;

  /// Whether it is chosen. With null, a screen reader says nothing about that.
  final bool? selected;

  /// Whether what it opens is open. With null, a screen reader says nothing
  /// about that.
  final bool? isOpen;

  /// Called with the new states, as the [builder] gets them. This is for a box
  /// around the button.
  final ValueChanged<Set<WidgetState>>? onStatesChanged;

  /// How it gets the focus.
  final FocusNode? focusNode;

  /// Whether it has the focus at the start.
  final bool autofocus;

  /// What finds the box of the button, so that something can grow out of that.
  /// See `Part.opener`.
  final Opener? opener;

  /// Builds what is in it.
  final Widget Function(BuildContext context, Set<WidgetState> states) builder;

  @override
  State<OuterButton> createState() => _OuterButtonState();
}

class _OuterButtonState extends State<OuterButton> {
  /// Whether the last finger was on a control in the button.
  bool _isElsewhere = false;

  Set<WidgetState> _seen(Set<WidgetState> states) =>
      _isElsewhere ? states.difference({WidgetState.pressed}) : states;

  @override
  Widget build(BuildContext context) => switch (widget.opener) {
    final opener? => ButtonReach(
      opener: opener,
      child: _build(() => opener.press(widget.onPressed)),
    ),
    null => _build(widget.onPressed),
  };

  Widget _build(VoidCallback onPressed) => RawButton(
    onPressed: onPressed,
    enabled: widget.enabled,
    selected: widget.selected ?? false,
    semanticSelected: widget.selected,
    expanded: widget.isOpen,
    mergeSemantics: false,
    onStatesChanged: switch (widget.onStatesChanged) {
      final onStatesChanged? => (states) => onStatesChanged(_seen(states)),
      null => null,
    },
    focusNode: widget.focusNode,
    autofocus: widget.autofocus,
    builder: (context, states, _) => _Target(
      // This is called before the button knows that somebody presses it.
      onDown: ({required isOnControl}) => _isElsewhere = isOnControl,
      child: RowActionsHere(child: widget.builder(context, _seen(states))),
    ),
  );
}

typedef _OnDown = void Function({required bool isOnControl});

/// This is like `RawTapTargetPadding` of ui_core, but that one makes one thing
/// for a screen reader out of the button and all controls in it.
class _Target extends SingleChildRenderObjectWidget {
  const _Target({required this.onDown, required super.child});

  final _OnDown onDown;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTarget(
    RawTapTargets.of(context).sizeOn(),
    onDown: onDown,
    devicePixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTarget)
      ..onDown = onDown
      ..minSize = RawTapTargets.of(context).sizeOn()
      ..devicePixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
  }
}

class _RenderTarget extends RenderTapTargetPadding {
  _RenderTarget(super.minSize, {required this.onDown, super.devicePixelRatio});

  _OnDown onDown;
  bool _isOnControl = false;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (!config.isSemanticBoundary) return;
    config
      ..isMergingSemanticsOfDescendants = false
      ..isSemanticBoundary = false;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    final before = result.path.length;
    hitTestChildren(result, position: position);
    _isOnControl = result.path
        .skip(before)
        .any((entry) => _isControl(entry.target));
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  /// Whether a screen reader could do something with it.
  static bool _isControl(HitTestTarget target) => switch (target) {
    RenderSemanticsAnnotations(:final properties) =>
      properties.onTap != null || properties.onIncrease != null,
    RenderSemanticsGestureHandler(:final onTap) => onTap != null,
    _ => false,
  };

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerDownEvent) onDown(isOnControl: _isOnControl);
  }
}
