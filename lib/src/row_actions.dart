import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Tells a screen reader what else somebody can do with a row, such as moving
/// or deleting it.
///
/// If there is only one control in the row, both are one thing: a button that
/// can also be moved. If there are more, all of them would be out of reach but
/// one, so the row is something around them. But if one of them has a
/// [RowActionsHere], and the others are in it, then that one has the actions.
///
/// A row can also be in another one, for example if somebody can move it, and
/// swipe it to delete it.
class RowActions extends SingleChildRenderObjectWidget {
  /// Creates a row.
  const RowActions({
    super.key,
    this.label,
    required this.actions,
    this.isFocused = false,
    this.onFocus,
    required super.child,
  });

  /// What the row is called, if there are several controls in it. Without it, it
  /// is called like those.
  final String? label;

  /// What somebody can do with it. If there is nothing, and it has no [label],
  /// it is only its [child].
  final Map<CustomSemanticsAction, VoidCallback> actions;

  /// Whether the row has the focus itself, and what gives it that. This is only
  /// for one without any controls. Otherwise, one of those gets the focus.
  final bool isFocused;

  /// See [isFocused].
  final VoidCallback? onFocus;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRowActions(this, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderRowActions)
      ..widget = this
      ..textDirection = Directionality.of(context)
      ..refresh();
  }
}

class _RenderRowActions extends RenderProxyBox {
  _RenderRowActions(this.widget, this.textDirection);

  RowActions widget;
  TextDirection textDirection;

  /// All controls in the row when it was described for the last time.
  List<RenderObject>? _described;

  /// Tells everybody who has something of this row that it has changed.
  void refresh() {
    if (owner?.semanticsOwner == null) return;
    markNeedsSemanticsUpdate();
    for (final row in _around(this)) {
      row.markNeedsSemanticsUpdate();
    }
    for (final control in _controlsIn(this)) {
      if (control is _RenderRowActionsHere) control.markNeedsSemanticsUpdate();
    }
  }

  /// The same after this frame, when they can hear it.
  void _refreshLater() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) refresh();
    });
  }

  /// Whether all of it is one thing.
  bool get _isOne => switch (_controlsIn(this)) {
    [_RenderRowActionsHere() || RenderAbstractViewport()] => false,
    final controls => controls.length < 2,
  };

  /// What somebody can do with this row and those in it, if all of it is one.
  Map<CustomSemanticsAction, VoidCallback> get _allActions => {
    for (final row in _rowsIn(this)) ...row.widget.actions,
    ...widget.actions,
  };

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    final RowActions(:label, :actions, :isFocused, :onFocus) = widget;
    final controls = _controlsIn(this), before = _described;
    _described = controls;
    // Maybe another one has the actions now.
    if (before != null && !listEquals(controls, before)) _refreshLater();
    if (actions.isEmpty && label == null ||
        controls.singleOrNull is _RenderRowActionsHere ||
        _around(this).any((row) => row._isOne)) {
      return;
    }
    config
      ..isSemanticBoundary = true
      ..textDirection = textDirection
      ..isMergingSemanticsOfDescendants = _isOne;
    final all = _isOne ? _allActions : actions;
    if (all.isNotEmpty) config.customSemanticsActions = all;
    if (onFocus == null || controls.any((it) => it is! _RenderRowActions)) {
      return;
    }
    config
      ..isFocused = isFocused
      ..onFocus = onFocus;
  }

  @override
  void assembleSemanticsNode(
    SemanticsNode node,
    SemanticsConfiguration config,
    Iterable<SemanticsNode> children,
  ) {
    // There can be other controls in it now, and only they know that.
    if (!listEquals(_controlsIn(this), _described)) _refreshLater();
    // Often, the texts are not in any of the controls.
    final hasName =
        widget.actions.isEmpty ||
        config.isMergingSemanticsOfDescendants ||
        config.attributedLabel.string.isNotEmpty;
    super.assembleSemanticsNode(
      node,
      hasName
          ? config
          : (config.copy()
              ..label = widget.label ?? children.expand(_namesIn).join('\n')),
      children,
    );
  }

  static List<String> _namesIn(SemanticsNode node) {
    final label = node.getSemanticsData().label;
    if (label.isNotEmpty) return [label];
    final names = <String>[];
    node.visitChildren((child) {
      names.addAll(_namesIn(child));
      return true;
    });
    return names;
  }
}

/// The place in a button for the [RowActions] of the row that it fills. There
/// can be other controls in the button.
class RowActionsHere extends SingleChildRenderObjectWidget {
  /// Creates the place. All that is in the button has to be in it.
  const RowActionsHere({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRowActionsHere();
}

class _RenderRowActionsHere extends RenderProxyBox {
  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    final actions = <CustomSemanticsAction, VoidCallback>{};
    for (final row in _around(this)) {
      if (_controlsIn(row).singleOrNull != this) break;
      actions.addAll(row.widget.actions);
    }
    if (actions.isNotEmpty) config.customSemanticsActions = actions;
  }
}

/// The rows around something that have any actions, from the inside to the
/// outside.
Iterable<_RenderRowActions> _around(RenderObject object) sync* {
  for (var node = object.parent; node != null; node = node.parent) {
    if (node is _RenderRowActions && node.widget.actions.isNotEmpty) yield node;
  }
}

/// The rows in something that have any actions.
Iterable<_RenderRowActions> _rowsIn(RenderObject object) sync* {
  for (final child in _childrenOf(object)) {
    yield* _rowsIn(child);
    if (child is _RenderRowActions && child.widget.actions.isNotEmpty) {
      yield child;
    }
  }
}

/// What is in something that somebody can use on its own, or scroll. This is a
/// [_RenderRowActionsHere] for a button with others in it.
List<RenderObject> _controlsIn(RenderObject object) => [
  for (final child in _childrenOf(object))
    if (child is _RenderRowActionsHere)
      child
    else
      ...switch (_controlsIn(child)) {
        [] when _isControl(child) || _isRow(child) => [child],
        [final only] when child is RenderMergeSemantics || _isRow(child) => [
          only,
        ],
        [final _RenderRowActionsHere only] when _isControl(child) => [only],
        [_, ...] when child is RenderMergeSemantics => [child],
        final inside when _isControl(child) => [child, ...inside],
        final inside => inside,
      },
];

List<RenderObject> _childrenOf(RenderObject object) {
  final children = <RenderObject>[];
  object.visitChildrenForSemantics(children.add);
  return children;
}

bool _isRow(RenderObject object) =>
    object is _RenderRowActions && object.widget.actions.isNotEmpty;

bool _isControl(RenderObject object) => switch (object) {
  RenderSemanticsAnnotations(:final properties) =>
    properties.onTap != null ||
        properties.onLongPress != null ||
        properties.onIncrease != null ||
        properties.onDecrease != null,
  RenderSemanticsGestureHandler(:final onTap, :final onLongPress) =>
    onTap != null || onLongPress != null,
  RenderEditable() || RenderAbstractViewport() => true,
  _ => false,
};
