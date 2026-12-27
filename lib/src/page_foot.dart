import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something at the bottom of a page.
///
/// It stays above the system's own bar and above the keyboard. But a bar whose
/// color goes on down to the edge of the screen is in a [ToTheEdge]. It keeps
/// its content above the system's bar by itself, and the keyboard covers it.
class PageFoot extends StatefulWidget {
  /// Creates the foot of a page.
  const PageFoot({super.key, required this.child});

  /// What is at the bottom.
  final Widget child;

  @override
  State<PageFoot> createState() => _PageFootState();
}

class _PageFootState extends State<PageFoot> {
  /// The bars in here that go down to the edge.
  final _bars = <Object>{};
  final _hasBar = ValueNotifier(false);

  void _add(Object bar) {
    _bars.add(bar);
    _hasBar.value = true;
  }

  void _remove(Object bar) {
    _bars.remove(bar);
    if (_bars.isEmpty && mounted) _hasBar.value = false;
  }

  @override
  void dispose() {
    _hasBar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Scope(
    foot: this,
    padding: MediaQuery.paddingOf(context),
    child: _Foot(
      hasBar: _hasBar,
      padding: MediaQuery.paddingOf(context).copyWith(top: 0),
      keyboard: MediaQuery.viewInsetsOf(context).bottom,
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: Builder(
          builder: (context) => MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeLeft: true,
            removeRight: true,
            removeBottom: true,
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}

class _Scope extends InheritedWidget {
  const _Scope({
    required this.foot,
    required this.padding,
    required super.child,
  });

  final _PageFootState foot;
  final EdgeInsets padding;

  @override
  bool updateShouldNotify(_Scope oldWidget) => padding != oldWidget.padding;
}

/// A bar that takes care of the system's own bar by itself. In here, the
/// [MediaQuery] knows about that also at the bottom of a page.
class ToTheEdge extends StatefulWidget {
  /// Creates the surroundings of what is in a bar.
  const ToTheEdge({super.key, required this.child});

  /// Something with a [SafeArea].
  final Widget child;

  @override
  State<ToTheEdge> createState() => _ToTheEdgeState();
}

class _ToTheEdgeState extends State<ToTheEdge> {
  _Scope? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final before = _scope?.foot;
    _scope = context.dependOnInheritedWidgetOfExactType();
    if (_scope?.foot == before) return;
    before?._remove(this);
    _scope?.foot._add(this);
  }

  @override
  void deactivate() {
    // When this is disposed, it would be too late to lay out the foot again.
    _scope?.foot._remove(this);
    _scope = null;
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(padding: _scope?.padding),
    child: widget.child,
  );
}

class _Foot extends SingleChildRenderObjectWidget {
  const _Foot({
    required this.hasBar,
    required this.padding,
    required this.keyboard,
    required super.child,
  });

  final ValueNotifier<bool> hasBar;
  final EdgeInsets padding;
  final double keyboard;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFoot(hasBar, padding, keyboard);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderFoot)
      ..padding = padding
      ..keyboard = keyboard;
  }
}

class _RenderFoot extends RenderShiftedBox {
  _RenderFoot(this._hasBar, this._padding, this._keyboard) : super(null);

  final ValueNotifier<bool> _hasBar;

  EdgeInsets _padding;
  set padding(EdgeInsets value) {
    if (value == _padding) return;
    _padding = value;
    markNeedsLayout();
  }

  double _keyboard;
  set keyboard(double value) {
    if (value == _keyboard) return;
    _keyboard = value;
    markNeedsLayout();
  }

  /// What is around the child, and how much the keyboard covers of it.
  EdgeInsets get _space => _hasBar.value ? EdgeInsets.zero : _padding;
  double get _covered => _hasBar.value ? _keyboard : 0;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _hasBar.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _hasBar.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      child!.getMinIntrinsicWidth(height) + _space.horizontal;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      child!.getMaxIntrinsicWidth(height) + _space.horizontal;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightOf(child!.getMinIntrinsicHeight(width - _space.horizontal));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightOf(child!.getMaxIntrinsicHeight(width - _space.horizontal));

  double _heightOf(double child) => max(0, child + _space.vertical - _covered);

  Size _layout(BoxConstraints limits, ChildLayouter layout) {
    final size = layout(child!, limits.deflate(_space));
    return limits.constrain(
      Size(size.width + _space.horizontal, _heightOf(size.height)),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, ChildLayoutHelper.dryLayoutChild);

  @override
  void performLayout() {
    size = _layout(constraints, ChildLayoutHelper.layoutChild);
    (child!.parentData! as BoxParentData).offset = _space.topLeft;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.height > 0) super.paint(context, offset);
  }
}
