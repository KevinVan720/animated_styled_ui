import 'dart:math' show max, min;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A title with something before it, and with some actions after it.
///
/// In its least height, all of them are beside each other. In its full height,
/// the title is larger, and below the others. In between, it is on its way. So
/// all that has to change while a page scrolls is the height of this.
class TitleRow extends MultiChildRenderObjectWidget {
  /// Creates a row. The [title] and the [subtitle] have to be on one line.
  TitleRow({
    super.key,
    required this.height,
    required this.alignment,
    required this.largeFraction,
    required this.titleScale,
    required this.subtitleScale,
    required Widget leading,
    required Widget title,
    required Widget subtitle,
    required List<Widget> actions,
  }) : super(children: [leading, title, subtitle, ...actions]);

  /// How high the row is at least.
  final double height;

  /// Where the title is. It keeps away from what is beside it.
  final AlignmentGeometry alignment;

  /// How much of the space for the large title there is, from 0 to 1.
  final double largeFraction;

  /// How much larger the large title is, and the subtitle below it.
  final double titleScale, subtitleScale;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTitleRow(
    height: height,
    alignment: alignment.resolve(Directionality.of(context)),
    direction: Directionality.of(context),
    largeFraction: largeFraction,
    titleScale: titleScale,
    subtitleScale: subtitleScale,
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTitleRow)
      ..height = height
      ..alignment = alignment.resolve(Directionality.of(context))
      ..direction = Directionality.of(context)
      ..largeFraction = largeFraction
      ..titleScale = titleScale
      ..subtitleScale = subtitleScale;
  }
}

class _TitleRowParentData extends ContainerBoxParentData<RenderBox> {
  double scale = 1;

  Matrix4 get transform =>
      Matrix4.translationValues(offset.dx, offset.dy, 0)
        ..scaleByDouble(scale, scale, 1, 1);
}

/// Where a text goes: how wide it can be before it gets larger, and its place.
typedef _TextPlace = ({double maxWidth, double scale, Offset offset});

typedef _Places = ({
  Size size,
  double rowHeight,
  List<Size> actions,
  _TextPlace title,
  _TextPlace subtitle,
});

class _RenderTitleRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TitleRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TitleRowParentData> {
  _RenderTitleRow({
    required this._height,
    required this._alignment,
    required this._direction,
    required this._largeFraction,
    required this._titleScale,
    required this._subtitleScale,
  });

  /// The space beside the texts, and the space below a large title.
  static const _inset = 8.0, _below = 8.0;

  /// How much of the width the title gets at least, if it needs that.
  static const _leastForTitle = 0.4;

  double _height, _largeFraction, _titleScale, _subtitleScale;
  Alignment _alignment;
  TextDirection _direction;

  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  set largeFraction(double value) {
    if (value == _largeFraction) return;
    _largeFraction = value;
    markNeedsLayout();
  }

  set titleScale(double value) {
    if (value == _titleScale) return;
    _titleScale = value;
    markNeedsLayout();
  }

  set subtitleScale(double value) {
    if (value == _subtitleScale) return;
    _subtitleScale = value;
    markNeedsLayout();
  }

  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _leading => firstChild!;
  RenderBox get _title => childAfter(_leading)!;
  RenderBox get _subtitle => childAfter(_title)!;
  Iterable<RenderBox> get _actions => getChildrenAsList().skip(3);

