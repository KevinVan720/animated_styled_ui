import 'dart:math' show min;
import 'dart:ui' as ui show Image;

import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawCodeLine;

/// The lines of a code, with a box behind some of them.
///
/// The boxes are as wide as all of this, also if the code isn't, and they stay
/// where they are if somebody scrolls it to the side.
///
/// If there are other lines now, they fade in while the ones from before fade
/// out in the same place. Nothing happens to those that are still the same.
class CodeLines extends StatefulWidget {
  /// Creates the lines of a code.
  const CodeLines({
    super.key,
    required this.lines,
    required this.space,
    required this.boxes,
    required this.motion,
    required this.child,
  });

  /// What is in the code.
  final List<RawCodeLine> lines;

  /// How much space there is above and below the lines.
  final EdgeInsets space;

  /// The boxes, with the number of the line that each one is behind.
  final Map<int, Widget> boxes;

  /// How other lines fade in.
  final StyleMotion motion;

  /// The code.
  final Widget child;

  @override
  State<CodeLines> createState() => _CodeLinesState();
}

/// Which lines are other ones after a change: all of them, except for the first
/// ones and the last ones.
typedef _Change = ({int number, int first, int last});

class _CodeLinesState extends State<CodeLines>
    with SingleTickerProviderStateMixin {
  _Change _change = (number: 0, first: 0, last: 0);

  /// How much can still be seen of the lines from before, from 1 to 0.
  late final _rest = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  );

  /// Before this, it is too soon for others to fade in. Somebody may change
  /// something in each frame, with a slider for example.
  static const _soon = Duration(milliseconds: 200);
  Duration? _changedAt;

  @override
  void didUpdateWidget(CodeLines oldWidget) {
    super.didUpdateWidget(oldWidget);
    final CodeLines(:lines, :motion) = widget;
    final before = oldWidget.lines;
    if (identical(lines, before)) return;

    final least = min(lines.length, before.length);
    var first = 0, last = 0;
    while (first < least && _isSame(lines[first], before[first])) {
      first++;
    }
    if (first == lines.length && first == before.length) return;
    // Somebody is still writing this one.
    if (first == before.length - 1 &&
        first < lines.length &&
        lines[first].text.startsWith(before[first].text)) {
      first++;
    }
    while (last < least - first &&
        _isSame(
          lines[lines.length - 1 - last],
          before[before.length - 1 - last],
        )) {
      last++;
    }

    final time = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final isSoon = switch (_changedAt) {
      final last? => time - last < _soon,
      null => false,
    };
    _changedAt = time;
    if (isSoon || motion == StyleMotion.none) return;
    _change = (number: _change.number + 1, first: first, last: last);
    _rest
      ..moveTo(const [1], EdgeInsets.zero, StyleMotion.none)
      ..moveTo(const [0], EdgeInsets.zero, motion);
  }

  static bool _isSame(RawCodeLine a, RawCodeLine b) =>
      identical(a, b) ||
      a.text == b.text &&
          a.change == b.change &&
          a.number == b.number &&
          a.span == b.span;

  @override
  void dispose() {
    _rest.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _CodeLines(
    space: widget.space,
    numbers: [...widget.boxes.keys],
    change: _change,
    rest: _rest,
    pixels: MediaQuery.devicePixelRatioOf(context),
    children: [widget.child, ...widget.boxes.values],
  );
}

class _CodeLines extends MultiChildRenderObjectWidget {
  const _CodeLines({
    required this.space,
    required this.numbers,
    required this.change,
    required this.rest,
    required this.pixels,
    required super.children,
  });

  final EdgeInsets space;
  final List<int> numbers;
  final _Change change;
  final Glide rest;

  /// How many pixels of the screen there are in one of ours.
  final double pixels;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCodeLines(space, numbers, change, rest);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderCodeLines)
        // This is first, because it is about what can be seen now.
        ..setChange(change, pixels)
        ..space = space
        ..numbers = numbers;
}

class _LineParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderCodeLines extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _LineParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _LineParentData> {
  _RenderCodeLines(this._space, this._numbers, this._change, this._rest);

  EdgeInsets _space;
  set space(EdgeInsets value) {
    if (value == _space) return;
    _space = value;
    markNeedsLayout();
  }

  List<int> _numbers;
  set numbers(List<int> value) {
    _numbers = value;
    markNeedsLayout();
  }

  RenderBox get _code => firstChild!;

  /// Where each line begins. All of them are in the only column in the code. If
  /// a later version of ui_core does that in another way, this is empty, and the
  /// code has no boxes.
  List<double> get _tops {
    RenderFlex? column;
    void look(RenderObject object) {
      if (column != null) return;
      if (object case RenderFlex(direction: Axis.vertical)) {
        column = object;
      } else {
        object.visitChildren(look);
      }
    }

    look(_code);
    final tops = <double>[];
    column?.visitChildren((line) {
      tops.add(_space.top + (line.parentData! as FlexParentData).offset.dy);
    });
    return tops;
  }

