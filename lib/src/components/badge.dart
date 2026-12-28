import 'dart:math' show max, sqrt1_2;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/in_text.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/room.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawWidgetsLocalizations;

/// A number or a dot that says that there is something new.
///
/// ```dart
/// StyledBadge(
///   count: messages.length,
///   semanticLabel: '${messages.length} new messages',
///   child: const Icon(Icons.mail),
/// )
/// ```
///
/// It is at the corner of its [child]. Without one, it is just there, for
/// example at the end of a row in a list.
class StyledBadge extends StatefulWidget {
  /// Creates a number, or a dot if there is no [count].
  const StyledBadge({
    super.key,
    this.count,
    this.max = 99,
    this.tone = StyledTone.error,
    this.semanticLabel,
    this.style,
    this.child,
  }) : assert(count == null || count >= 0);

  /// How many there are. Without this, it is only a dot.
  ///
  /// With 0, there is nothing to see. So `isOnline ? null : 0` is a dot that
  /// comes and goes.
  final int? count;

  /// The largest number that it shows. For more than that, it is "99+".
  final int max;

  /// What it means. This gives it its color.
  final StyledTone tone;

  /// What a screen reader says for it. Otherwise, it says the number, and
  /// nothing for a dot.
  ///
  /// A button with a name of its own only says that. So a badge in there needs
  /// a place in the name of the button, such as "Mail, 3 new messages".
  final String? semanticLabel;

  /// What it looks like, on top of [StyledThemeData.badge].
  ///
  /// Its [Style.selfAlignment] says at which corner of the [child] it is, and
  /// its [Style.offset] moves it away from there.
  final Style? style;

  /// What it is about, such as an icon or an avatar.
  final Widget? child;

