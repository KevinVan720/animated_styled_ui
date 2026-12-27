import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lays out some steps: their marks with lines between them, and a label for
/// each mark.
///
/// In a row, the first mark is at the start and the last one at the end, with
/// the labels below them. If there is too little space for all labels, only
/// that of the current step is there. In a column, the labels are beside the
/// marks.
class StepsLayout extends MultiChildRenderObjectWidget {
  /// Lays out some steps.
  ///
  /// There are as many [labels] and [areas] as [marks]. Each area is around all
  /// of a step. The lines and what fills them are between two marks, so there
  /// is one less of them.
  StepsLayout({
    super.key,
    required this.direction,
    required this.target,
    required this.filled,
    required List<Widget> lines,
    required List<Widget> fills,
    required List<Widget> marks,
    required List<Widget> labels,
    required List<Widget> areas,
  }) : super(children: [...lines, ...fills, ...marks, ...labels, ...areas]);

  /// Whether the steps are beside or below each other.
  final Axis direction;

  /// How high each area is at least.
  final double target;

  /// How far each line is filled, from 0 to 1. All lines before the current
  /// step are full, and all others are empty.
  final Glide filled;

  @override
  RenderSteps createRenderObject(BuildContext context) => RenderSteps(
    direction: direction,
    target: target,
    filled: filled,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderSteps renderObject) =>
      renderObject
        ..direction = direction
        ..target = target
        ..filled = filled
        ..textDirection = Directionality.of(context);
}

/// Where something of a step is.
class StepParentData extends ContainerBoxParentData<RenderBox> {}

/// See [StepsLayout].
class RenderSteps extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, StepParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, StepParentData> {
  /// Lays out some steps.
  RenderSteps({
    required this._direction,
    required this._target,
    required this._filled,
    required this._textDirection,
  });

  /// See [StepsLayout.direction].
  Axis get direction => _direction;
  Axis _direction;
  set direction(Axis value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  /// See [StepsLayout.target].
  double get target => _target;
  double _target;
  set target(double value) {
    if (value == _target) return;
    _target = value;
    markNeedsLayout();
  }

  /// See [StepsLayout.filled].
  Glide get filled => _filled;
  Glide _filled;
  set filled(Glide value) {
    // It may have changed without telling it.
    markNeedsLayout();
    if (value == _filled) return;
    if (attached) _filled.removeListener(markNeedsLayout);
    _filled = value;
    if (attached) _filled.addListener(markNeedsLayout);
  }

  /// The first step is on the left or on the right.
  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! StepParentData) {
      child.parentData = StepParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _filled.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _filled.removeListener(markNeedsLayout);
    super.detach();
  }

  /// The space between a mark and its label, and between two labels.
  static const _gap = 8.0;

  /// The space between a mark and a line, and between two marks in a column.
  static const _lineGap = 6.0, _between = 28.0;

  /// How far it is from one mark to the next one in a row, where nothing limits
  /// that.
  static const _usualWay = 88.0;

  bool get _isRow => direction == Axis.horizontal;

  int get _count => (childCount + 2) ~/ 5;

  /// Each kind of children.
  ({
    List<RenderBox> lines,
    List<RenderBox> fills,
    List<RenderBox> marks,
    List<RenderBox> labels,
    List<RenderBox> areas,
  })
  get _parts {
    final all = getChildrenAsList(), count = _count, first = 2 * count - 2;
    return (
      lines: all.sublist(0, count - 1),
      fills: all.sublist(count - 1, first),
      marks: all.sublist(first, first + count),
      labels: all.sublist(first + count, first + 2 * count),
      areas: all.sublist(first + 2 * count),
    );
  }

  static double _most(Iterable<double> lengths) => lengths.fold(0, max);
  static double _sum(Iterable<double> lengths) =>
      lengths.fold(0, (sum, length) => sum + length);

  /// How wide a row has to be, so that all labels fit into one line.
  double _rowWidth(double Function(RenderBox child) widthOf) {
    final (:marks, :labels, lines: _, fills: _, areas: _) = _parts;
    final widths = marks.map(widthOf).toList(), last = marks.length - 1;
    // How far a label reaches to both sides of the middle of its mark. It
    // doesn't leave the row.
    (double, double) reachOf(int index) {
      final half = widths[index] / 2, label = widthOf(labels[index]);
      return (
        index == last ? max(label - half, label / 2) : label / 2,
        index == 0 ? max(label - half, label / 2) : label / 2,
      );
    }

    var way = _usualWay;
    for (var index = 0; index < last; index++) {
      way = max(way, reachOf(index).$2 + _gap + reachOf(index + 1).$1);
    }
    return last == 0
        ? max(widths.first, widthOf(labels.first))
        : (widths.first + widths.last) / 2 + way * last;
  }

  double _columnWidth(double Function(RenderBox child) widthOf) =>
      _most(_parts.marks.map(widthOf)) +
      _gap +
      _most(_parts.labels.map(widthOf));

