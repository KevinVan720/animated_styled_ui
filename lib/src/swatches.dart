import 'dart:math' show max;
import 'dart:ui' show ColorSpace;

import 'package:animated_styled_ui/src/color_box.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// How people write a [color], such as #2563EB. If it is translucent, there are
/// two more digits.
String hexOf(Color color) {
  final number = color.withValues(colorSpace: ColorSpace.sRGB).toARGB32();
  final digits = number.toRadixString(16).padLeft(8, '0');
  final opacity = digits.substring(0, 2);
  return '#${digits.substring(2)}${opacity == 'ff' ? '' : opacity}'
      .toUpperCase();
}

/// Some colors to choose with a tap, in as many rows as they need.
class Swatches extends StatelessWidget {
  /// Creates a box for each of the [colors].
  const Swatches({
    super.key,
    required this.colors,
    required this.value,
    required this.onChosen,
    this.style,
  });

  /// The colors. If one is there twice, it still has only one box.
  final List<Color> colors;

  /// The chosen color, which doesn't have to be one of them.
  final Color value;

  /// Called with one of them. Without it, they are disabled.
  final ValueChanged<Color>? onChosen;

  /// What each box looks like, on top of [StyledThemeData.colorSwatch].
  final Style? style;

  static const _size = 32.0;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final states = {if (onChosen == null) WidgetState.disabled};
    return _NoWidth(
      child: ComeAndGo(
        direction: Axis.horizontal,
        builder: (context, children) => Wrap(children: children),
        children: [
          for (final MapEntry(key: hex, value: color) in {
            for (final color in colors)
              hexOf(color): color.withValues(colorSpace: ColorSpace.sRGB),
          }.entries)
            Place(
              key: PartKey(hex),
              look: _lookOf(context, base, color, states),
              child: _box(context, base, color),
            ),
        ],
      ),
    );
  }

  Widget _box(BuildContext context, BaseLook base, Color color) {
    final isSelected = hexOf(color) == hexOf(value);
    return RawTapTargetPadding(
      // The first one starts where everything above it does.
      alignment: AlignmentDirectional.centerStart,
      child: RawButton(
        onPressed: onChosen == null ? null : () => onChosen!(color),
        selected: isSelected,
        semanticSelected: isSelected,
        semanticLabel: hexOf(color),
        excludeSemantics: true,
        builder: (context, states, child) {
          final look = lookInside(_lookOf(context, base, color, states));
          return Filled(
            look: look,
            states: states,
            painter: OneColor(color, look.painter),
            child: child,
          );
        },
        child: IconsLikeText(
          canGrow: false,
          child: MovingBox(
            hidden: !isSelected,
            style: Style(
              motion: motionIn(context, base.popMotion),
              hidden: closedLookIn(context, const Style(scale: 0, opacity: 0)),
            ),
            child: const StyledGlyph(RawGlyph.check),
          ),
        ),
      ),
    );
  }

  Style _lookOf(
    BuildContext context,
    BaseLook base,
    Color color,
    Set<WidgetState> states,
  ) {
    final onColor = base.inside(Style(color: color));
    // For a finger, there is already enough of it.
    final space = max(0.0, 40 - max(base.target, _size)) / 2;
    return lookOf(
      context,
      base: onColor,
      plain: Style(
        width: _size,
        height: _size,
        margin: EdgeInsetsDirectional.fromSTEB(0, space, 2 * space, space),
        shape: base.corners(0.75),
        side: BorderSide(
          color: base.readable(BaseLook.blend(color, base.page), contrast: 3),
        ),
        textStyle: TextStyle(color: onColor.ink, fontSize: 14),
        motion: base.motion,
        focused: base.focusRing,
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.colorSwatch,
      own: style,
      states: states,
      answersTo: answersToPress,
    );
  }
}

/// Doesn't make anything wider that is only as wide as it has to be. Otherwise,
/// that would have space for all colors in one row.
class _NoWidth extends SingleChildRenderObjectWidget {
  const _NoWidth({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderNoWidth();
}

class _RenderNoWidth extends RenderProxyBox {
  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}
