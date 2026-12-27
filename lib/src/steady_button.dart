import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Something that somebody can press at some times, but not at others, such as
/// a step that they can go back to, or an arrow to the next page.
///
/// If nobody can press it any more while it has the focus, it keeps that until
/// somebody goes on. So nobody loses their place who only uses keys.
class SteadyButton extends StatefulWidget {
  /// Creates something that is only there to read at other times. Then it isn't
  /// in the state [WidgetState.disabled].
  const SteadyButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.value,
    this.isCurrent = false,
    this.role = RawButtonRole.button,
    this.statesController,
    required this.builder,
  }) : isAlwaysButton = false;

  /// Creates a button that is disabled at other times.
  const SteadyButton.always({
    super.key,
    required this.onPressed,
    required this.label,
    required this.builder,
  }) : value = null,
       isCurrent = false,
       role = RawButtonRole.button,
       statesController = null,
       isAlwaysButton = true;

  /// Called when somebody presses it. Without this, nobody can.
  final VoidCallback? onPressed;

  /// Its name for a screen reader.
  final String label;

  /// What a screen reader says after that.
  final String? value;

  /// Whether this is where somebody is now.
  final bool isCurrent;

  /// What it is while somebody can press it.
  final RawButtonRole role;

  /// Knows what a finger, a mouse and the keyboard do with it.
  final WidgetStatesController? statesController;

  /// Builds what somebody can see of it.
  final Widget Function(BuildContext context, Set<WidgetState> states) builder;

  /// Whether it is also a button while nobody can press it.
  final bool isAlwaysButton;

  @override
  State<SteadyButton> createState() => _SteadyButtonState();
}

class _SteadyButtonState extends State<SteadyButton> {
  late final FocusNode _node;

  @override
  void initState() {
    super.initState();
    _node = FocusNode(debugLabel: 'SteadyButton')..addListener(_onFocus);
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (widget.onPressed == null && !_node.hasFocus) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final SteadyButton(:label, :value, :onPressed) = widget;
    final canPress = onPressed != null;
    final isButton = canPress || widget.isAlwaysButton;
    return Semantics(
      container: !isButton,
      label: isButton ? null : label,
      value: isButton ? null : value,
      selected: widget.isCurrent ? true : null,
      child: ExcludeSemantics(
        excluding: !isButton,
        child: RawButton(
          role: widget.role,
          enabled: canPress || _node.hasFocus,
          onPressed: onPressed,
          semanticLabel: label,
          semanticValue: value,
          excludeSemantics: true,
          statesController: widget.statesController,
          focusNode: _node,
          builder: (context, states, _) => widget.builder(context, {
            ...states.difference(const {WidgetState.disabled}),
            if (!canPress && widget.isAlwaysButton) WidgetState.disabled,
          }),
        ),
      ),
    );
  }
}
