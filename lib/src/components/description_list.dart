import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Names with what belongs to them, such as the facts about an order.
///
/// ```dart
/// StyledDescriptionList(
///   items: const [
///     StyledDescription(term: 'Room', description: Text('Hall')),
///     StyledDescription(term: 'Day', description: Text('Monday')),
///   ],
/// )
/// ```
///
/// On a small screen or with large letters, each description is below its name
/// instead of beside it. A screen reader reads both together.
///
/// An item that is new opens, and one that is gone closes. If the name of one
/// can change while the list is shown, give it a [StyledDescription.key].
class StyledDescriptionList extends StatelessWidget {
  /// Creates a list of facts.
  const StyledDescriptionList({
    super.key,
    this.direction,
    this.termStyle,
    this.descriptionStyle,
    required this.items,
  });

  /// Whether each description is beside its name, or below it with
  /// [Axis.vertical]. With null, this depends on the space.
  final Axis? direction;

  /// What the names look like, on top of [StyledThemeData.descriptionTerm].
  final Style? termStyle;

  /// What the descriptions look like, on top of
  /// [StyledThemeData.description].
  final Style? descriptionStyle;

  /// What there is to say.
  final List<StyledDescription> items;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final term = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(color: base.tint(0.7)),
        motion: base.motion,
      ),
      part: (theme) => theme.descriptionTerm,
      own: termStyle,
    );
    final description = lookOf(
      context,
      base: base,
      plain: Style(motion: base.motion),
      part: (theme) => theme.description,
      own: descriptionStyle,
    );
    // The same name twice is still another item.
    final times = <Object, int>{};
    return LimitedBox(
      maxWidth: Place.fieldWidth,
      child: ComeAndGo(
        children: [
          for (final (index, item) in items.indexed)
            Semantics(
              key: PartKey((
                item.key ?? item.term,
                times.update(
                  item.key ?? item.term,
                  (times) => times + 1,
                  ifAbsent: () => 0,
                ),
              )),
              container: true,
              child: MovingBox(
                style: Style(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : 12),
                  motion: slideIn(context, base.slowMotion),
                ),
                child: _Pair(
                  direction: direction,
                  textScale: MediaQuery.textScalerOf(context).scale(14) / 14,
                  textDirection: Directionality.of(context),
                  term: Part(look: term, child: Text(item.term)),
                  description: Part(
                    look: description,
                    ground: base.inside(description).page,
                    child: item.description,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<Axis>('direction', direction, defaultValue: null))
      ..add(IterableProperty<StyledDescription>('items', items));
  }
}

/// One of the facts in a [StyledDescriptionList].
@immutable
class StyledDescription with Diagnosticable {
  /// Creates a name with its description.
  const StyledDescription({
    this.key,
    required this.term,
    required this.description,
  });

  /// Says that this is still the same item with another [term], such as one with
  /// a number in it. Then the [description] keeps its state.
  final Key? key;

  /// The name.
  final String term;

  /// What belongs to it, such as a [Text] or a link. On a touch screen, there
  /// is more space around a link, so that a finger doesn't miss it.
  final Widget description;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty('term', term));
  }
}

/// A name with its description beside it, or below. That only depends on the
/// width, so all of them in a list are the same.
///
/// `RawBesideOrUnder` of ui_core decides that for each of them on its own, by
/// its words. Then the descriptions wouldn't all start at the same place.
class _Pair extends MultiChildRenderObjectWidget {
  _Pair({
    required this.direction,
    required this.textScale,
    required this.textDirection,
    required Widget term,
    required Widget description,
  }) : super(children: [term, description]);

  final Axis? direction;
  final double textScale;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPair(direction, textScale, textDirection);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderPair)
      ..direction = direction
      ..textScale = textScale
      ..textDirection = textDirection;
  }
}

class _PairParentData extends ContainerBoxParentData<RenderBox> {}

typedef _Places = ({
  Size all,
  Offset term,
  BoxConstraints spaceForTerm,
  Offset description,
});

class _RenderPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PairParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PairParentData> {
  _RenderPair(this._direction, this._textScale, this._textDirection);

  Axis? _direction;
  set direction(Axis? value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  double _textScale;
  set textScale(double value) {
    if (value == _textScale) return;
    _textScale = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  static const _gapBeside = 16.0, _gapAbove = 2.0;

  RenderBox get _term => firstChild!;
  RenderBox get _description => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _PairParentData) {
      child.parentData = _PairParentData();
    }
  }

  bool _isBeside(double width) => switch (_direction) {
    Axis.horizontal => true,
    Axis.vertical => false,
    null => width >= 300 * _textScale,
  };

  /// How wide all of the names are.
  double _widthOfTerms(double width) => min(width * 0.36, 160 * _textScale);

  _Places _place(
    BoxConstraints constraints,
    ChildLayouter layout,
    ChildBaselineGetter baselineOf,
  ) {
    final width = constraints.maxWidth;
    final isMirrored = _textDirection == TextDirection.rtl;
    if (!_isBeside(width)) {
      final space = BoxConstraints(maxWidth: width);
      final term = layout(_term, space);
      final description = layout(_description, space);
      double start(Size size) => isMirrored ? width - size.width : 0;
      final top = term.height + _gapAbove;
      return (
        all: constraints.constrain(Size(width, top + description.height)),
        term: Offset(start(term), 0),
        spaceForTerm: space,
        description: Offset(start(description), top),
      );
    }
    final widthOfTerms = _widthOfTerms(width);
    final start = widthOfTerms + _gapBeside;
    final spaceForTerm = BoxConstraints(maxWidth: widthOfTerms);
    final space = BoxConstraints(maxWidth: max(0, width - start));
    final term = layout(_term, spaceForTerm);
    final description = layout(_description, space);
    // The first lines of both have to be at the same height.
    const letters = TextBaseline.alphabetic;
    final line = baselineOf(_term, spaceForTerm, letters) ?? 0;
    final other = baselineOf(_description, space, letters) ?? line;
    final top = max(line, other);
    final height = max(
      top - line + term.height,
      top - other + description.height,
    );
    return (
      all: constraints.constrain(Size(width, height)),
      term: Offset(isMirrored ? width - term.width : 0, top - line),
      spaceForTerm: spaceForTerm,
      description: Offset(
        isMirrored ? width - start - description.width : start,
        top - other,
      ),
    );
  }

  _Places _dry(BoxConstraints constraints) => _place(
    constraints,
    ChildLayoutHelper.dryLayoutChild,
    ChildLayoutHelper.getDryBaseline,
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) => _dry(constraints).all;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final places = _dry(constraints);
    final line = _term.getDryBaseline(places.spaceForTerm, baseline);
    return line == null ? null : places.term.dy + line;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = _term.getDistanceToActualBaseline(baseline);
    return line == null
        ? null
        : (_term.parentData! as _PairParentData).offset.dy + line;
  }

  @override
  void performLayout() {
    final places = _place(
      constraints,
      ChildLayoutHelper.layoutChild,
      ChildLayoutHelper.getBaseline,
    );
    (_term.parentData! as _PairParentData).offset = places.term;
    (_description.parentData! as _PairParentData).offset = places.description;
    size = places.all;
  }

  @override
  double computeMinIntrinsicWidth(double height) => max(
    _term.getMinIntrinsicWidth(double.infinity),
    _description.getMinIntrinsicWidth(double.infinity),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _term.getMaxIntrinsicWidth(double.infinity) +
      _gapBeside +
      _description.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _dry(BoxConstraints(maxWidth: width)).all.height;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
