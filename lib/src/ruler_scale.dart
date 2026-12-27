import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Knows where each line of a ruler is. A [RulerScale] shows them.
class RulerLines {
  /// Creates the lines of a ruler that is at this [place].
  RulerLines(this.place);

  /// How many lines are before the one in the middle. This can be between two
  /// of them.
  final ValueListenable<double> place;

  /// How many lines come after the first one.
  int count = 0;

  /// After how many of them there is a longer one, with a number.
  int majorEvery = 1;

  /// Whether the numbers grow to the left.
  bool isMirrored = false;

  /// How far apart they are, how much of them can be seen, and how wide the
  /// widest number is. The [RulerScale] measures that.
  double spacing = 1, width = 0, widest = 0;

  /// How far a line is to the right of the middle.
  double wayTo(int index) =>
      (index - place.value) * (isMirrored ? -spacing : spacing);

  /// How many lines there are on this [way] to the right.
  double linesIn(double way) => way / (isMirrored ? -spacing : spacing);

  /// How far something is to the right of the middle.
  double wayOf(Offset globalPosition) =>
      _box!.globalToLocal(globalPosition).dx - width / 2;
  RenderBox? _box;

  /// The first and the last of all lines that are not more than this [way] away
  /// from the middle.
  (int, int) _within(double way) => (
    max(0, (place.value - way / spacing).ceil()),
    min(count, (place.value + way / spacing).floor()),
  );

  /// The first and the last number in the view, and one more at each side.
  (int, int) get _labels {
    final (first, last) = _within((width + widest) / 2);
    return (
      max(0, first ~/ majorEvery - 1),
      min(count ~/ majorEvery, last ~/ majorEvery + 1),
    );
  }

  /// Draws the line in the middle at the places of all short lines.
  void spreadShort(Canvas canvas, StyledBox box, VoidCallback draw) =>
      _spread(canvas, draw, isLong: false);

  /// The same for the longer ones.
  void spreadLong(Canvas canvas, StyledBox box, VoidCallback draw) =>
      _spread(canvas, draw, isLong: true);

  void _spread(Canvas canvas, VoidCallback draw, {required bool isLong}) {
    final (first, last) = _within(width / 2 + spacing);
    for (var index = first; index <= last; index++) {
      if ((index % majorEvery == 0) != isLong) continue;
      canvas
        ..save()
        ..translate(wayTo(index), 0);
      draw();
      canvas.restore();
    }
  }
}

/// Shows the lines and the numbers of a ruler, and what is in front of the
/// middle.
///
/// There are only a few boxes, also if there are thousands of lines.
class RulerScale extends StatefulWidget {
  /// Creates a scale.
  const RulerScale({
    super.key,
    required this.lines,
    required this.short,
    required this.long,
    required this.labelAt,
    required this.indicator,
  });

  /// Where the lines are. This has to be the same object after each build.
  final RulerLines lines;

  /// The line in the middle, which draws itself at the places of all others. As
  /// wide as the [short] one is with its margin, as far apart are all of them.
  final Widget short, long;

  /// Builds the number for one of the lines.
  final Widget Function(int index) labelAt;

  /// What shows where the middle is.
  final Widget indicator;

  @override
  State<RulerScale> createState() => _RulerScaleState();
}

class _RulerScaleState extends State<RulerScale> {
  RulerLines get _lines => widget.lines;

  /// The numbers that are there now.
  (int, int) _labels = (0, 0);

  void _update() {
    if (mounted && _lines._labels != _labels) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _lines.place.addListener(_update);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Nobody knows yet how wide it will be.
    if (_lines.width == 0) _lines.width = MediaQuery.sizeOf(context).width;
  }

  @override
  void dispose() {
    _lines.place.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (first, last) = _labels = _lines._labels;
    final end = _lines.count ~/ _lines.majorEvery;
    return _Scale(
      lines: _lines,
      onResize: _update,
      children: [
        widget.short,
        widget.long,
        for (final label in {
          for (var label = first; label <= last; label++) label,
          // These two say how high and how wide a number can be.
          0,
          end,
        })
          _At(
            key: PartKey(label),
            index: label * _lines.majorEvery,
            child: widget.labelAt(label * _lines.majorEvery),
          ),
        widget.indicator,
      ],
    );
  }
}

