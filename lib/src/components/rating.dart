import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A mark on a short scale, such as one to five stars.
///
/// ```dart
/// StyledRating(
///   value: stars,
///   onChanged: (stars) => setState(() => this.stars = stars),
/// )
/// ```
///
/// A finger or a mouse can also move over the marks, and the arrow keys go to
/// the next one. If it is [readOnly], it shows a score, also one in between.
///
/// With a [Style.shape], the marks can be anything else than stars:
///
/// ```dart
/// const Style(
///   shape: CircleBorder(),
///   selected: Style(color: Color(0xFF15803D)),
/// )
/// ```
///
/// For a label, a help or an error, put it in a `StyledField`.
class StyledRating extends StatelessWidget {
  /// Creates a rating.
  const StyledRating({
    super.key,
    required this.value,
    this.onChanged,
    this.max = 5,
    this.allowHalf = false,
    this.readOnly = false,
    this.style,
    this.markStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// How many marks are filled, from 0 to [max]. For the average of no ratings,
  /// `0 / 0`, there is none.
  final double value;

  /// Called with the new value. Without it, the rating is disabled, or it is
  /// [readOnly].
  final ValueChanged<double>? onChanged;

  /// How many marks there are.
  final int max;

  /// Whether somebody can also choose half a mark.
  final bool allowHalf;

  /// Whether it only shows a score. Then it isn't pale like something that is
  /// disabled.
  final bool readOnly;

  /// What the box around the marks looks like, on top of
  /// [StyledThemeData.rating].
  final Style? style;

  /// What each mark looks like, on top of [StyledThemeData.ratingMark]. What is
  /// filled is in the state [WidgetState.selected]. In between, a mark has both
  /// looks beside each other.
  final Style? markStyle;

  /// What a screen reader calls the rating. Without this, it says that it is
  /// one.
  final String? semanticLabel;

  /// Lets you give the rating the focus.
  final FocusNode? focusNode;

  /// Whether the rating has the focus at the start.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    Style boxLook(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: Style(
        shape: base.corners(0.5),
        motion: base.motion,
        focused: base.focusRing,
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.rating,
      own: style,
      states: states,
    );
    final inside = base.inside(boxLook(const {}));
    Style markLook(Set<WidgetState> states) => lookOf(
      context,
      base: inside,
      plain: Style(
        width: 24,
        height: 24,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        color: inside.tint(0),
        shape: const StarShapeBorder(
          corners: 5,
          insetFraction: 0.5,
          cornerRadius: 1.5,
          insetRadius: 1.5,
        ),
        side: BorderSide(
          color: states.contains(WidgetState.selected)
              ? inside.accent
              : inside.tint(0.5),
          width: 1.5,
        ),
        motion: inside.motion,
        selected: Style(color: inside.accent),
        error: Style(side: BorderSide(color: inside.error, width: 1.5)),
      ),
      part: (theme) => theme.ratingMark,
      own: markStyle,
      states: states,
      answersTo: answersToPress,
    );
    // The marks know how much of them is filled, and what they answer to.
    var shown = 0.0;
    var states = const <WidgetState>{};
    return Place(
      look: boxLook(const {}),
      child: RawRating(
        value: (known(value) ?? 0).clamp(0, max).toDouble(),
        onChanged: onChanged,
        itemCount: max,
        allowHalf: allowHalf,
        readOnly: readOnly,
        semanticLabel: semanticLabel,
        focusNode: focusNode,
        autofocus: autofocus,
        itemBuilder: (context, mark) {
          final isFirst = mark.index == 0, isLast = mark.index == max - 1;
          if (isFirst) (shown, states) = (0, const {});
          shown += mark.fill;
          states = {...states, ...mark.states};
          Widget half({required bool isFilled}) {
            final states = {...mark.states, if (isFilled) WidgetState.selected};
            return _Half(
              index: mark.index,
              isFilled: isFilled,
              child: Part(look: lookInside(markLook(states)), states: states),
            );
          }

          final look = markLook(const {});
          final space = (look.margin ?? EdgeInsets.zero).resolve(
            Directionality.of(context),
          );
          final isLtr = Directionality.of(context) == TextDirection.ltr;
          return Place(
            // There is only space between them.
            look: Style(
              margin: space.copyWith(
                left: (isLtr ? isFirst : isLast) ? 0 : null,
                right: (isLtr ? isLast : isFirst) ? 0 : null,
              ),
              motion: look.motion,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [half(isFilled: false), half(isFilled: true)],
            ),
          );
        },
        layoutBuilder: (context, marks) {
          final look = boxLook(states.difference(const {WidgetState.pressed}));
          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: readOnly ? 0 : base.target),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              heightFactor: 1,
              child: Part(
                look: lookInside(look),
                states: states,
                child: Gliding(
                  places: [shown],
                  motion: markLook(const {}).motion,
                  builder: (context, shown) => _Shown(
                    shown,
                    // Where there is too little space, all of them get smaller.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: marks,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// How many marks are filled at each moment.
class _Shown extends InheritedWidget {
  const _Shown(this.count, {required super.child});

  final Glide count;

  @override
  bool updateShouldNotify(_Shown oldWidget) => count != oldWidget.count;
}

/// The part of a mark that is filled, or the rest of it.
class _Half extends StatelessWidget {
  const _Half({
    required this.index,
    required this.isFilled,
    required this.child,
  });

  final int index;
  final bool isFilled;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: _Cut(
      context.dependOnInheritedWidgetOfExactType<_Shown>()!.count,
      index: index,
      isFilled: isFilled,
      isAtLeft: isFilled == (Directionality.of(context) == TextDirection.ltr),
    ),
    child: child,
  );
}

class _Cut extends CustomClipper<Rect> {
  _Cut(
    this.count, {
    required this.index,
    required this.isFilled,
    required this.isAtLeft,
  }) : super(reclip: count);

  final Glide count;
  final int index;
  final bool isFilled, isAtLeft;

  /// Only the side in the middle is cut. So a mark can have a shadow.
  static const _far = 1000.0;

  @override
  Rect getClip(Size size) {
    final filled = (count.values.first - index).clamp(0.0, 1.0);
    final part = isFilled ? filled : 1 - filled;
    if (part == 0) return Rect.zero;
    final all = (Offset.zero & size).inflate(_far);
    if (part == 1) return all;
    return isAtLeft
        ? Rect.fromLTRB(all.left, all.top, size.width * part, all.bottom)
        : Rect.fromLTRB(
            size.width * (1 - part),
            all.top,
            all.right,
            all.bottom,
          );
  }

  /// The number may have changed without telling it.
  @override
  bool shouldReclip(_Cut oldClipper) => true;
}
