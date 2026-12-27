import 'package:flutter/widgets.dart';

/// Passes the focus on to the first thing in it that can have it.
///
/// This is for something that has no focus node of its own.
class FocusInside extends StatefulWidget {
  /// Creates something that can get the focus.
  const FocusInside({
    super.key,
    required this.focusNode,
    required this.isEnabled,
    required this.child,
  });

  /// The node that an app gives the focus to. It has it as long as something
  /// inside has it.
  final FocusNode? focusNode;

  /// Whether anything in here can have the focus.
  final bool isEnabled;

  /// What gets the focus.
  final Widget child;

  @override
  State<FocusInside> createState() => _FocusInsideState();
}

class _FocusInsideState extends State<FocusInside> {
  FocusNode? _own;
  FocusNode get _node =>
      widget.focusNode ?? (_own ??= FocusNode(skipTraversal: true));

  @override
  void initState() {
    super.initState();
    _node.addListener(_passOn);
  }

  @override
  void didUpdateWidget(FocusInside oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode == oldWidget.focusNode) return;
    (oldWidget.focusNode ?? _own)?.removeListener(_passOn);
    _node.addListener(_passOn);
  }

  @override
  void dispose() {
    _node.removeListener(_passOn);
    _own?.dispose();
    super.dispose();
  }

  void _passOn() {
    if (!_node.hasPrimaryFocus) return;
    for (final node in _node.traversalDescendants) {
      return node.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _node,
    canRequestFocus: widget.isEnabled,
    skipTraversal: true,
    includeSemantics: false,
    child: widget.child,
  );
}
