import 'dart:math' show max;
import 'dart:ui' show clampDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Knows where a row is while a finger carries it through its list, and on its
/// way from there to its place.
class Carrier extends ChangeNotifier {
  /// Creates that for a row in its place.
  Carrier({required TickerProvider vsync}) {
    _way = AnimationController(vsync: vsync, value: 1)
      ..addListener(notifyListeners)
      // A screen reader only has to know where it is in the end.
      ..addStatusListener((status) {
        if (!status.isAnimating) _row?.markNeedsSemanticsUpdate();
      });
  }

  late final AnimationController _way;
  Curve _curve = Curves.linear;

  /// How far it was from its place when the finger let it go.
  double _start = 0;

  /// Where the finger is on the screen, and how far below the top of the row.
  Offset? _finger;
  double _grip = 0;

  _RenderCarried? _row;

  /// How far the top of the row is below that of its list now.
  double get top => switch (_row) {
    final row? => row._place + row._shift,
    null => 0,
  };

  /// Where the row is on the screen now.
  Rect get area => switch (_row) {
    final row? => MatrixUtils.transformRect(
      row._list.getTransformTo(null),
      Offset(0, top) & row.size,
    ),
    null => Rect.zero,
  };

  /// The row starts to follow this [finger].
  void hold(Offset finger) {
    _grip = _row!._heightOf(finger) - top;
    follow(finger);
    _way.stop();
  }

  /// The row goes to where the [finger] is now.
  void follow(Offset finger) {
    _finger = finger;
    notifyListeners();
  }

  /// The list is somewhere else, for example because the page has scrolled. But
  /// the row stays at the finger.
  void stay() => notifyListeners();

  /// The row goes to its place.
  void letGo({required Duration time, required Curve curve}) {
    _start = _row?._shift ?? 0;
    _finger = null;
    _curve = curve;
    if (time == Duration.zero || _start == 0) {
      _way.value = 1;
    } else {
      _way
        ..duration = time
        ..forward(from: 0);
    }
    notifyListeners();
  }

  /// The row has no place any more, so it only stays where it is.
  void stop() {
    _start = _row?._shift ?? 0;
    _finger = null;
    _way.value = 0;
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }
}

/// A row that can be somewhere else than in its place, where the [carrier]
/// takes it.
///
/// It has to be a child of a list that lays out all of them below each other.
class Carried extends SingleChildRenderObjectWidget {
  /// Creates a row.
  const Carried({super.key, required this.carrier, required super.child});

  /// Knows where it is.
  final Carrier carrier;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCarried(carrier);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderCarried).carrier = carrier;
}

class _RenderCarried extends RenderProxyBox {
  _RenderCarried(this._carrier);

  Carrier _carrier;
  set carrier(Carrier value) {
    if (value == _carrier) return;
    if (attached) _leave();
    _carrier = value;
    if (attached) _join();
    markNeedsPaint();
  }

  void _join() => _carrier
    .._row = this
    ..addListener(markNeedsPaint);

  void _leave() {
    if (_carrier._row == this) _carrier._row = null;
    _carrier.removeListener(markNeedsPaint);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _join();
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  RenderBox get _list => parent! as RenderBox;

  /// Where it belongs in the list.
  double get _place => (parentData! as BoxParentData).offset.dy;

  /// How far a [finger] is below the top of the list.
  double _heightOf(Offset finger) => _list.globalToLocal(finger).dy;

  /// How far it is from its place now.
  double get _shift {
    final Carrier(:_finger, :_grip, :_start, :_curve, :_way) = _carrier;
    if (_finger == null) {
      return _way.isCompleted ? 0 : _start * (1 - _curve.transform(_way.value));
    }
    final top = _heightOf(_finger) - _grip;
    final most = max(0.0, _list.size.height - size.height);
    // It can only go a little further than the others.
    final over = top < 0 ? top : max(0.0, top - most);
    return clampDouble(top, 0, most) + over / (1 + over.abs() / 16) - _place;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(0, _shift, 0, 1);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset(0, _shift),
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset.translate(0, _shift));
}
