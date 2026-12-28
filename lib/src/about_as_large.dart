import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something that only knows how large it is as soon as it has its place, such
/// as a list that only builds what somebody can see.
///
/// A table or an [IntrinsicWidth] asks before that. Then this answers for it.
class AboutAsLarge extends SingleChildRenderObjectWidget {
  /// Creates the surroundings of such a widget.
  const AboutAsLarge({super.key, required this.about, required super.child});

  /// About how large it wants to be.
  final Size about;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderAboutAsLarge(about);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as RenderAboutAsLarge).about = about;
}

/// Says that it wants to be [about] as large as this.
class RenderAboutAsLarge extends RenderProxyBox {
  /// Creates the surroundings of a box.
  RenderAboutAsLarge(this._about);

  Size _about;
  set about(Size value) {
    if (value == _about) return;
    _about = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _about.width;

  @override
  double computeMaxIntrinsicWidth(double height) => _about.width;

  @override
  double computeMinIntrinsicHeight(double width) => _about.height;

  @override
  double computeMaxIntrinsicHeight(double width) => _about.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    assert(
      !RenderObject.debugCheckingIntrinsics ||
          debugCannotComputeDryLayout(reason: 'This is only about right.'),
    );
    return constraints.constrain(_about);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;
}
