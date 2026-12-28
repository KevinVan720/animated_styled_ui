import 'dart:math' show cos, pi;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// What is in the place of something that is still loading.
///
/// ```dart
/// StyledSkeleton(
///   lines: 3,
///   child: book == null ? null : Text(book.about),
/// )
/// ```
///
/// With some [lines], it looks like a text, and is as high as one. With a
/// [height], it is a box, for example for a photo. A round one has a
/// [CircleBorder] as its [Style.shape]. All of them on a page pulse at the same
/// time.
///
/// If a whole page is loading, there is a `StyledStatusView` for that.
class StyledSkeleton extends StatelessWidget {
  /// Creates a place for something.
  const StyledSkeleton({
    super.key,
    this.width,
    this.height,
    this.lines = 1,
    this.style,
    this.semanticLabel,
    this.child,
  }) : assert(lines > 0),
       assert(height == null || lines == 1, 'It has lines, or a height.');

  /// How wide it is. Without this, it takes all the space that there is.
  final double? width;

  /// How high the box is. Without this, there are [lines].
  final double? height;

  /// How many lines of a text there are. They are as high as those of the texts
  /// around it, or as the [Style.textStyle] of its [style] says.
  final int lines;

  /// What the box or each line looks like, on top of
  /// [StyledThemeData.skeleton].
  final Style? style;

  /// What a screen reader says. Without this, it says nothing, because there
  /// can be many of them.
  final String? semanticLabel;

  /// What has loaded. As soon as there is something, it takes this place.
  final Widget? child;

  @override
  Widget build(BuildContext context) => Changing(
    value: child == null,
    alignment: AlignmentDirectional.topStart,
    motion: BaseLook.of(context).slowMotion,
    child: child ?? _placeholder(context),
  );

  Widget _placeholder(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        color: base.tint(0.12),
        shape: base.corners(height == null ? 0.5 : 1),
        motion: base.motion,
      ),
      part: (theme) => theme.skeleton,
      own: Style(width: width, height: height).merge(style),
    );
    final isMoving = canSlide(context) && TickerMode.valuesOf(context).enabled;
    return Semantics(
      container: semanticLabel != null,
      liveRegion: semanticLabel != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: Place(
        look: look,
        usualWidth: Place.fieldWidth,
        hasContent: false,
        child: FadeTransition(
          opacity: isMoving ? _Pulse.ofAll : kAlwaysCompleteAnimation,
          child: height == null
              ? OtherFont(
                  style: look.textStyle,
                  child: Builder(builder: (context) => _text(context, look)),
                )
              : Part(look: lookInside(look, isWide: true)),
        ),
      ),
    );
  }

  Widget _text(BuildContext context, Style look) {
    final size = lettersOf(context).fontSize ?? 14;
    final letters = MediaQuery.textScalerOf(context).scale(size) * 0.7;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var line = 1; line <= lines; line++)
          Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              // This is as high as a line.
              const Opacity(opacity: 0, child: Text('\u200B')),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: line == lines && lines > 1 ? 0.6 : 1,
                child: Part(
                  look: Style(height: letters)
                      .merge(lookInside(look, isWide: true)),
                ),
              ),
            ],
          ),
      ],
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('width', width, defaultValue: null))
      ..add(DoubleProperty('height', height, defaultValue: null))
      ..add(IntProperty('lines', lines, defaultValue: 1));
  }
}

/// How well all skeletons can be seen right now. There is only one of these, so
/// they are always in time with each other.
class _Pulse extends Animation<double>
    with
        AnimationLazyListenerMixin,
        AnimationLocalListenersMixin,
        AnimationLocalStatusListenersMixin {
  static final ofAll = _Pulse();

  static const _period = Duration(seconds: 2);

  Ticker? _ticker;
  Duration _time = Duration.zero;

  @override
  void didStartListening() {
    _time = Duration.zero;
    _ticker = Ticker((time) {
      _time = time;
      notifyListeners();
    })..start();
  }

  @override
  void didStopListening() {
    _ticker?.dispose();
    _ticker = null;
  }

  @override
  AnimationStatus get status => AnimationStatus.forward;

  /// From 1 to 0.5, and back again.
  @override
  double get value {
    final beats = _time.inMicroseconds / _period.inMicroseconds;
    return 0.75 + cos(2 * pi * beats) / 4;
  }
}