/// The place of a number.
class _At extends ParentDataWidget<_ScaleData> {
  const _At({super.key, required this.index, required super.child});

  final int index;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _ScaleData;
    if (data.index == index) return;
    data.index = index;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => _Scale;
}

class _ScaleData extends ContainerBoxParentData<RenderBox> {
  /// The line of a number. Everything else has none.
  int? index;

  /// Whether it is in the view, and has enough space.
  bool isShown = true;
}

class _Scale extends MultiChildRenderObjectWidget {
  const _Scale({
    required this.lines,
    required this.onResize,
    required super.children,
  });

  final RulerLines lines;

  /// Called after a frame in which the scale had another size than before.
  final VoidCallback onResize;

  @override
  _RenderScale createRenderObject(BuildContext context) =>
      _RenderScale(lines, onResize);

  @override
  void updateRenderObject(BuildContext context, _RenderScale renderObject) =>
      renderObject.markNeedsLayout();
}

class _RenderScale extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ScaleData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ScaleData> {
  _RenderScale(this.lines, this.onResize);

  final RulerLines lines;
  final VoidCallback onResize;

  static _ScaleData _dataOf(RenderBox child) => child.parentData! as _ScaleData;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ScaleData) child.parentData = _ScaleData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    lines
      .._box = this
      ..place.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    lines.place.removeListener(markNeedsLayout);
    super.detach();
  }

  /// How high the lines are, and how high the numbers below them.
  (double, double) _heights(ChildLayouter layoutChild) {
    var ofLines = 0.0, ofLabels = 0.0;
    for (final child in getChildrenAsList()) {
      final height = layoutChild(child, const BoxConstraints()).height;
      if (_dataOf(child).index == null) {
        ofLines = max(ofLines, height);
      } else {
        ofLabels = max(ofLabels, height);
      }
    }
    return (ofLines, ofLabels);
  }

  @override
  double computeMinIntrinsicWidth(double height) => Place.fieldWidth;

  @override
  double computeMaxIntrinsicWidth(double height) => Place.fieldWidth;

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizeIn(constraints, _heights(ChildLayoutHelper.dryLayoutChild));

  // There is nothing to align the moving numbers to.
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  Size _sizeIn(BoxConstraints constraints, (double, double) heights) =>
      constraints.constrain(
        Size(
          constraints.hasBoundedWidth ? constraints.maxWidth : Place.fieldWidth,
          heights.$1 + heights.$2,
        ),
      );

  @override
  void performLayout() {
    final heights = _heights(ChildLayoutHelper.layoutChild);
    final (ofLines, ofLabels) = heights;
    size = _sizeIn(constraints, heights);
    final [short, long, ...labels, indicator] = getChildrenAsList();
    final before = (lines.width, lines.spacing, lines.widest);
    lines
      ..width = size.width
      ..spacing = max(1, (lines.majorEvery == 1 ? long : short).size.width)
      ..widest = [for (final label in labels) label.size.width].reduce(max);
    if (before != (lines.width, lines.spacing, lines.widest)) {
      SchedulerBinding.instance.addPostFrameCallback((_) => onResize());
    }

    final top = (size.height - ofLines - ofLabels) / 2;
    final start = top + (ofLines - long.size.height) / 2;
    void put(RenderBox child, double top, [double way = 0]) =>
        _dataOf(child).offset = Offset(
          (size.width - child.size.width) / 2 + way,
          top,
        );
    put(short, start);
    put(long, start);
    put(indicator, top + (ofLines - indicator.size.height) / 2);
    // They draw themselves at many places.
    short.markNeedsPaint();
    long.markNeedsPaint();

    // If there isn't enough space for all numbers, some of them are missing.
    var stride = lines.majorEvery;
    while (stride * lines.spacing < lines.widest) {
      stride *= 2;
    }
    for (final label in labels) {
      final data = _dataOf(label), way = lines.wayTo(data.index!);
      put(label, top + ofLines, way);
      data.isShown =
          data.index! % stride == 0 &&
          way.abs() < (size.width + label.size.width) / 2;
    }
  }

  @override
  bool paintsChild(RenderBox child) => _dataOf(child).isShown;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in getChildrenAsList()) {
      if (!paintsChild(child)) continue;
      context.paintChild(child, _dataOf(child).offset + offset);
    }
  }
}
