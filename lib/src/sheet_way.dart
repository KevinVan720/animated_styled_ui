import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// How open something is that has grown out of a button, if ui_core also slides
/// it along with a finger.
abstract interface class SlidWay implements Animation<double> {
  /// How much farther ui_core has slid it than the finger has, as a part of its
  /// size.
  double get tooFar;
}

/// How open a sheet is that has grown out of a button.
///
/// ui_core slides a sheet onto the screen and away again. This one is at its
/// place from the start, and its box grows from the button to there. It only
/// slides while a finger pulls it. From where that lets go of it, it goes back
/// to the button.
class SheetWay extends Animation<double>
    with AnimationWithParentMixin<double>
    implements SlidWay {
  /// Follows how much of the sheet ui_core has slid onto the screen.
  SheetWay(this.parent) {
    parent.addStatusListener(_onStatus);
  }

  @override
  final Animation<double> parent;

  /// Whether it has been open. Before that, a finger that pulls it away moves it
  /// back to the button.
  bool _wasOpen = false;

  /// How much of it there was on the screen when it began to close.
  double? _left;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _wasOpen = true;
    if (status == AnimationStatus.reverse) _left ??= _wasOpen ? _shown : 1;
  }

  double get _shown => clampDouble(parent.value, 0, 1);

  @override
  double get value => switch (_left) {
    null when _wasOpen => 1,
    null || 1 => parent.value,
    0 => 0,
    final left => parent.value / left,
  };

  @override
  double get tooFar => (_left ?? (_wasOpen ? _shown : 1)) - _shown;

  /// Has to be called when the sheet has gone.
  void dispose() => parent.removeStatusListener(_onStatus);
}

/// How a sheet goes back to its button from where a finger has let go of it,
/// with the motion that ui_core has [created] for the [controller].
Simulation backToButton(
  AnimationController controller,
  Simulation Function() created,
) {
  // If nothing of it was left on the screen, it would be gone at once. Then the
  // button would be back from one moment to the next.
  if (controller.value < 0.05) controller.value = 0.05;
  // However little is left, this still is the whole way to the button.
  final left = controller.value, simulation = created();
  final Tolerance(:distance, :time, :velocity) = simulation.tolerance;
  return simulation
    ..tolerance = Tolerance(
      distance: distance * left,
      time: time,
      velocity: velocity * left,
    );
}

/// Puts something that grows back to where it would be without ui_core.
class InPlace extends SingleChildRenderObjectWidget {
  /// Creates the place of a page, or of a sheet at an [edge] of the screen.
  const InPlace({
    super.key,
    required this.way,
    required this.growth,
    required this.edge,
    this.distance,
    required super.child,
  });

  /// How open it is.
  final SlidWay way;

  /// What it knows about its button. Without one, it slides like any other
  /// sheet.
  final Growth? growth;

  /// Where ui_core slides it away.
  final AxisDirection edge;

  /// How far ui_core moves it if it doesn't slide it off the screen. Then it
  /// never goes along with that.
  final double? distance;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderInPlace(way, growth, edge, distance);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderInPlace)
        ..way = way
        ..edge = edge
        ..distance = distance;
}

class _RenderInPlace extends RenderProxyBox {
  _RenderInPlace(this._way, this.growth, this._edge, this._distance);

  SlidWay _way;
  set way(SlidWay value) {
    if (value == _way) return;
    if (attached) {
      _way.removeListener(_move);
      value.addListener(_move);
    }
    _way = value;
    _move();
  }

  final Growth? growth;

  AxisDirection _edge;
  set edge(AxisDirection value) {
    if (value == _edge) return;
    _edge = value;
    _move();
  }

  double? _distance;
  set distance(double? value) {
    if (value == _distance) return;
    _distance = value;
    _move();
  }

  void _move() {
    if (growth == null && _distance == null) return;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  /// If it doesn't grow at all, it slides like any other sheet.
  Offset get _back {
    if (_distance == null && (growth?.isApart ?? true)) return Offset.zero;
    final Offset(:dx, :dy) =
        switch (_distance) {
          final distance? => Offset(distance, distance),
          null => size.bottomRight(Offset.zero),
        } *
        _way.tooFar;
    return switch (_edge) {
      AxisDirection.up => Offset(0, dy),
      AxisDirection.down => Offset(0, -dy),
      AxisDirection.left => Offset(dx, 0),
      AxisDirection.right => Offset(-dx, 0),
    };
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _way.addListener(_move);
  }

  @override
  void detach() {
    _way.removeListener(_move);
    super.detach();
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    final Offset(:dx, :dy) = _back;
    transform.translateByDouble(dx, dy, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _back,
        position: position,
        hitTest: (result, position) =>
            child!.hitTest(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset + _back);
}
