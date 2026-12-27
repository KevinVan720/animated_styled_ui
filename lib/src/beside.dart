import 'dart:math' show max, min;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Some texts with a button.
///
/// The button is beside them. If it would take too much of their space there,
/// for example because of large letters, it is below them.
class Beside extends MultiChildRenderObjectWidget {
  /// Puts a [button] beside some [texts].
  Beside({
    super.key,
    this.isAtEnd = true,
    this.spaceBelow = 0,
    required Widget texts,
    required Widget button,
  }) : super(children: [texts, button]);

  /// Whether a button below the texts is at the end of the line, and not at the
  /// start.
  final bool isAtEnd;

  /// How much space is below a button that is below the texts. If the texts
  /// have some space around them, a button beside them doesn't need more.
  final double spaceBelow;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBeside(Directionality.of(context), isAtEnd, spaceBelow);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderBeside).update(
      Directionality.of(context),
      isAtEnd: isAtEnd,
      spaceBelow: spaceBelow,
    );
  }
}

class _BesideParentData extends ContainerBoxParentData<RenderBox> {}

typedef _Places = ({Size all, Offset texts, Offset button});

class _RenderBeside extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BesideParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BesideParentData> {
  _RenderBeside(this._direction, this._isAtEnd, this._spaceBelow);

  /// How much of the width the button gets while the texts need several lines.
  static const _mostForButton = 0.4;
  static const _gapAbove = 4.0;

  /// How far the button is from the texts, if there is one.
  static double _gapBeside(double button) => button > 0 ? 12 : 0;

  TextDirection _direction;
  bool _isAtEnd;
  double _spaceBelow;

  void update(
    TextDirection direction, {
    required bool isAtEnd,
    required double spaceBelow,
  }) {
    if ((direction, isAtEnd, spaceBelow) ==
        (_direction, _isAtEnd, _spaceBelow)) {
      return;
    }
    _direction = direction;
    _isAtEnd = isAtEnd;
    _spaceBelow = spaceBelow;
    markNeedsLayout();
  }

  RenderBox get _texts => firstChild!;
  RenderBox get _button => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _BesideParentData) {
      child.parentData = _BesideParentData();
    }
  }

  /// How much of the width is left for the texts if the button is beside them.
  static double _restOf(double width, double button) =>
      width - button - _gapBeside(button);

  bool _isBeside(double width, double button) =>
      button <= width * _mostForButton ||
      _texts.getMaxIntrinsicWidth(double.infinity) <= _restOf(width, button);

  /// How high both are if the button is below the texts. The space around it
  /// only opens along with it.
  double _heightOf(double texts, double button) =>
      texts + min(_gapAbove, button) + button + min(_spaceBelow, button);

  _Places _place(BoxConstraints limits, ChildLayouter layout) {
    final width = limits.maxWidth;
    final button = layout(_button, BoxConstraints(maxWidth: width));
    final isBeside = _isBeside(width, button.width);
    final texts = layout(
      _texts,
      BoxConstraints(maxWidth: isBeside ? _restOf(width, button.width) : width),
    );
    final all = limits.constrain(
      isBeside
          ? Size(
              texts.width + _gapBeside(button.width) + button.width,
              max(texts.height, button.height),
            )
          : Size(
              max(texts.width, button.width),
              _heightOf(texts.height, button.height),
            ),
    );
    double middle(Size size) => isBeside ? (all.height - size.height) / 2 : 0;
    double left(Size size, {required bool isAtEnd}) =>
        isAtEnd == (_direction == TextDirection.ltr)
        ? all.width - size.width
        : 0;
    return (
      all: all,
      texts: Offset(left(texts, isAtEnd: false), middle(texts)),
      button: Offset(
        left(button, isAtEnd: isBeside || _isAtEnd),
        isBeside
            ? middle(button)
            : texts.height + min(_gapAbove, button.height),
      ),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _texts.getMinIntrinsicWidth(double.infinity),
    _button.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) {
    final button = _button.getMaxIntrinsicWidth(double.infinity);
    return _texts.getMaxIntrinsicWidth(double.infinity) +
        _gapBeside(button) +
        button;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) {
    final button = _button.getMaxIntrinsicWidth(double.infinity);
    final height = _button.getMaxIntrinsicHeight(width);
    return _isBeside(width, button)
        ? max(_texts.getMaxIntrinsicHeight(_restOf(width, button)), height)
        : _heightOf(_texts.getMaxIntrinsicHeight(width), height);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).all;

  @override
  void performLayout() {
    final places = _place(constraints, ChildLayoutHelper.layoutChild);
    (_texts.parentData! as _BesideParentData).offset = places.texts;
    (_button.parentData! as _BesideParentData).offset = places.button;
    size = places.all;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final limits = <RenderBox, BoxConstraints>{};
    final places = _place(constraints, (child, constraints) {
      limits[child] = constraints;
      return child.getDryLayout(constraints);
    });
    for (final (child, place) in [
      (_texts, places.texts),
      (_button, places.button),
    ]) {
      if (child.getDryBaseline(limits[child]!, baseline) case final line?) {
        return place.dy + line;
      }
    }
    return null;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// Something small in a row of texts that lines up with their letters, such as
/// an icon. Its middle is where that of the first letters is.
class InLine extends SingleChildRenderObjectWidget {
  /// Puts its child beside letters of this [fontSize].
  const InLine({super.key, required this.fontSize, super.child});

  /// How large the letters are, before somebody asks for larger ones.
  final double fontSize;

  double _lettersIn(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(fontSize) * 0.7;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderInLine(_lettersIn(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderInLine).letters = _lettersIn(context);
  }
}

class _RenderInLine extends RenderProxyBox {
  _RenderInLine(this._letters);

  /// How high a large letter is.
  double _letters;
  set letters(double value) {
    if (value == _letters) return;
    _letters = value;
    markNeedsLayout();
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => (getDryLayout(constraints).height + _letters) / 2;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      (size.height + _letters) / 2;
}
