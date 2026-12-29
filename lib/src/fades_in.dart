import 'dart:ui' as ui;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Fades in whatever is in another [place] than before.
///
/// What was there before can't be there twice, because it can be a part of what
/// is there now, such as the navigator of an app. So there is a picture of it
/// behind that.
class FadesIn extends StatefulWidget {
  /// Creates a place for the main parts of an app.
  const FadesIn({super.key, required this.place, required this.child});

  /// Which part this is.
  final int place;

  /// What is in it.
  final Widget child;

  /// Says that the navigator with this [context] now moves from one page to
  /// another one.
  ///
  /// The new page can belong to another part of the app. But what is below it
  /// was there before, so it doesn't have to fade in.
  static void moves(BuildContext context) {
    final place = context.findAncestorStateOfType<_FadesInState>();
    if (place == null) return;
    void showAll() {
      if (!context.mounted || !place.mounted) return;
      if (place._open.value == 0) place._open.value = 1;
    }

    showAll();
    // An app can also say later in this frame that this is another part of it.
    // Then the navigator can also be gone.
    WidgetsBinding.instance.addPostFrameCallback((_) => showAll());
  }

  @override
  State<FadesIn> createState() => _FadesInState();
}

class _FadesInState extends State<FadesIn> with SingleTickerProviderStateMixin {
  late final _open = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      if (status.isCompleted) _forget();
    });
  Curve _curve = Curves.linear;

  /// A picture of what was there before, and how many of its pixels are as wide
  /// as one here.
  ui.Image? _before;
  double _pixelRatio = 1;

  void _forget() {
    _before?.dispose();
    _before = null;
  }

  @override
  void didUpdateWidget(FadesIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.place == oldWidget.place) return;
    final motion = motionIn(context, BaseLook.of(context).motion);
    if (motion == StyleMotion.none) {
      _open.value = 1;
      return;
    }
    _forget();
    _curve = curveOf(motion);
    _pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final pictured = context.findRenderObject()! as _RenderPictured;
    _before = pictured.picture(_pixelRatio);
    _open
      ..duration = timeOf(motion)
      ..forward(from: 0).ignore();
  }

  @override
  void dispose() {
    _open.dispose();
    _forget();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Pictured(
    child: CustomPaint(
      painter: _Before(this, Directionality.of(context)),
      child: FadeTransition(
        opacity: _open.drive(CurveTween(curve: _curve)),
        alwaysIncludeSemantics: true,
        child: widget.child,
      ),
    ),
  );
}

/// Draws what was there before.
class _Before extends CustomPainter {
  _Before(this.place, this.direction) : super(repaint: place._open);

  final _FadesInState place;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final _FadesInState(:_before, :_pixelRatio) = place;
    if (_before == null) return;
    // It goes away as well, because a page can be without a color, but later, so
    // that nobody sees through both.
    final gone = Curves.easeInCubic.transform(place._open.value);
    final width = _before.width / _pixelRatio;
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(direction == TextDirection.rtl ? size.width - width : 0, 0)
      ..scale(1 / _pixelRatio)
      ..drawImage(
        _before,
        Offset.zero,
        Paint()..color = Color.fromRGBO(0, 0, 0, 1 - gone),
      );
  }

  @override
  bool shouldRepaint(_Before oldDelegate) => false;

  @override
  bool hitTest(Offset position) => false;
}

/// Something that there can be a picture of.
class _Pictured extends SingleChildRenderObjectWidget {
  const _Pictured({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPictured();
}

class _RenderPictured extends RenderProxyBox {
  @override
  bool get isRepaintBoundary => true;

  /// What was there in the last frame. Nobody can make a picture of something
  /// that Flutter doesn't draw, such as a map or a page of the web.
  ui.Image? picture(double pixelRatio) => switch (layer) {
    final OffsetLayer layer
        when !size.isEmpty && layer.supportsRasterization() =>
      layer.toImageSync(Offset.zero & size, pixelRatio: pixelRatio),
    _ => null,
  };
}
