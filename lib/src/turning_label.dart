import 'dart:math' show max, min;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/with_mark.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What a column finds out about its width while it gets its size.
class ColumnWidth {
  /// How much wider it is than it would be with each label below its icon.
  double spare = 0;

  /// How much wider it will be when all of the labels are beside their icons.
  double missing = 0;

  /// Whether what is in it can't say how wide it is, for example because it is
  /// still on its way there.
  bool isGiven = false;
}

/// An icon with a label that is below it or beside it, and maybe with a badge
/// on the icon or at the end of the row. If that changes, all of them move to
/// their new places.
///
/// Both are for a column that says how wide it is while the labels are beside
/// the icons. So this only ever asks for the width that it needs below each
/// other. Otherwise, the column would jump to another width when they start to
/// move.
class TurningLabel extends StatelessWidget {
  /// Creates an icon with a label.
  const TurningLabel({
    super.key,
    required this.isBeside,
    required this.column,
    required this.alignment,
    required this.motion,
    required this.icon,
    required this.label,
    this.badge,
  });

  /// Whether the [label] is beside the [icon], and not below it.
  final bool isBeside;

  /// What this is in. Only labels beside the icons need all of its width.
  final ColumnWidth column;

  /// Where both are if there is more space beside them. Below each other, they
  /// are in the middle of what is there without its spare width.
  final AlignmentGeometry alignment;

  /// How they move.
  final StyleMotion motion;

  /// The icon.
  final Widget icon;

  /// The name of what the icon means.
  final String label;

  /// What is new there, such as a number.
  final Widget? badge;

  /// How large an icon is with a label below it, and how much the letters of
  /// that can grow. There is little space for them.
  static const _iconSize = 24.0, _mostScale = 1.3;

  /// How wide something with this [look] is that has a [label] below its icon,
  /// when nothing moves any more.
  static double widthBelow(BuildContext context, String label, Style look) {
    final scaler = MediaQuery.textScalerOf(context);
    final text = textExtentOf(
      context,
      label,
      look,
      scaler: scaler.clamp(maxScaleFactor: _mostScale),
    )!;
    final content = Size(max(_iconSize, text.size.width), text.size.height);
    return tapExtentOf(
      context,
      (size: content, baseline: 0),
      look,
      target: 0,
    ).size.width;
  }