  @override
  double computeMinIntrinsicWidth(double height) {
    double widthOf(RenderBox child) =>
        child.getMinIntrinsicWidth(double.infinity);
    return _isRow
        ? _sum(_parts.marks.map(widthOf)) + 4 * _lineGap * (_count - 1)
        : _columnWidth(widthOf);
  }

  @override
  double computeMaxIntrinsicWidth(double height) => (_isRow
      ? _rowWidth
      : _columnWidth)((child) => child.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) => (_isRow
      ? _layOutRow
      : _layOutColumn)(constraints, ChildLayoutHelper.dryLayoutChild, null);

  // The first label has it.
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final (:marks, :labels, lines: _, fills: _, areas: _) = _parts;
    final sizes = marks.map(
      (mark) => mark.getDryLayout(const BoxConstraints()),
    );
    final label = labels.first;
    if (_isRow) {
      final own = label.getDryBaseline(const BoxConstraints(), baseline);
      return own == null
          ? null
          : _most(sizes.map((size) => size.height)) + _gap + own;
    }
    final limits = BoxConstraints(
      maxWidth: max(
        0,
        constraints.maxWidth - _most(sizes.map((size) => size.width)) - _gap,
      ),
    );
    final own = label.getDryBaseline(limits, baseline);
    return own == null
        ? null
        : own +
              max(0, sizes.first.height - label.getDryLayout(limits).height) /
                  2;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final label = _parts.labels.first;
    final own = label.getDistanceToActualBaseline(baseline);
    return own == null
        ? null
        : own + (label.parentData! as StepParentData).offset.dy;
  }

  @override
  void performLayout() => size = (_isRow ? _layOutRow : _layOutColumn)(
    constraints,
    ChildLayoutHelper.layoutChild,
    (child, own, place, all) =>
        (child.parentData! as StepParentData).offset = Offset(
          textDirection == TextDirection.ltr
              ? place.dx
              : all.width - place.dx - own.width,
          place.dy,
        ),
  );

  /// Whether there is only one label in a row.
  bool get _isShort => _isRow && _isShortRow;
  bool _isShortRow = false;

  /// How much space each label in a row has, if its mark is at one of these
  /// [middles]. If that is too little for some of them, this is null.
  List<double>? _roomsFor(
    List<RenderBox> labels,
    List<double> middles,
    double width,
  ) {
    final last = labels.length - 1;
    // In one line, some of them can have more space than others.
    var end = -_gap;
    final fits = labels.indexed.every((label) {
      final own = label.$2.getMaxIntrinsicWidth(double.infinity);
      final start = _startOf(own, middles[label.$1], width);
      if (own > width || start < end + _gap) return false;
      end = start + own;
      return true;
    });
    if (fits) return List.filled(labels.length, width);

    double border(int index) => (middles[index] + middles[index + 1]) / 2;
    final rooms = [
      for (var index = 0; index <= last; index++)
        (index == last ? width : border(index) - _gap / 2) -
            (index == 0 ? 0 : border(index - 1) + _gap / 2),
    ];
    bool isEnough(RenderBox label, double room) =>
        label.getMinIntrinsicWidth(double.infinity) <= room &&
        label.getMaxIntrinsicHeight(room) <=
            2.1 * label.getMaxIntrinsicHeight(double.infinity);
    return [
          for (final (index, room) in rooms.indexed)
            isEnough(labels[index], room),
        ].contains(false)
        ? null
        : rooms;
  }

  /// Where a label with its [own] width starts. It is below the [middle] of its
  /// mark, but it doesn't leave the row.
  static double _startOf(double own, double middle, double width) =>
      (middle - own / 2).clamp(0.0, max(0.0, width - own));

  /// Finds out how large a row is, and [put]s everything in its place. The
  /// places start at the first step.
  Size _layOutRow(
    BoxConstraints constraints,
    ChildLayouter layout,
    void Function(RenderBox child, Size own, Offset place, Size all)? put,
  ) {
    final (:lines, :fills, :marks, :labels, :areas) = _parts;
    final last = marks.length - 1;
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : max(
            constraints.minWidth,
            _rowWidth((child) => child.getMaxIntrinsicWidth(double.infinity)),
          );

    final sizes = [
      for (final mark in marks) layout(mark, const BoxConstraints()),
    ];
    final free = max(0.0, width - _sum(sizes.map((size) => size.width)));
    final starts = <double>[], middles = <double>[];
    var start = 0.0;
    for (final Size(width: own) in sizes) {
      starts.add(start);
      middles.add(start + own / 2);
      start += own + (last == 0 ? 0 : free / last);
    }

    final rooms = _roomsFor(labels, middles, width);
    final texts = [
      for (final (index, label) in labels.indexed)
        layout(label, BoxConstraints(maxWidth: rooms?[index] ?? width)),
    ];
    final markHeight = _most(sizes.map((size) => size.height));
    final height = markHeight + _gap + _most(texts.map((text) => text.height));
    final all = constraints.constrain(Size(width, max(target, height)));
    if (put == null) return all;

    if (_isShortRow != (rooms == null)) {
      _isShortRow = !_isShortRow;
      markNeedsCompositingBitsUpdate();
    }
    for (var index = 0; index <= last; index++) {
      final mark = sizes[index], text = texts[index], middle = middles[index];
      put(
        marks[index],
        mark,
        Offset(starts[index], (markHeight - mark.height) / 2),
        all,
      );
      put(
        labels[index],
        text,
        Offset(_startOf(text.width, middle, width), markHeight + _gap),
        all,
      );
      final begin = index == 0 ? 0.0 : (middles[index - 1] + middle) / 2;
      final end = index == last ? width : (middle + middles[index + 1]) / 2;
      final area = Size(max(0, end - begin), all.height);
      layout(areas[index], BoxConstraints.tight(area));
      put(areas[index], area, Offset(begin, 0), all);
      if (index == last) break;

      final from = starts[index] + mark.width + _lineGap;
      final length = max(0.0, starts[index + 1] - _lineGap - from);
      for (final (line, part) in [
        (lines[index], 1.0),
        (fills[index], filled.values[index].clamp(0.0, 1.0)),
      ]) {
        final own = layout(
          line,
          BoxConstraints(
            minWidth: length * part,
            maxWidth: length * part,
            maxHeight: markHeight,
          ),
        );
        put(line, own, Offset(from, (markHeight - own.height) / 2), all);
      }
    }
    return all;
  }

  /// The same for a column.
  Size _layOutColumn(
    BoxConstraints constraints,
    ChildLayouter layout,
    void Function(RenderBox child, Size own, Offset place, Size all)? put,
  ) {
    final (:lines, :fills, :marks, :labels, :areas) = _parts;
    final last = marks.length - 1;
    final sizes = [
      for (final mark in marks) layout(mark, const BoxConstraints()),
    ];
    final markWidth = _most(sizes.map((size) => size.width));
    final before = markWidth + _gap;
    final limits = BoxConstraints(
      maxWidth: max(0, constraints.maxWidth - before),
    );
    final texts = [for (final label in labels) layout(label, limits)];
    final heights = [
      for (var index = 0; index <= last; index++)
        max(sizes[index].height, texts[index].height),
    ];
    // Half of the space around a step belongs to it, but the first one and the
    // last one only have that on one side.
    final between = max(
      _between,
      2 * (target - min(heights.first, heights.last)),
    );
    final starts = <double>[];
    var end = -between;
    for (final height in heights) {
      starts.add(end + between);
      end += between + height;
    }
    final all = constraints.constrain(
      Size(before + _most(texts.map((text) => text.width)), max(target, end)),
    );
    if (put == null) return all;

    for (var index = 0; index <= last; index++) {
      final mark = sizes[index], text = texts[index], start = starts[index];
      put(marks[index], mark, Offset((markWidth - mark.width) / 2, start), all);
      // A label with several lines starts at the top of its mark.
      final down = max(0.0, (mark.height - text.height) / 2);
      put(labels[index], text, Offset(before, start + down), all);
      final begin = index == 0 ? 0.0 : start - between / 2;
      final end = index == last ? all.height : starts[index + 1] - between / 2;
      final area = Size(all.width, max(0, end - begin));
      layout(areas[index], BoxConstraints.tight(area));
      put(areas[index], area, Offset(0, begin), all);
      if (index == last) break;

      final from = start + mark.height + _lineGap;
      final length = max(0.0, starts[index + 1] - _lineGap - from);
      for (final (line, part) in [
        (lines[index], 1.0),
        (fills[index], filled.values[index].clamp(0.0, 1.0)),
      ]) {
        final own = layout(
          line,
          BoxConstraints(
            minHeight: length * part,
            maxHeight: length * part,
            maxWidth: markWidth,
          ),
        );
        put(line, own, Offset((markWidth - own.width) / 2, from), all);
      }
    }
    return all;
  }

  // The labels of a short row fade.
  @override
  bool get alwaysNeedsCompositing => _isShort;

  /// How much of a label is there in a short row: all of that of the current
  /// step, and nothing of all others.
  double _visibilityOf(int index) {
    double part(int line) => filled.values[line].clamp(0.0, 1.0);
    return (index == 0 ? 1 : part(index - 1)) *
        (index == _count - 1 ? 1 : 1 - part(index));
  }

  @override
  bool paintsChild(RenderBox child) {
    final label = _isShort ? _parts.labels.indexOf(child) : -1;
    return label < 0 || _visibilityOf(label) > 0;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_isShort) return defaultPaint(context, offset);
    final (:lines, :fills, :marks, :labels, :areas) = _parts;
    Offset placeOf(RenderBox child) =>
        offset + (child.parentData! as StepParentData).offset;
    for (final child in [...lines, ...fills, ...marks, ...areas]) {
      context.paintChild(child, placeOf(child));
    }
    for (final (index, label) in labels.indexed) {
      final visibility = _visibilityOf(index);
      if (visibility == 0) continue;
      context.pushOpacity(
        placeOf(label),
        (visibility * 255).round(),
        (context, offset) => context.paintChild(label, offset),
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
