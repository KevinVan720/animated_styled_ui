import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/flowing.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:flutter/widgets.dart';

/// The options of a group, below or beside each other. All of them need a key.
///
/// They can come and go, and the [direction] can change, for example if
/// somebody turns the phone.
class Options extends StatelessWidget {
  /// Creates the options of a group.
  const Options({super.key, required this.direction, required this.children});

  /// Whether they are below or beside each other.
  final Axis direction;

  /// What somebody can choose.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ComeAndGo(
    direction: direction,
    builder: (context, children) => Flowing(
      direction: direction,
      spacing: 20,
      motion: BaseLook.of(context).slowMotion,
      children: children,
    ),
    children: children,
  );
}

/// Makes a [FocusNode] for something that didn't get one from the app.
class OwnFocus extends StatefulWidget {
  /// Creates something that needs a node.
  const OwnFocus({super.key, required this.given, required this.builder});

  /// The node from the app.
  final FocusNode? given;

  /// Builds what needs a node, with the one that it has.
  final Widget Function(BuildContext context, FocusNode node) builder;

  @override
  State<OwnFocus> createState() => _OwnFocusState();
}

class _OwnFocusState extends State<OwnFocus> {
  FocusNode? _own;

  @override
  void didUpdateWidget(OwnFocus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.given == null && widget.given != null) {
      _own?.dispose();
      _own = null;
    }
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.given ?? (_own ??= FocusNode()));
}

/// Several controls that have one [focusNode] together, such as those of a
/// group.
///
/// It has the focus while one of them does. If it is asked for the focus, for
/// example by a form in which the group is wrong, it gives it to the control
/// that somebody would come to with the tab key.
class SharedFocus extends StatefulWidget {
  /// Creates the surroundings of some controls.
  const SharedFocus({super.key, required this.focusNode, required this.child});

  /// What stands for all of them.
  final FocusNode focusNode;

  /// What the controls are in.
  final Widget child;

  @override
  State<SharedFocus> createState() => _SharedFocusState();
}

class _SharedFocusState extends State<SharedFocus> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_passOn);
  }

  @override
  void didUpdateWidget(SharedFocus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    oldWidget.focusNode.removeListener(_passOn);
    widget.focusNode.addListener(_passOn);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_passOn);
    super.dispose();
  }

  void _passOn() {
    final node = widget.focusNode;
    if (!node.hasPrimaryFocus) return;
    final order = FocusTraversalGroup.maybeOf(context);
    _TabKey().firstIn(node, order)?.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: widget.focusNode,
    skipTraversal: true,
    includeSemantics: false,
    child: widget.child,
  );
}

class _TabKey extends ReadingOrderTraversalPolicy {
  /// The first one that the tab key would go to in a [group] with this [order].
  FocusNode? firstIn(FocusNode group, FocusTraversalPolicy? order) =>
      (order ?? this)
          .sortDescendants(group.traversalDescendants, group)
          .firstOrNull;
}