  @override
  Widget build(BuildContext context) => Gliding(
    places: [isBeside ? 1 : 0],
    motion: motion,
    builder: (context, turn) => ListenableBuilder(
      listenable: turn,
      builder: (context, _) {
        final beside = clampDouble(turn.values.first, 0, 1);
        final letters = lettersOf(context).fontSize ?? 14;
        final scale = MediaQuery.textScalerOf(context).scale(letters) / letters;
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: beside == 1
              ? double.infinity
              : lerpDouble(_mostScale, max(_mostScale, scale), beside)!,
          child: IconTheme.merge(
            data: IconThemeData(
              size: lerpDouble(
                _iconSize,
                (letters * 1.3).roundToDouble(),
                beside,
              ),
            ),
            child: ComeAndGo(
              direction: Axis.horizontal,
              makesSpace: isBeside,
              motion: motion,
              builder: (context, badge) => _IconAndLabel(
                beside: beside,
                column: column,
                alignment: alignment.resolve(Directionality.of(context)),
                children: [
                  icon,
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ...badge,
                ],
              ),
              children: [
                if (badge case final badge?)
                  KeyedSubtree(key: const PartKey('badge'), child: badge),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _IconAndLabel extends MultiChildRenderObjectWidget {
  const _IconAndLabel({
    required this.beside,
    required this.column,
    required this.alignment,
    required super.children,
  });

  final double beside;
  final ColumnWidth column;
  final Alignment alignment;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderIconAndLabel(
    beside,
    column,
    alignment,
    Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderIconAndLabel)
      ..beside = beside
      ..column = column
      ..alignment = alignment
      ..direction = Directionality.of(context);
  }
}

class _ParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderIconAndLabel extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ParentData> {
  _RenderIconAndLabel(
    this._beside,
    this.column,
    this._alignment,
    this._direction,
  );

  /// The space between both.
  static const _gapBelow = 2.0, _gapBeside = 8.0;

  double _beside;
  set beside(double value) {
    if (value == _beside) return;
    _beside = value;
    markNeedsLayout();
  }

  /// If this changes, the width does, too.
  ColumnWidth column;

  Alignment _alignment;
  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _icon => firstChild!;
  RenderBox get _label => childAfter(_icon)!;
  RenderBox? get _badge => childAfter(_label);

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _ParentData) child.parentData = _ParentData();
  }

  /// Something that is on its way from one of these to the other.
  double _on(double below, double beside) =>
      lerpDouble(below, beside, _beside)!;

  double _heightOf(Size icon, Size label, Size badge) => _on(
    icon.height + _gapBelow + label.height,
    max(max(icon.height, label.height), badge.height),
  );

  /// How wide the label can be.
  double _spaceFor(double width, Size icon, Size badge) =>
      max(0, _on(width, width - icon.width - _gapBeside - _endFor(badge)));

  /// How much of the row its badge needs. Without anything in it, a badge isn't
  /// wide.
  static double _endFor(Size badge) =>
      badge.width + min(_gapBeside, badge.width);

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _icon.getMinIntrinsicWidth(double.infinity),
    _label.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) => max(
    _icon.getMaxIntrinsicWidth(double.infinity),
    _label.getMaxIntrinsicWidth(double.infinity),
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  ({Size icon, Size label, Size badge, Size all}) _layout(
    BoxConstraints limits,
    ChildLayouter layout,
  ) {
    final most = BoxConstraints(maxWidth: limits.maxWidth);
    final icon = layout(_icon, most);
    final badge = switch (_badge) {
      final badge? => layout(badge, most),
      null => Size.zero,
    };
    final label = layout(
      _label,
      BoxConstraints(maxWidth: _spaceFor(limits.maxWidth, icon, badge)),
    );
    final size = Size(
      limits.hasBoundedWidth ? limits.maxWidth : max(icon.width, label.width),
      _heightOf(icon, label, badge),
    );
    return (
      icon: icon,
      label: label,
      badge: badge,
      all: limits.constrain(size),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, ChildLayoutHelper.dryLayoutChild).all;

  /// The places of the icon, the label and the badge.
  (Offset, Offset, Offset) _places(
    ({Size icon, Size label, Size badge, Size all}) sizes,
  ) {
    final (:icon, :label, :badge, :all) = sizes;
    // To the side, they move sooner. So the label is never in front of the
    // icon.
    final rest = 1 - _beside, aside = 1 - rest * rest * rest;
    // Seen from where a text starts.
    final x = _direction == TextDirection.rtl ? -_alignment.x : _alignment.x;
    final width = icon.width + _gapBeside + label.width;
    final start = max(0.0, all.width - _endFor(badge) - width) * (x + 1) / 2;
    final middle = (all.width - column.spare) / 2;
    final top = (all.height - _heightOf(icon, label, badge)) / 2;
    final line = max(max(icon.height, label.height), badge.height);
    Offset at(Size size, Offset below, Offset beside) {
      final left = lerpDouble(below.dx, beside.dx, aside)!;
      return Offset(
        _direction == TextDirection.rtl ? all.width - left - size.width : left,
        top + _on(below.dy, beside.dy),
      );
    }

    return (
      at(
        icon,
        Offset(middle - icon.width / 2, 0),
        Offset(start, (line - icon.height) / 2),
      ),
      at(
        label,
        Offset(middle - label.width / 2, icon.height + _gapBelow),
        Offset(start + icon.width + _gapBeside, (line - label.height) / 2),
      ),
      at(
        badge,
        Offset(middle - icon.width / 2, 0) +
            WithMark.placeOf(badge, on: icon, corner: Alignment.topRight),
        Offset(all.width - badge.width, (line - badge.height) / 2),
      ),
    );
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final sizes = _layout(constraints, ChildLayoutHelper.dryLayoutChild);
    final space = _spaceFor(constraints.maxWidth, sizes.icon, sizes.badge);
    final line = _label.getDryBaseline(
      BoxConstraints(maxWidth: space),
      baseline,
    );
    return line == null ? null : line + _places(sizes).$2.dy;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = _label.getDistanceToActualBaseline(baseline);
    final place = (_label.parentData! as _ParentData).offset;
    return line == null ? null : line + place.dy;
  }

  @override
  void performLayout() {
    final sizes = _layout(constraints, ChildLayoutHelper.layoutChild);
    size = sizes.all;
    final (iconPlace, labelPlace, badgePlace) = _places(sizes);
    (_icon.parentData! as _ParentData).offset = iconPlace;
    (_label.parentData! as _ParentData).offset = labelPlace;
    (_badge?.parentData as _ParentData?)?.offset = badgePlace;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
