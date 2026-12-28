import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Draws the [child] again in each frame in which the [places] move.
class Follows extends SingleChildRenderObjectWidget {
  /// Creates something that a painter with the same [places] draws.
  const Follows({super.key, required this.places, required super.child});

  /// What moves, such as a `Glide`.
  final Listenable places;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFollows(places);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFollows)
        ..places = places
        // They can also have jumped, which they don't tell anybody.
        ..redraw();
}

class _RenderFollows extends RenderProxyBox {
  _RenderFollows(this._places);

  Listenable _places;
  set places(Listenable value) {
    if (value == _places) return;
    if (attached) _places.removeListener(redraw);
    _places = value;
    if (attached) _places.addListener(redraw);
  }

  /// The child can have a layer of its own, so this is not about the box
  /// around it.
  void redraw() => child?.markNeedsPaint();

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _places.addListener(redraw);
  }

  @override
  void detach() {
    _places.removeListener(redraw);
    super.detach();
  }
}
