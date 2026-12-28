import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/follows.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/seen.dart';
import 'package:animated_styled_ui/src/sound_painter.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The bars of a voice message, which show how loud it is, and how much of it
/// somebody has heard.
///
/// ```dart
/// StyledSoundBars(
///   levels: message.levels,
///   position: player.position,
///   duration: message.duration,
///   onSeek: player.seek,
/// )
/// ```
///
/// It doesn't play or record anything. It is as wide as it can be, and has as
/// many bars as fit in there. Each of them can have any [Style.shape], and
/// everything else that a box has. What has been heard is in the state
/// [WidgetState.selected]:
///
/// ```dart
/// barStyle: const Style(
///   width: 6,
///   shape: RoundedRectangleBorder(),
///   selected: Style(color: Colors.blue, shape: StadiumBorder()),
/// ),
/// ```
class StyledSoundBars extends StatefulWidget {
  /// Creates the bars of something that has been recorded.
  const StyledSoundBars({
    super.key,
    required this.levels,
    required this.position,
    required this.duration,
    this.onSeek,
    this.semanticLabel,
    this.style,
    this.barStyle,
  }) : level = null;

  /// Creates the bars of what is recorded right now. Ten times per second, there
  /// is a new one for the [level] at that time, and all others move over.
  ///
  /// If this turns into a message with its [levels], the bars move to those.
  const StyledSoundBars.recording(
    double this.level, {
    super.key,
    this.semanticLabel,
    this.style,
    this.barStyle,
  }) : levels = const [],
       position = Duration.zero,
       duration = Duration.zero,
       onSeek = null;

  /// How loud it is from the start to the end, from 0 to 1. If there are more of
  /// them than bars, each bar shows the loudest one of its part.
  final List<double> levels;

  /// How loud it is right now, from 0 to 1, while something is recorded.
  final double? level;

  /// How much of it somebody has heard.
  final Duration position;

  /// How long all of it is.
  final Duration duration;

  /// Called with the new [position] if somebody taps on the bars, moves a finger
  /// over them, or uses the arrow keys. Without this, they only show something.
  final ValueChanged<Duration>? onSeek;

  /// What a screen reader calls it. Without this, it is "Voice message" or
  /// "Recording" in the language of the app. It also says the [position].
  final String? semanticLabel;

  /// What the box around the bars looks like, on top of
  /// [StyledThemeData.soundBars].
  final Style? style;

  /// What each bar looks like, on top of [StyledThemeData.soundBar].
  ///
  /// Its [Style.margin] is the space between two of them. At a silent place, it
  /// is as high as its [Style.minHeight], or as it is wide. A
  /// [Style.selfAlignment] can put all of them at the bottom, for example.
  final Style? barStyle;

