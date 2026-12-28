import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Lets what goes on without an end in the [child] stand still as long as
/// nobody can see it. While it goes on, nothing around it is painted again.
///
/// Keyframes of a box stand still by themselves. This is for a part of ui_core
/// that has an animation of its own.
class StillUnlessSeen extends StatefulWidget {
  /// Creates the surroundings of something that moves.
  const StillUnlessSeen({
    super.key,
    required this.isEndless,
    required this.child,
  });

  /// Whether something goes on without an end now. If not, everything can move.
  final bool isEndless;

  /// What moves.
  final Widget child;

  @override
  State<StillUnlessSeen> createState() => _StillUnlessSeenState();
}

class _StillUnlessSeenState extends State<StillUnlessSeen> {
  bool _isSeen = true;

  /// Whether it looks after the next frame.
  bool _isWaiting = false;

  /// When it has looked for the last time.
  Duration? _last;

  /// While something moves, there is always another frame, so it doesn't have to
  /// look after each of them.
  static const _pause = Duration(milliseconds: 200);

  /// Looks after this frame, and after those that come later. It never asks for
  /// one. If there is none, nothing has changed.
  void _wait() {
    if (_isWaiting || !widget.isEndless) return;
    _isWaiting = true;
    SchedulerBinding.instance.addPostFrameCallback((now) {
      _isWaiting = false;
      if (!mounted) return;
      _wait();
      if (_last case final last? when _isSeen && now - last < _pause) return;
      _last = now;
      final box = context.findRenderObject();
      final isSeen = box is RenderBox && box.hasSize && canBeSeen(box);
      if (isSeen != _isSeen) setState(() => _isSeen = isSeen);
    });
  }

  @override
  Widget build(BuildContext context) {
    _wait();
    return TickerMode(
      enabled: _isSeen || !widget.isEndless,
      child: _Alone(isAlone: widget.isEndless, child: widget.child),
    );
  }
}

/// Whether a part of this [box] is on the screen. Something else can still be in
/// front of it.
bool canBeSeen(RenderBox box) {
  var place = Offset.zero & box.size;
  RenderObject node = box;
  for (var parent = box.parent; parent != null; parent = parent.parent) {
    if (!parent.paintsChild(node)) return false;
    final transform = Matrix4.identity();
    parent.applyPaintTransform(node, transform);
    place = MatrixUtils.transformRect(transform, place);
    if (parent.describeApproximatePaintClip(node) case final clip?) {
      place = place.intersect(clip);
    }
    if (place.isEmpty) return false;
    node = parent;
  }
  return node.paintBounds.overlaps(place);
}

/// A [RepaintBoundary], but only as long as this is worth a layer.
class _Alone extends SingleChildRenderObjectWidget {
  const _Alone({required this.isAlone, required super.child});

  final bool isAlone;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAlone(isAlone);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderAlone).isAlone = isAlone;
}

class _RenderAlone extends RenderProxyBox {
  /// It only gets its layer after it has been created. Otherwise, Flutter
  /// thinks that it has one, even if nobody ever draws it.
  _RenderAlone(bool isAlone) {
    this.isAlone = isAlone;
  }

  bool _isAlone = false;
  set isAlone(bool value) {
    if (value == _isAlone) return;
    _isAlone = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get isRepaintBoundary => _isAlone;
}
