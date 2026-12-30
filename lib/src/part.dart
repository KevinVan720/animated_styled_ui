import 'dart:math' show max;

import 'package:animated_styled_ui/src/continuing.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// One box of a component, which moves smoothly to each new [look].
class Part extends StatelessWidget {
  /// Creates a box that is just there.
  const Part({
    super.key,
    required this.look,
    this.states = const {},
    this.appears = true,
    this.ground,
    this.opener,
    this.child,
  }) : open = null;

  /// Creates a box that opens and closes along with something else, from its
  /// [Style.hidden] at 0 to its own style at 1.
  const Part.opening({
    super.key,
    required this.look,
    required Animation<double> this.open,
    this.states = const {},
    this.ground,
    this.opener,
    this.child,
  }) : appears = false;

  /// What it looks like. This has to come from `lookOf`.
  final Style look;

  /// How open it is.
  final Animation<double>? open;

  /// The states of the component.
  final Set<WidgetState> states;

  /// Whether it comes from its [Style.hidden] when it is built.
  final bool appears;

  /// The color of the box, for all components in it. Only a box that has some
  /// needs that. It is the `page` of its `BaseLook.inside`.
  final Color? ground;

  /// What can turn into something else, if this is the box of that.
  final Opener? opener;

  /// What is in the box.
  final Widget? child;

  @override
  Widget build(BuildContext context) => switch (opener) {
    final opener? => ButtonFrame(
      opener: opener,
      look: look,
      states: states,
      child: _box(ButtonContent(opener: opener, child: child)),
    ),
    null => _box(child),
  };

  Widget _box(Widget? child) => switch (open) {
    null => LazyContainer(
      style: look,
      states: states,
      startsHidden: appears,
      ground: ground,
      child: child,
    ),
    final open => Continuing(
      open,
      builder: (context, open) => MovingBox(
        style: look,
        states: states,
        startsHidden: false,
        animations: [
          if (closedLookIn(context, look.hidden ?? const Style(opacity: 0))
              case final closed? when closed != const Style())
            Keyframes([
              closed,
              const Style(),
            ], timeline: StyleTimeline.animation(open)),
        ],
        ground: ground,
        child: child,
      ),
    ),
  };
}

/// Puts something in the middle, without taking more space than it needs.
class Hug extends StatelessWidget {
  /// Creates a box that is as large as its [child].
  const Hug({
    super.key,
    this.alignment = Alignment.center,
    required this.child,
  });

  /// Where the [child] is if there is more space.
  final AlignmentGeometry alignment;

  /// What is in the box.
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    widthFactor: 1,
    heightFactor: 1,
    child: child,
  );
}

/// Puts a component where its [look] wants it: with a margin, and somewhere in
/// the space that there is.
///
/// This is around everything that can be tapped, so nobody presses a button by
/// tapping beside it.
class Place extends StatelessWidget {
  /// Creates the space around a component.
  const Place({
    super.key,
    required this.look,
    this.usualWidth,
    this.hasContent = true,
    this.height,
    required this.child,
  });

  /// How wide a field is where nothing limits it.
  static const fieldWidth = 240.0;

  /// The look of the component. The component itself only gets its
  /// `lookInside`.
  final Style look;

  /// If the component is as wide as it can be, then this is how wide it is
  /// where nothing limits that, such as in a [Row]. Then its [look] limits it
  /// here.
  final double? usualWidth;

  /// Whether something in the component, such as a text, says how wide it would
  /// like to be. A bar has nothing like that. In a column of a table that is as
  /// wide as its content, it has its [usualWidth], instead of no width at all.
  final bool hasContent;

  /// How high all of it is, if the component can't move to another height by
  /// itself.
  final double? height;

  /// The component.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Style(:margin, :selfAlignment, :width, :motion) = look;
    // Most components are as wide as they can be. That needs no container.
    final isWide = width == double.infinity;
    return PressOnce(
      child: LazyContainer(
        style: Style(
          margin: margin,
          selfAlignment: selfAlignment,
          width: usualWidth == null || isWide ? null : width,
          minWidth: usualWidth == null ? null : look.minWidth,
          maxWidth: usualWidth == null ? null : look.maxWidth,
          height: height,
          motion: motion,
        ),
        child: switch (usualWidth) {
          final usual? => _Room(
            usualWidth: usual,
            isWide: isWide,
            hasContent: hasContent,
            child: child,
          ),
          null => child,
        },
      ),
    );
  }
}

/// The width that a component has. It fills all of it if it [isWide], but
/// where nothing limits that, it isn't wider than its [usualWidth].
class _Room extends SingleChildRenderObjectWidget {
  const _Room({
    required this.usualWidth,
    required this.isWide,
    required this.hasContent,
    required super.child,
  });

  final double usualWidth;
  final bool isWide;
  final bool hasContent;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRoom(usualWidth, isWide: isWide, hasContent: hasContent);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderRoom)
        ..usualWidth = usualWidth
        ..isWide = isWide
        ..hasContent = hasContent;
}

class _RenderRoom extends RenderProxyBox {
  _RenderRoom(
    this._usualWidth, {
    required this._isWide,
    required this._hasContent,
  });

  double _usualWidth;
  set usualWidth(double value) {
    if (value == _usualWidth) return;
    _usualWidth = value;
    markNeedsLayout();
  }

  bool _isWide;
  set isWide(bool value) {
    if (value == _isWide) return;
    _isWide = value;
    markNeedsLayout();
  }

  bool _hasContent;
  set hasContent(bool value) {
    if (value == _hasContent) return;
    _hasContent = value;
    markNeedsLayout();
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final width = super.computeMaxIntrinsicWidth(height);
    return _hasContent ? width : max(width, _usualWidth);
  }

  BoxConstraints _inside(BoxConstraints constraints) {
    if (!constraints.hasBoundedWidth) {
      final width = constraints.constrainWidth(_usualWidth);
      return constraints.copyWith(maxWidth: width);
    }
    if (!_isWide) return constraints;
    return constraints.copyWith(minWidth: constraints.maxWidth);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_inside(constraints)));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child!.getDryBaseline(_inside(constraints), baseline);

  @override
  void performLayout() {
    child!.layout(_inside(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }
}

/// Gives icons a size that goes with the texts around them, also while those
/// are growing.
class IconsLikeText extends StatelessWidget {
  /// Creates the surroundings of some icons.
  const IconsLikeText({super.key, this.canGrow = true, required this.child});

  /// Whether icons are larger if somebody has larger letters on their device.
  /// They aren't where there is only space for an icon.
  final bool canGrow;

  /// What the icons are in. It has to be in the box that says how large the
  /// texts are.
  final Widget child;

  /// How large an icon is beside a text of this size.
  static double sizeFor(double fontSize) => (fontSize * 1.3).roundToDouble();

  /// The same for a text that can grow, on this device.
  static double sizeIn(BuildContext context, double fontSize) =>
      MediaQuery.textScalerOf(context).scale(sizeFor(fontSize));

  @override
  Widget build(BuildContext context) {
    final size = sizeFor(DefaultTextStyle.of(context).style.fontSize ?? 14);
    return IconTheme(
      data: IconTheme.of(context)
          .copyWith(size: size, applyTextScaling: canGrow),
      child: child,
    );
  }
}