  @override
  State<StyledSoundBars> createState() => _StyledSoundBarsState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('level', level, defaultValue: null))
      ..add(IntProperty('levels', levels.length))
      ..add(DiagnosticsProperty<Duration>('position', position))
      ..add(DiagnosticsProperty<Duration>('duration', duration))
      ..add(ObjectFlagProperty.has('onSeek', onSeek))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _StyledSoundBarsState extends State<StyledSoundBars> {
  final _recorded = Recorded();

  /// The bars stay the same ones if a recording turns into a message.
  final _content = GlobalKey();

  static const _usualWidth = 144.0, _usualHeight = 32.0, _barWidth = 3.0;

  @override
  void dispose() {
    _recorded.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledSoundBars(:level, :semanticLabel) = widget;
    final base = BaseLook.of(context);
    final look = _boxLook(base, const {});
    final (plain, heard) = _barLooks(base, look, const {});
    double spaceOf(Style bar) => bar.width! + (bar.margin?.horizontal ?? 0);
    final space = max(1.0, max(spaceOf(plain), spaceOf(heard)));
    final height = max(base.target, _heightOf(look));
    final EdgeInsets(:left, :right) = paddingOf(context, look);
    final sides = EdgeInsets.only(left: left, right: right);

    final Widget bars;
    if (level == null) {
      bars = RawSoundBars(
        levels: _known(widget.levels),
        position: widget.position,
        duration: widget.duration,
        onSeek: widget.onSeek,
        semanticLabel: semanticLabel,
        barExtent: space,
        height: height,
        builder: (context, details) => _box(
          base,
          sides,
          levels: details.bars,
          played: details.played,
          // Nobody can move it, but that doesn't mean that it is disabled.
          states: details.states.difference({WidgetState.disabled}),
        ),
      );
    } else {
      final box = _box(base, sides);
      bars = RawSoundBars.recording(
        level: _known([level]).single,
        semanticLabel: semanticLabel,
        barExtent: space,
        height: height,
        builder: (context, details) {
          // This is called in each frame, so nothing should be built for it.
          _recorded.goOn(details.bars, details.shift);
          return box;
        },
      );
    }
    return Place(
      look: look,
      usualWidth: _usualWidth,
      hasContent: false,
      height: height,
      child: Measurable(
        size: Size(_usualWidth, height),
        child: StillUnlessSeen(
          isEndless: level != null,
          child: _Sides(padding: sides, child: bars),
        ),
      ),
    );
  }

  Style _boxLook(BaseLook base, Set<WidgetState> states) => lookOf(
    context,
    base: base,
    plain: Style(
      height: _usualHeight,
      shape: base.corners(),
      motion: base.motion,
      focused: base.focusRing,
    ),
    part: (theme) => theme.soundBars,
    own: widget.style,
    states: states,
  );

  /// The same [levels], but where nobody knows how loud it is, it is silent.
  static List<double> _known(List<double> levels) =>
      levels.any((level) => level.isNaN)
      ? [for (final level in levels) level.isNaN ? 0 : level]
      : levels;

  static double _heightOf(Style box) => max(
    known(box.minHeight) ?? 0,
    min(known(box.height) ?? 0, box.maxHeight ?? double.infinity),
  );

  /// What the bars in this [box] look like, before and after somebody has heard
  /// them.
  (Style, Style) _barLooks(BaseLook base, Style box, Set<WidgetState> states) {
    final inside = base.inside(box);
    Style lookIn(Set<WidgetState> states, [Color? color]) {
      final look = lookOf(
        context,
        base: inside,
        plain: Style(
          width: _barWidth,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          color: color,
          shape: const StadiumBorder(),
          motion: base.motion,
          selected: Style(
            // Without an accent, they have the color of the texts in the box.
            color: base.accent == base.ink ? inside.ink : inside.accentLine,
          ),
        ),
        part: (theme) => theme.soundBar,
        own: widget.barStyle,
        states: states,
      );
      return look.merge(Style(width: known(look.width) ?? _barWidth));
    }

    // The box around them already shows the focus.
    final others = states.difference({WidgetState.focused});
    final heard = lookIn({...others, WidgetState.selected});
    return (lookIn(others, inside.emptyBeside(heard, most: 0.5)), heard);
  }

  /// The box with the bars for these [levels], or for what is recorded. It also
  /// has the [sides], which the bars are not on.
  Widget _box(
    BaseLook base,
    EdgeInsets sides, {
    List<double>? levels,
    double played = 1,
    Set<WidgetState> states = const {},
  }) {
    final look = _boxLook(base, states);
    final (plain, heard) = _barLooks(base, look, states);
    final hidden = plain.hidden;
    return CustomSingleChildLayout(
      key: _content,
      delegate: _WithSides(sides),
      child: Part(
        look: lookInside(look, isWide: true),
        states: states,
        child: Gliding(
          places: [played],
          motion: look.motion,
          isHeld: states.contains(WidgetState.dragged),
          builder: (context, played) => Follows(
            places: levels == null ? _recorded : played,
            // The box around them can get another size at once, so this can't
            // be the motion of a box.
            child: Morphing(
              value: _allBars(levels, played, plain, heard),
              from: hidden == null
                  ? null
                  : _allBars(
                      levels,
                      played,
                      plain.merge(hidden),
                      heard.merge(hidden),
                    ),
              between: Style.lerp,
              motion: plain.motion!,
              builder: (context, now) => ListenableBuilder(
                listenable: now,
                builder: (context, _) => Part(look: now.value),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One look that draws all bars.
  Style _allBars(List<double>? levels, Glide played, Style plain, Style heard) {
    final canMove = canSlide(context);
    final pixel = 1 / (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1);
    return Style(
      overlayColor: plain.overlayColor,
      motion: StyleMotion.none,
      painter: levels == null
          ? SoundPainter.recording(
              canMove: canMove,
              recorded: _recorded,
              played: played,
              plain: plain,
              heard: heard,
              pixel: pixel,
            )
          : SoundPainter(
              canMove: canMove,
              levels: levels,
              played: played,
              plain: plain,
              heard: heard,
              pixel: pixel,
            ),
    );
  }
}

/// Has some space beside the bars, and still answers to a finger there. It is
/// as if that is on the closest bar.
class _Sides extends SingleChildRenderObjectWidget {
  const _Sides({required this.padding, required super.child});

  final EdgeInsets padding;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSides(padding: padding);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSides).padding = padding;
}

class _RenderSides extends RenderPadding {
  _RenderSides({required super.padding});

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child!;
    if (child.size.isEmpty) return false;
    return result.addWithPaintOffset(
      offset: (child.parentData! as BoxParentData).offset,
      position: position,
      hitTest: (result, position) => child.hitTest(
        result,
        position: Offset(
          position.dx.clamp(0, child.size.width - precisionErrorTolerance),
          position.dy,
        ),
      ),
    );
  }
}

/// Makes the box around the bars wider than they are, by what is beside them.
class _WithSides extends SingleChildLayoutDelegate {
  const _WithSides(this.sides);

  final EdgeInsets sides;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        minWidth: constraints.maxWidth + sides.horizontal,
        maxWidth: constraints.maxWidth + sides.horizontal,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      Offset(-sides.left, (size.height - childSize.height) / 2);

  @override
  bool shouldRelayout(_WithSides oldDelegate) => sides != oldDelegate.sides;
}