  final Glide _rest;
  _Change _change;

  /// Whether somebody has seen the lines from before the last change. They can
  /// be on a page that is behind another one.
  bool _wasSeen = false;

  /// A picture of those that are other ones now, and where that is.
  ({ui.Image image, Rect place})? _before;

  /// Where the last lines that are still the same were then.
  double? _lastTop;

  /// Takes a picture of all lines that are other ones after the change.
  void setChange(_Change change, double pixels) {
    if (change.number == _change.number) return;
    _change = change;
    _forget();
    final layer = this.layer;
    _wasSeen = layer is OffsetLayer && layer.attached;
    if (!_wasSeen) return;
    final tops = _tops;
    final (number: _, :first, :last) = change;
    _lastTop = last == 0 || last > tops.length
        ? null
        : tops[tops.length - last];
    if (first >= tops.length) return;
    final place = Rect.fromLTRB(0, tops[first], size.width, size.height);
    if (place.isEmpty) return;
    // A long code would be too much for some devices. Nobody sees details of
    // something that is on its way out.
    final sharpness = min(pixels, 4096 / place.longestSide);
    _before = (
      image: (layer! as OffsetLayer).toImageSync(place, pixelRatio: sharpness),
      place: place,
    );
  }

  void _forget() {
    _before?.image.dispose();
    _before = null;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _rest.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _rest.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _LineParentData) {
      child.parentData = _LineParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _code.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _code.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _code.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _code.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _code.getDryLayout(constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _code.getDryBaseline(constraints, baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _code.getDistanceToActualBaseline(baseline);

  @override
  void performLayout() {
    size = (_code..layout(constraints, parentUsesSize: true)).size;
    final tops = _numbers.isEmpty ? const <double>[] : _tops;
    var box = childAfter(_code);
    for (final number in _numbers) {
      final isThere = number < tops.length;
      final top = isThere ? tops[number] : 0.0;
      final bottom = switch (number + 1) {
        final next when next < tops.length => tops[next],
        _ => isThere ? size.height - _space.bottom : 0.0,
      };
      box!.layout(BoxConstraints.tight(Size(size.width, bottom - top)));
      (box.parentData! as _LineParentData).offset = Offset(0, top);
      box = childAfter(box);
    }
  }

  /// This can be seen in [_before].
  @override
  bool get isRepaintBoundary => true;

  final _fading = LayerHandle<ShaderMaskLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    final rest = _wasSeen ? _rest.values.first.clamp(0.0, 1.0) : 0.0;
    if (rest == 0) {
      _forget();
      _fading.layer = null;
      return _paintLines(context, offset);
    }
    // The last lines only stay as they are if they are still in their place.
    final tops = _tops;
    final (number: _, :first, :last) = _change;
    final end = last > 0 && last <= tops.length
        ? tops[tops.length - last]
        : null;
    final bottom = end == _lastTop ? end : null;
    if (_before case (:final image, :final place)) {
      context.canvas
        ..save()
        ..clipRect(
          Rect.fromLTRB(
            place.left,
            place.top,
            place.right,
            bottom ?? place.bottom,
          ).shift(offset),
        )
        ..drawImageRect(
          image,
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
          place.shift(offset),
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, rest)
            ..filterQuality = FilterQuality.low,
        )
        ..restore();
    }
    final from = first < tops.length ? tops[first] / size.height : 1.0;
    final to = (bottom ?? size.height) / size.height;
    if (from >= to) {
      _fading.layer = null;
      return _paintLines(context, offset);
    }
    // Only how opaque these are matters.
    const all = Color(0xFF000000);
    final now = Color.fromRGBO(0, 0, 0, 1 - rest);
    _fading.layer = (_fading.layer ?? ShaderMaskLayer())
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          if (from > 0) ...[all, all],
          now,
          now,
          if (to < 1) ...[all, all],
        ],
        stops: [
          if (from > 0) ...[0, from],
          from,
          to,
          if (to < 1) ...[to, 1],
        ],
      ).createShader(Offset.zero & size)
      ..maskRect = offset & size
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(_fading.layer!, _paintLines, offset);
  }

  /// The boxes are behind the code.
  void _paintLines(PaintingContext context, Offset offset) {
    var box = childAfter(_code);
    while (box != null) {
      final _LineParentData(offset: place) = box.parentData! as _LineParentData;
      context.paintChild(box, offset + place);
      box = childAfter(box);
    }
    context.paintChild(_code, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _code.hitTest(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) => visitor(_code);

  @override
  void dispose() {
    _forget();
    _fading.layer = null;
    super.dispose();
  }
}