  static _TitleRowParentData _dataOf(RenderBox child) =>
      child.parentData! as _TitleRowParentData;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _TitleRowParentData) {
      child.parentData = _TitleRowParentData();
    }
  }

  /// The width of the texts if they are as wide as they want to be.
  double get _textWidth => max(
    _title.getMaxIntrinsicWidth(double.infinity),
    _subtitle.getMaxIntrinsicWidth(double.infinity),
  );

  /// Lays out what is beside the title, and finds a place for the title. The
  /// texts are only measured.
  _Places _place(BoxConstraints limits, ChildLayouter layout) {
    final most = limits.maxWidth;
    final leading = layout(_leading, BoxConstraints(maxWidth: most));
    final texts = _textWidth;
    final actions = _layoutActions(
      most - leading.width,
      texts == 0 ? 0 : min(texts + 2 * _inset, most * _leastForTitle),
      layout,
    );
    final taken = actions.fold(0.0, (width, action) => width + action.width);
    final width = limits.constrainWidth(
      most.isFinite
          ? most
          : max(
              leading.width + texts + 2 * _inset + taken,
              _largeFraction == 0 ? 0 : texts * _titleScale + 2 * _inset,
            ),
    );
    final wide = max(0.0, width - 2 * _inset);
    final slot = max(0.0, wide - leading.width - taken);

    Size sizeIn(RenderBox text, double maxWidth) =>
        text.getDryLayout(BoxConstraints(maxWidth: maxWidth));
    final title = sizeIn(_title, slot), subtitle = sizeIn(_subtitle, slot);
    final texted = title.height + subtitle.height;
    var row = [
      _height,
      leading.height,
      texted,
      for (final action in actions) action.height,
    ].reduce(max);
    var largeTitle = 0.0, large = 0.0;
    if (_largeFraction > 0 && texted > 0) {
      largeTitle = sizeIn(_title, wide / _titleScale).height * _titleScale;
      large =
          largeTitle +
          sizeIn(_subtitle, wide / _subtitleScale).height * _subtitleScale +
          _below;
    }
    final height = limits.constrainHeight(row + _largeFraction * large);
    if (large == 0) row = height;
    // How far the title is on its way to its large place.
    final open = large == 0
        ? 0.0
        : clampDouble((height - row) / large, 0, 1).toDouble();
    // To the side, it moves sooner. So it doesn't get under a button that is
    // beside its small place.
    final aside = open * open * open;

    final top = (row - texted) * (_alignment.y + 1) / 2;
    final largeTop = row + max(0, height - row - large);
    // Seen from where a text starts.
    final x = _direction == TextDirection.rtl ? -_alignment.x : _alignment.x;
    _TextPlace at(
      RenderBox text,
      double largeScale, {
      required double from,
      required double to,
    }) {
      final scale = lerpDouble(1, largeScale, open)!;
      final maxWidth = lerpDouble(slot, wide, aside)! / scale;
      final textWidth = sizeIn(text, maxWidth).width * scale;
      final start = _inset + (wide - textWidth) * (x + 1) / 2;
      final small = max(
        leading.width + _inset,
        min(start, width - taken - _inset - textWidth),
      );
      final offset = lerpDouble(small, start, aside)!;
      return (
        maxWidth: maxWidth,
        scale: scale,
        offset: Offset(
          _direction == TextDirection.rtl ? width - offset - textWidth : offset,
          lerpDouble(from, to, open)!,
        ),
      );
    }

    return (
      size: Size(width, height),
      rowHeight: row,
      actions: actions,
      title: at(_title, _titleScale, from: top, to: largeTop),
      subtitle: at(
        _subtitle,
        _subtitleScale,
        from: top + title.height,
        to: largeTop + largeTitle,
      ),
    );
  }

  /// Lays out the actions in this [space], of which the title wants a part.
  ///
  /// If there is too little of it, those get narrower that can, such as a
  /// button with several words. A word stays whole, also if that takes some
  /// space from the title.
  List<Size> _layoutActions(
    double space,
    double forTitle,
    ChildLayouter layout,
  ) {
    final limits = BoxConstraints(maxWidth: max(0, space));
    final sizes = [for (final action in _actions) layout(action, limits)];
    final wanted = sizes.fold(0.0, (sum, size) => sum + size.width);
    if (wanted <= space - forTitle) return sizes;
    final least = [
      for (final (index, action) in _actions.indexed)
        min(action.getMinIntrinsicWidth(double.infinity), sizes[index].width),
    ];
    final words = least.fold(0.0, (sum, width) => sum + width);
    final width = clampDouble(
      words,
      max(0, space - forTitle),
      max(0, space - forTitle / 2),
    );
    return [
      for (final (index, action) in _actions.indexed)
        layout(
          action,
          BoxConstraints(
            maxWidth: width < words
                ? least[index] * width / words
                : lerpDouble(
                    least[index],
                    sizes[index].width,
                    wanted > words ? (width - words) / (wanted - words) : 0,
                  )!,
          ),
        ),
    ];
  }

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _title.getMinIntrinsicWidth(double.infinity),
    _subtitle.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => _place(
    const BoxConstraints(),
    ChildLayoutHelper.dryLayoutChild,
  ).size.width;

  /// The least height is that with a small title.
  @override
  double computeMinIntrinsicHeight(double width) => _place(
    BoxConstraints(maxWidth: width),
    ChildLayoutHelper.dryLayoutChild,
  ).rowHeight;

  @override
  double computeMaxIntrinsicHeight(double width) => _place(
    BoxConstraints(maxWidth: width),
    ChildLayoutHelper.dryLayoutChild,
  ).size.height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).size;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final (:maxWidth, :scale, :offset) = _place(
      constraints,
      ChildLayoutHelper.dryLayoutChild,
    ).title;
    final line = _title.getDryBaseline(
      BoxConstraints(maxWidth: maxWidth),
      baseline,
    );
    return line == null ? null : offset.dy + line * scale;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = _title.getDistanceToActualBaseline(baseline);
    final data = _dataOf(_title);
    return line == null ? null : data.offset.dy + line * data.scale;
  }

  @override
  void performLayout() {
    final places = _place(constraints, ChildLayoutHelper.layoutChild);
    size = places.size;
    void put(RenderBox child, double x) {
      _dataOf(child).offset = Offset(
        _direction == TextDirection.rtl ? size.width - x - child.size.width : x,
        (places.rowHeight - child.size.height) / 2,
      );
    }

    put(_leading, 0);
    var x = size.width;
    for (final action in _actions.toList().reversed) {
      x -= action.size.width;
      put(action, x);
    }
    for (final (text, (:maxWidth, :scale, :offset)) in [
      (_title, places.title),
      (_subtitle, places.subtitle),
    ]) {
      text.layout(BoxConstraints(maxWidth: maxWidth), parentUsesSize: true);
      _dataOf(text)
        ..offset = offset
        ..scale = scale;
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_dataOf(child).transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in getChildrenAsList().reversed) {
      final isHit = result.addWithPaintTransform(
        transform: _dataOf(child).transform,
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      );
      if (isHit) return true;
    }
    return false;
  }

  final _titleLayer = LayerHandle<TransformLayer>();
  final _subtitleLayer = LayerHandle<TransformLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    void paintText(RenderBox text, LayerHandle<TransformLayer> layer) {
      final data = _dataOf(text);
      if (data.scale == 1) {
        layer.layer = null;
        return context.paintChild(text, offset + data.offset);
      }
      layer.layer = context.pushTransform(
        needsCompositing,
        offset,
        data.transform,
        (context, offset) => context.paintChild(text, offset),
        oldLayer: layer.layer,
      );
    }

    paintText(_title, _titleLayer);
    paintText(_subtitle, _subtitleLayer);
    for (final child in [_leading, ..._actions]) {
      context.paintChild(child, offset + _dataOf(child).offset);
    }
  }

  @override
  void dispose() {
    _titleLayer.layer = null;
    _subtitleLayer.layer = null;
    super.dispose();
  }
}