  @override
  State<StyledBadge> createState() => _StyledBadgeState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('count', count, ifNull: 'dot'))
      ..add(IntProperty('max', max, defaultValue: 99))
      ..add(EnumProperty<StyledTone>('tone', tone))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _StyledBadgeState extends State<StyledBadge> {
  /// What there is to see, also while that goes away.
  late int? _count = widget.count;
  late bool _isThere = widget.count != 0;

  /// Whether it has only come later. Then everybody can see how.
  bool _isNew = false;

  @override
  void didUpdateWidget(StyledBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count == 0) return;
    _count = widget.count;
    if (_isThere) return;
    _isThere = _isNew = true;
  }

  /// The look of a number.
  Style _numberLook(BaseLook base, Color fill) {
    final isNeutral = widget.tone == StyledTone.neutral;
    return Style(
      minWidth: 18,
      minHeight: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      shape: const StadiumBorder(),
      textStyle: TextStyle(
        color: isNeutral ? base.ink : base.textOn(fill, BaseLook.white),
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  /// The look of a dot. Its sizes don't come from a theme, because those are
  /// for numbers.
  static const _dotLook = Style(
    width: 8,
    height: 8,
    minWidth: 0,
    minHeight: 0,
    padding: EdgeInsets.zero,
  );

  @override
  Widget build(BuildContext context) => GrowsWithText(builder: _build);

  Widget _build(BuildContext context) {
    final StyledBadge(:tone, :style, :child) = widget;
    final isGoing = widget.count == 0;
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final count = _count, isDot = count == null;
    final fill = tone == StyledTone.neutral
        ? BaseLook.blend(base.tint(0.12), base.page)
        : base.toneColor(tone);
    var look = lookOf(
      context,
      base: base,
      plain: Style(
        color: fill,
        // So it can be told apart from what is behind it.
        side: child == null
            ? null
            : BorderSide(
                color: base.page,
                width: 2,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
        motion: base.motion,
        hidden: Style(opacity: 0, scale: child == null ? 0 : 0.5),
      ).merge(_numberLook(base, fill)),
      part: (theme) => theme.badge,
      own: style,
      always: isDot ? _dotLook.merge(style ?? const Style()) : null,
    );
    // An icon or an avatar doesn't grow with the letters, so a large number
    // would hide it.
    final scaler = child == null
        ? MediaQuery.textScalerOf(context)
        : MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    if (!isDot) look = _round(look, scaler);

    final text = switch (count) {
      null => null,
      final count when count > widget.max =>
        '${words.formatDecimal(widget.max)}+',
      final count => words.formatDecimal(count),
    };
    final mark = !_isThere
        ? null
        : Semantics(
            label: isGoing ? null : widget.semanticLabel ?? text,
            child: ExcludeSemantics(
              child: MovingBox(
                style: child == null ? look : _atCorner(look),
                startsHidden: _isNew,
                hidden: isGoing,
                onEnd: isGoing ? () => setState(() => _isThere = false) : null,
                child: Hug(
                  child: Changing(
                    value: text,
                    order: count,
                    motion: look.motion,
                    child: text == null
                        ? const SizedBox.shrink()
                        : Text(text, maxLines: 1, textScaler: scaler),
                  ),
                ),
              ),
            ),
          );
    if (child == null) {
      return Room(isOpen: !isGoing, motion: look.motion, child: mark);
    }
    final corner = (look.selfAlignment ?? AlignmentDirectional.topEnd).resolve(
      Directionality.of(context),
    );
    return Gliding(
      places: [corner.x, corner.y],
      motion: look.motion,
      builder: (context, corner) =>
          _Corner(corner: corner, children: [child, ?mark]),
    );
  }

  /// A single number is in a circle, also if the letters are larger.
  Style _round(Style look, TextScaler scaler) {
    final Style(:minWidth, :minHeight, :textStyle) = look;
    final line =
        scaler.scale(textStyle?.fontSize ?? 11) * (textStyle?.height ?? 1.2);
    final height = max(
      minHeight ?? 0,
      line + paddingOf(context, look).vertical,
    );
    return look.merge(Style(minWidth: max(minWidth ?? 0, height)));
  }

  /// The [_Corner] puts it into its place.
  Style _atCorner(Style look) =>
      lookInside(look).merge(Style(margin: look.margin));
}

/// Puts a mark at the corner of something else, without taking any space.
class _Corner extends MultiChildRenderObjectWidget {
  const _Corner({required this.corner, required super.children});

  /// Which corner that is, as the two numbers of an [Alignment].
  final Glide corner;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCorner(corner);

  /// The corner is always the same one, but it may have changed without telling
  /// it.
  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      renderObject.markNeedsLayout();
}

class _CornerParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderCorner extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CornerParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _CornerParentData> {
  _RenderCorner(this._corner);

  final Glide _corner;

  RenderBox get _child => firstChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _CornerParentData) {
      child.parentData = _CornerParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _corner.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _corner.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _child.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _child.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _child.getMinIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _child.getMaxIntrinsicHeight(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _child.getDryLayout(constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _child.getDryBaseline(constraints, baseline);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _child.getDistanceToActualBaseline(baseline);

  @override
  void performLayout() {
    _child.layout(constraints, parentUsesSize: true);
    size = _child.size;
    final mark = childAfter(_child);
    if (mark == null) return;
    mark.layout(const BoxConstraints(), parentUsesSize: true);
    (mark.parentData! as _CornerParentData).offset = _placeOf(mark.size);
  }

  /// The middle of a dot is on the edge of a round child. A longer mark starts
  /// at the same place, and grows away from the child.
  Offset _placeOf(Size mark) {
    final [x, y] = _corner.values;
    final corner = Alignment(x, y);
    final inset = size.shortestSide / 2 * (1 - sqrt1_2);
    final end = mark.shortestSide / 2;
    return corner.withinRect((Offset.zero & size).deflate(inset)) -
        corner.withinRect(Offset.zero & mark) +
        Offset(x * (mark.width - end), y * (mark.height - end));
  }

  /// A tap on the mark is one on what it belongs to.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _child.hitTest(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
