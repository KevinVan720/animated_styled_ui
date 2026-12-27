import 'dart:math' show max;

import 'package:animated_styled_ui/src/line.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A thin line between two things.
///
/// ```dart
/// const StyledSeparator(label: Text('or'))
/// ```
///
/// In a [Row], a vertical one is between things that are beside each other:
///
/// ```dart
/// const StyledSeparator(direction: Axis.vertical)
/// ```
///
/// It has no space around it. That can be the `spacing` of the [Column] or the
/// [Row] that it is in, or a [Style.margin]. A screen reader only reads the
/// [label].
class StyledSeparator extends StatelessWidget {
  /// Creates a line.
  const StyledSeparator({
    super.key,
    this.direction = Axis.horizontal,
    this.indent = 0,
    this.endIndent = 0,
    this.label,
    this.style,
  });

  /// Where the line goes.
  final Axis direction;

  /// How much space there is before the line starts.
  final double indent;

  /// How much space there is after its end.
  final double endIndent;

  /// What is in the middle of the line, such as a [Text] or an [Icon].
  final Widget? label;

  /// What it looks like, on top of [StyledThemeData.separator]. The
  /// [Style.color] is that of the line. The [Style.textStyle] and the
  /// [Style.padding] are those of the [label].
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final isVertical = direction == Axis.vertical;
    final line = ExcludeSemantics(
      child: Line(direction: direction, style: style),
    );
    final base = BaseLook.of(context);
    return Padding(
      padding: isVertical
          ? EdgeInsets.only(top: indent, bottom: endIndent)
          : EdgeInsetsDirectional.only(start: indent, end: endIndent),
      child: switch (label) {
        null => line,
        final label => LimitedBox(
          maxWidth: Place.fieldWidth,
          child: _LineAround(
            direction: direction,
            line: line,
            label: Part(
              look: lookOf(
                context,
                base: base,
                plain: Style(
                  padding: isVertical
                      ? const EdgeInsets.symmetric(vertical: 8)
                      : const EdgeInsets.symmetric(horizontal: 12),
                  textStyle: TextStyle(fontSize: 12.5, color: base.tint(0.7)),
                  motion: base.motion,
                ),
                part: (theme) =>
                    _labelStyle(Line.styleFor(direction, theme.separator)),
                own: _labelStyle(style),
              ),
              child: IconsLikeText(child: label),
            ),
          ),
        ),
      },
    );
  }

  /// The label is on the page. So the color of the line has nothing to do with
  /// that of the text.
  static Style? _labelStyle(Style? style) => style == null
      ? null
      : Style(
          padding: style.padding,
          textStyle: style.textStyle,
          motion: style.motion,
        );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<Axis>('direction', direction))
      ..add(DoubleProperty('indent', indent, defaultValue: 0.0))
      ..add(DoubleProperty('endIndent', endIndent, defaultValue: 0.0));
  }
}

/// A line at both sides of a label. If that is long, it gets several lines of
/// text.
class _LineAround extends MultiChildRenderObjectWidget {
  _LineAround({
    required this.direction,
    required Widget line,
    required Widget label,
  }) : super(children: [line, label, line]);

  final Axis direction;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLineAround(direction);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderLineAround).direction = direction;
  }
}

class _LineParentData extends ContainerBoxParentData<RenderBox> {}

typedef _Places = ({
  Size all,
  Offset line,
  Offset label,
  BoxConstraints spaceForLabel,
  Offset otherLine,
});

class _RenderLineAround extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _LineParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _LineParentData> {
  _RenderLineAround(this._direction);

  /// How long each part of the line can be at least.
  static const _least = 12.0;

  Axis _direction;
  set direction(Axis value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  bool get _isVertical => _direction == Axis.vertical;

  RenderBox get _line => firstChild!;
  RenderBox get _label => childAfter(_line)!;
  RenderBox get _otherLine => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _LineParentData) {
      child.parentData = _LineParentData();
    }
  }

  /// This is about a horizontal line. All of it is turned for a vertical one.
  _Places _place(BoxConstraints constraints, ChildLayouter layout) {
    final limits = _isVertical ? constraints.flipped : constraints;
    Size turned(Size size) => _isVertical ? size.flipped : size;
    BoxConstraints upTo(double width) {
      final space = BoxConstraints(
        maxWidth: max(0, width),
        maxHeight: limits.maxHeight,
      );
      return _isVertical ? space.flipped : space;
    }

    final spaceForLabel = upTo(limits.maxWidth - 2 * _least);
    final label = turned(layout(_label, spaceForLabel));
    final spaceForLine = upTo((limits.maxWidth - label.width) / 2);
    final line = turned(layout(_line, spaceForLine));
    final otherLine = turned(layout(_otherLine, spaceForLine));
    final width = line.width + label.width + otherLine.width;
    final all = limits.constrain(
      Size(width, max(label.height, max(line.height, otherLine.height))),
    );
    final start = (all.width - width) / 2;
    Offset at(double x, Size size) {
      final y = (all.height - size.height) / 2;
      return _isVertical ? Offset(y, x) : Offset(x, y);
    }

    return (
      all: turned(all),
      line: at(start, line),
      label: at(start + line.width, label),
      spaceForLabel: spaceForLabel,
      otherLine: at(start + line.width + label.width, otherLine),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild).all;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final places = _place(constraints, ChildLayoutHelper.dryLayoutChild);
    final text = _label.getDryBaseline(places.spaceForLabel, baseline);
    return text == null ? null : places.label.dy + text;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final text = _label.getDistanceToActualBaseline(baseline);
    return text == null
        ? null
        : (_label.parentData! as _LineParentData).offset.dy + text;
  }

  @override
  void performLayout() {
    final places = _place(constraints, ChildLayoutHelper.layoutChild);
    for (final (child, offset) in [
      (_line, places.line),
      (_label, places.label),
      (_otherLine, places.otherLine),
    ]) {
      (child.parentData! as _LineParentData).offset = offset;
    }
    size = places.all;
  }

  double _all(double Function(RenderBox child) of) =>
      of(_line) + of(_label) + of(_otherLine);

  double _largest(double Function(RenderBox child) of) =>
      max(of(_label), max(of(_line), of(_otherLine)));

  @override
  double computeMinIntrinsicWidth(double height) => _isVertical
      ? _largest((child) => child.getMinIntrinsicWidth(double.infinity))
      : _label.getMinIntrinsicWidth(double.infinity) + 2 * _least;

  @override
  double computeMaxIntrinsicWidth(double height) => _isVertical
      ? _largest((child) => child.getMaxIntrinsicWidth(double.infinity))
      : _all((child) => child.getMaxIntrinsicWidth(double.infinity)) +
            2 * _least;

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _isVertical
      ? _all((child) => child.getMaxIntrinsicHeight(width)) + 2 * _least
      : _largest(
          (child) => child.getMaxIntrinsicHeight(max(0, width - 2 * _least)),
        );

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
