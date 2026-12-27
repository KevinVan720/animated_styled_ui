import 'dart:math' show max;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// The title of a dialog or a sheet, which stays above everything that scrolls.
class SurfaceHeader extends StatelessWidget {
  /// Creates a header.
  const SurfaceHeader({
    super.key,
    required this.title,
    this.button,
    required this.padding,
    required this.motion,
  });

  /// The title, such as a [SurfaceTitle].
  final Widget title;

  /// What closes all of it, in the corner.
  final Widget? button;

  /// How much space there is around the texts of the dialog or the sheet, and
  /// between the title and what scrolls.
  final EdgeInsets padding;

  /// How it moves if that changes.
  final StyleMotion? motion;

  @override
  Widget build(BuildContext context) {
    var padding = this.padding;
    if (button != null) {
      // The cross in the button is as far from the edges as the texts are.
      final more = (_target(context) - 20) / 2;
      final isMirrored = Directionality.of(context) == TextDirection.rtl;
      padding = padding.copyWith(
        left: isMirrored ? max(0, padding.left - more) : null,
        top: max(0, padding.top - more),
        right: isMirrored ? null : max(0, padding.right - more),
      );
    }
    return SafeArea(
      bottom: false,
      child: MovingBox(
        style: Style(padding: padding, motion: motion),
        child: switch (button) {
          null => title,
          final button => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: _target(context)),
                  child: Center(
                    heightFactor: 1,
                    child: SizedBox(width: double.infinity, child: title),
                  ),
                ),
              ),
              button,
            ],
          ),
        },
      ),
    );
  }

  static double _target(BuildContext context) => BaseLook.of(context).target;
}

/// The title of something in front of the page. A screen reader says it when
/// that opens, if it has no other name.
class SurfaceTitle extends StatelessWidget {
  /// Creates a title.
  const SurfaceTitle(this.title, {super.key, required this.style, this.gap});

  /// The text.
  final String title;

  /// Its own style, on top of [StyledThemeData.dialogTitle].
  final Style? style;

  /// How much space is below it, if no style says that.
  final double? gap;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return Semantics(
      header: true,
      headingLevel: usualHeadingLevel,
      namesRoute: true,
      child: Part(
        look: lookOf(
          context,
          base: base,
          plain: Style(
            margin: switch (gap) {
              final gap? => EdgeInsets.only(bottom: gap),
              null => null,
            },
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
            motion: base.motion,
          ),
          kind: (theme) => theme.titles,
          part: (theme) => theme.dialogTitle,
          own: style,
        ),
        child: Text(title),
      ),
    );
  }
}
