import 'dart:math' show max;

import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// The box of a field, with what is filled in, and what is beside that.
class FieldBox extends StatelessWidget {
  /// Creates the box of a field.
  const FieldBox({
    super.key,
    required this.look,
    this.states = const {},
    this.leading,
    this.trailing,
    this.isOneLine = true,
    this.isPadded = true,
    this.opener,
    required this.child,
  });

  /// What it looks like. This has to come from `lookOf`, and the margin has to
  /// be around the whole field.
  final Style look;

  /// The states of the field.
  final Set<WidgetState> states;

  /// What is at the start and at the end. Small buttons belong into some
  /// [InnerButtons].
  final Widget? leading, trailing;

  /// Whether the box is only as high as one line. Then what is beside that is
  /// in the middle.
  final bool isOneLine;

  /// Whether the box has its padding around the [child]. If not, the [child]
  /// reaches from the edge of the box to the [trailing] buttons, so that all of
  /// that can react to a tap. Then it needs a [FieldPadding] in it.
  final bool isPadded;

  /// What can turn into something else, if this is the box of that.
  final Opener? opener;

  /// What is filled in.
  final Widget child;

  /// The space around what is in a box with this [look]. With some small
  /// buttons at the end, it is smaller there, so that their icons are at the
  /// same place as an icon without a button.
  static EdgeInsetsDirectional paddingIn(
    BuildContext context,
    Style look, {
    required Widget? trailing,
  }) {
    final padding = _paddingIn(context, look);
    if (trailing is! InnerButtons) return padding;
    return padding.copyWith(
      end: max(2, padding.end - InnerButton.extentIn(context).space),
    );
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsetsDirectional(:start, :top, :end, :bottom) = paddingIn(
      context,
      look,
      trailing: trailing,
    );
    return Part(
      // What is beside a single line can be as high as the box. So the space
      // above and below is only around the text.
      look: lookInside(look, isWide: true).merge(
        Style(
          padding: EdgeInsetsDirectional.fromSTEB(
            isPadded ? start : 0,
            isOneLine ? 0 : top,
            max(2, end),
            isOneLine ? 0 : bottom,
          ),
        ),
      ),
      states: states,
      ground: BaseLook.of(context).inside(look).page,
      opener: opener,
      child: IconsLikeText(
        child: Row(
          crossAxisAlignment: isOneLine
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          spacing: isPadded ? _gap : 0,
          children: [
            ?_beside(leading),
            Expanded(
              child: isPadded
                  ? LazyContainer(
                      style: Style(
                        padding: isOneLine
                            ? EdgeInsets.only(top: top, bottom: bottom)
                            : EdgeInsets.zero,
                        motion: look.motion,
                      ),
                      child: child,
                    )
                  : child,
            ),
            ?_beside(trailing),
          ],
        ),
      ),
    );
  }

  /// If it does something, a screen reader takes it for another control, so the
  /// field keeps its name.
  static Widget? _beside(Widget? child) =>
      child == null ? null : Semantics(container: true, child: child);
}

/// The space between what is filled in and its [FieldBox], if that has none
/// itself. At the end, it is that to the buttons.
class FieldPadding extends StatelessWidget {
  /// Creates the space around a [child].
  const FieldPadding({
    super.key,
    required this.look,
    required this.states,
    required this.child,
  });

  /// The look and the states of the box.
  final Style look;

  /// The states of the field.
  final Set<WidgetState> states;

  /// What is filled in.
  final Widget child;

  @override
  Widget build(BuildContext context) => MovingBox(
    states: states,
    // It is as high as the box, so that there is no gap between their edges.
    style: Style(
      height: look.height,
      minHeight: look.minHeight,
      padding: _paddingIn(context, look).copyWith(end: _gap),
      motion: look.motion,
    ),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: child,
    ),
  );
}

/// The space between what is filled in and what is beside it.
const _gap = 8.0;

EdgeInsetsDirectional _paddingIn(BuildContext context, Style look) {
  final EdgeInsets(:left, :top, :right, :bottom) = paddingOf(context, look);
  return switch (Directionality.of(context)) {
    TextDirection.ltr => .fromSTEB(left, top, right, bottom),
    TextDirection.rtl => .fromSTEB(right, top, left, bottom),
  };
}
