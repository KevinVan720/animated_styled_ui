import 'dart:math' show max;

import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/track.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Chooses a number by moving a thumb along a track.
///
/// ```dart
/// StyledSlider(
///   value: volume,
///   onChanged: (volume) => setState(() => this.volume = volume),
///   semanticLabel: 'Volume',
///   style: const Style(height: 8),
/// )
/// ```
///
/// It is as wide as it can be. With [Style.width], you can limit that.
///
/// After a tap or a key, the thumb moves to its new place as the [Style.motion]
/// of the track says. While somebody drags it, it stays below the finger.
class StyledSlider extends StatefulWidget {
  /// Creates a slider.
  const StyledSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.style,
    this.fillStyle,
    this.thumbStyle,
    this.semanticLabel,
    this.semanticFormatterCallback,
    this.focusNode,
    this.autofocus = false,
  });

  /// The number, from [min] to [max].
  final double value;

  /// Called with the new number while somebody moves the thumb. Without it, the
  /// slider is disabled.
  final ValueChanged<double>? onChanged;

  /// Called when somebody starts to move the thumb, and when they are done.
  final ValueChanged<double>? onChangeStart, onChangeEnd;

  /// The number at the start.
  final double min;

  /// The number at the end.
  final double max;

  /// How many equal steps there are, or null for any number.
  final int? divisions;

  /// What the track looks like, on top of [StyledThemeData.slider].
  ///
  /// A [Style.padding] keeps the thumb away from the edges. It should be the
  /// same at both ends. Otherwise, the thumb is a bit beside the finger.
  final Style? style;

  /// What the track looks like up to the thumb, on top of
  /// [StyledThemeData.sliderFill]. Without a [Style.height], it is as high as
  /// the track.
  final Style? fillStyle;

  /// What the thumb looks like, on top of [StyledThemeData.sliderThumb].
  final Style? thumbStyle;

  /// What a screen reader calls it.
  final String? semanticLabel;

  /// What a screen reader says for a number, such as "7 pixels". Otherwise, it
  /// says how many percent of the way it is.
  final String Function(double value)? semanticFormatterCallback;

  /// Lets you give the slider the focus.
  final FocusNode? focusNode;

  /// Whether the slider has the focus at the start.
  final bool autofocus;

  @override
  State<StyledSlider> createState() => _StyledSliderState();
}

class _StyledSliderState extends State<StyledSlider>
    with _Drags<StyledSlider, double> {
  @override
  bool get isEnabled => widget.onChanged != null;

  @override
  ValueChanged<double>? get onChangeEnd => widget.onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final StyledSlider(:value, :onChanged, :min, :max, :divisions) = widget;
    assert(
      value >= min && value <= max,
      'The value of this StyledSlider is $value, but it has to be from $min to '
      '$max.',
    );
    final parts = _SliderParts(
      context,
      widget.style,
      widget.fillStyle,
      widget.thumbStyle,
    );
    final states = {if (onChanged == null) WidgetState.disabled};
    return Place(
      look: parts.rail(states),
      usualWidth: _usualWidth,
      height: parts.usualSize(states).height,
      child: Measurable(
        size: parts.usualSize(states),
        child: RawSlider(
          value: value,
          onChanged: onChanged == null
              ? null
              : (value) {
                  if (held != null) held = value;
                  onChanged(value);
                },
          onChangeStart: (value) {
            held = value;
            widget.onChangeStart?.call(value);
          },
          onChangeEnd: (value) {
            held = null;
            widget.onChangeEnd?.call(value);
          },
          min: min,
          max: max,
          divisions: divisions,
          step: parts.stepOf(min, max, divisions),
          semanticLabel: widget.semanticLabel,
          semanticFormatterCallback: widget.semanticFormatterCallback,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          thumbSize: parts.placeOfThumb(states),
          trackBuilder: (context, details) {
            final rail = parts.rail(details.states);
            return Gliding(
              places: [details.fraction],
              padding: paddingOf(context, rail),
              motion: rail.motion,
              isHeld:
                  divisions == null &&
                  details.states.contains(WidgetState.dragged),
              builder: (context, places) => parts.track(
                places,
                details.states,
                thumb: parts.sizeOfThumb(details.thumbStates).width,
                thumbs: [parts.thumb(details.thumbStates)],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Remembers the latest value while somebody drags a slider.
mixin _Drags<W extends StatefulWidget, V extends Object> on State<W> {
  /// This value, or null if nobody does.
  V? held;

  /// Whether the slider can be used.
  bool get isEnabled;

  /// What the app does at the end of a drag.
  ValueChanged<V>? get onChangeEnd;

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    final last = held;
    if (last == null || isEnabled) return;
    // It has been disabled in the middle of a drag. ui_core forgets about that,
    // but an app may wait for the end.
    held = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) onChangeEnd?.call(last);
    });
  }
}

/// Chooses where something starts and where it ends, with two thumbs on a
/// track.
///
/// ```dart
/// StyledRangeSlider(
///   values: price,
///   onChanged: (price) => setState(() => this.price = price),
///   max: 500,
///   startSemanticLabel: 'Lowest price',
///   endSemanticLabel: 'Highest price',
/// )
/// ```
///
/// It looks like a [StyledSlider], and it has the same styles in a theme.
class StyledRangeSlider extends StatefulWidget {
  /// Creates a slider with two thumbs.
  const StyledRangeSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.minGap = 0,
    this.style,
    this.fillStyle,
    this.thumbStyle,
    this.startSemanticLabel,
    this.endSemanticLabel,
    this.semanticFormatterCallback,
  });

  /// Both numbers, from [min] to [max].
  final RawRangeValues values;

  /// Called with the new numbers while somebody moves a thumb. Without it, the
  /// slider is disabled.
  final ValueChanged<RawRangeValues>? onChanged;

  /// Called when somebody starts to move a thumb, and when they are done.
  final ValueChanged<RawRangeValues>? onChangeStart, onChangeEnd;

  /// The number at the start.
  final double min;

  /// The number at the end.
  final double max;

  /// How many equal steps there are, or null for any number.
  final int? divisions;

  /// How far apart the two numbers have to be.
  final double minGap;

  /// What the track looks like, on top of [StyledThemeData.slider].
  ///
  /// A [Style.padding] keeps the thumbs away from the edges. It should be the
  /// same at both ends. Otherwise, a thumb is a bit beside the finger.
  final Style? style;

  /// What the track looks like between the thumbs, on top of
  /// [StyledThemeData.sliderFill]. Without a [Style.height], it is as high as
  /// the track.
  final Style? fillStyle;

  /// What both thumbs look like, on top of [StyledThemeData.sliderThumb].
  final Style? thumbStyle;

  /// What a screen reader calls each thumb.
  final String? startSemanticLabel, endSemanticLabel;

  /// What a screen reader says for a number, such as "7 euros". Otherwise, it
  /// says how many percent of the way it is.
  final String Function(double value)? semanticFormatterCallback;

  @override
  State<StyledRangeSlider> createState() => _StyledRangeSliderState();
}

class _StyledRangeSliderState extends State<StyledRangeSlider>
    with _Drags<StyledRangeSlider, RawRangeValues> {
  @override
  bool get isEnabled => widget.onChanged != null;

  @override
  ValueChanged<RawRangeValues>? get onChangeEnd => widget.onChangeEnd;

  void _change(RawRangeValues values) {
    if (held != null) {
      held = values;
      widget.onChanged!(values);
      return;
    }
    // A tap, a key or a screen reader does all of it at once.
    widget.onChangeStart?.call(widget.values);
    widget.onChanged!(values);
    widget.onChangeEnd?.call(values);
  }

  @override
  Widget build(BuildContext context) {
    final StyledRangeSlider(:values, :min, max: most) = widget;
    assert(
      values.start >= min && values.end <= most,
      'The values of this StyledRangeSlider are ${values.start} and '
      '${values.end}, but they have to be from $min to $most.',
    );
    final parts = _SliderParts(
      context,
      widget.style,
      widget.fillStyle,
      widget.thumbStyle,
    );
    final states = {if (!isEnabled) WidgetState.disabled};
    final rail = parts.rail(states), thumb = parts.sizeOfThumb(states);
    double fraction(double value) =>
        most == min ? 0 : ((value - min) / (most - min)).clamp(0.0, 1.0);
    final goal = [fraction(values.start), fraction(values.end)];
    return Place(
      look: rail,
      usualWidth: _usualWidth,
      height: parts.usualSize(states).height,
      // The thumbs aren't on the track here, so this is around all of it.
      child: Part(
        look: Track.movesOf(rail),
        states: states,
        child: Measurable(
          size: parts.usualSize(states),
          child: LayoutBuilder(
            builder: (context, limits) {
              final width = limits.hasBoundedWidth
                  ? limits.maxWidth
                  : _usualWidth;
              return SizedBox(
                width: width,
                child: Gliding(
                  places: goal,
                  // The middle of a thumb can't come any closer to the ends.
                  padding:
                      paddingOf(context, rail) +
                      EdgeInsets.symmetric(horizontal: thumb.width / 2),
                  motion: rail.motion,
                  isHeld: held != null && widget.divisions == null,
                  builder: (context, places) => RawRangeSlider(
                    values: values,
                    onChanged: isEnabled ? _change : null,
                    onChangeStart: (values) {
                      setState(() => held = values);
                      widget.onChangeStart?.call(values);
                    },
                    // ui_core also calls this for a finger that has only
                    // touched the slider, and with the values of the last
                    // frame.
                    onChangeEnd: (_) {
                      final last = held;
                      if (last == null) return;
                      setState(() => held = null);
                      widget.onChangeEnd?.call(last);
                    },
                    min: min,
                    max: most,
                    divisions: widget.divisions,
                    step: parts.stepOf(min, most, widget.divisions),
                    minGap: widget.minGap,
                    startLabel: widget.startSemanticLabel,
                    endLabel: widget.endSemanticLabel,
                    semanticFormatterCallback: widget.semanticFormatterCallback,
                    thumbSize: parts.placeOfThumb(states),
                    // ui_core leaves out half of a thumb at each end.
                    trackBuilder: (context, details) => parts.track(
                      places,
                      states,
                      width: width,
                      isMoved: true,
                      thumb: thumb.width,
                    ),
                    thumbBuilder: (context, index, states) => _OnItsWay(
                      places: places,
                      index: index,
                      width: width,
                      child: OverflowBox(
                        minWidth: 0,
                        minHeight: 0,
                        maxWidth: double.infinity,
                        maxHeight: double.infinity,
                        child: _Pressed(
                          isEnabled: isEnabled,
                          builder: (context, {required isPressed}) =>
                              parts.thumb({
                                ...states,
                                if (isPressed) WidgetState.pressed,
                              }),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Knows whether a finger is on a thumb. ui_core only says that a range slider
/// is dragged.
class _Pressed extends StatefulWidget {
  const _Pressed({required this.isEnabled, required this.builder});

  final bool isEnabled;
  final Widget Function(BuildContext context, {required bool isPressed})
  builder;

  @override
  State<_Pressed> createState() => _PressedState();
}

class _PressedState extends State<_Pressed> {
  Offset? _start;

  void _set(Offset? start) => setState(() => _start = start);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) => _set(event.position),
    // Now it is dragged, or the finger only wants to scroll the page.
    onPointerMove: (event) {
      if (_start case final start?
          when (event.position - start).distance > kTouchSlop) {
        _set(null);
      }
    },
    onPointerUp: (_) => _set(null),
    onPointerCancel: (_) => _set(null),
    child: widget.builder(
      context,
      isPressed: widget.isEnabled && _start != null,
    ),
  );
}

/// Shows a thumb where it is now, although the slider has already put it where
/// it will be.
class _OnItsWay extends StatelessWidget {
  const _OnItsWay({
    required this.places,
    required this.index,
    required this.width,
    required this.child,
  });

  final Glide places;
  final int index;

  /// How wide the slider is.
  final double width;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isMirrored = Directionality.of(context) == TextDirection.rtl;
    return AnimatedBuilder(
      animation: places,
      builder: (context, child) {
        // ui_core only knows how much space there is at both ends together.
        final Glide(:padding, :goalPadding) = places;
        double way(double place, EdgeInsets padding) =>
            (isMirrored ? 1 - place : place) *
            max(0, width - padding.horizontal);
        return Transform.translate(
          offset: Offset(
            padding.left +
                way(places.values[index], padding) -
                goalPadding.horizontal / 2 -
                way(places.goal[index], goalPadding),
            (padding.top - padding.bottom) / 2,
          ),
          child: child,
        );
      },
      child: child,
    );
  }
}

/// This is also what ui_core gives a slider if there is no limit.
const _usualWidth = 144.0;

/// What both kinds of sliders are made of.
class _SliderParts {
  _SliderParts(this.context, this._rail, this._fill, this._thumb)
    : _base = BaseLook.of(context);

  final BuildContext context;
  final BaseLook _base;
  final Style? _rail, _fill, _thumb;

  /// The look of the track.
  Style rail(Set<WidgetState> states) => lookOf(
    context,
    base: _base,
    plain: Style(
      height: 4,
      color: _base.emptyBeside(_fillLook(states)),
      shape: const StadiumBorder(),
      motion: _base.motion,
      disabled: BaseLook.disabled,
    ),
    part: (theme) => theme.slider,
    own: _rail,
    states: states,
  );

  Style _fillLook(Set<WidgetState> states) => lookOf(
    context,
    base: _base,
    plain: Style(
      color: _base.accent,
      shape: const StadiumBorder(),
      motion: _base.motion,
    ),
    part: (theme) => theme.sliderFill,
    own: _fill,
    states: states,
  );

  Style _thumbLook(Set<WidgetState> states) => lookOf(
    context,
    base: _base,
    plain: Style(
      width: 20,
      height: 20,
      color: _base.accent,
      shape: const CircleBorder(),
      motion: _base.motion,
      hovered: const Style(scale: 1.1),
      pressed: const Style(scale: 1.2),
      focused: _base.focusRing,
    ),
    part: (theme) => theme.sliderThumb,
    own: _thumb,
    states: states,
  );

  /// How far an arrow key or a screen reader moves a thumb, if this isn't
  /// null.
  ///
  /// On a phone, a screen reader needs a swipe for each step, so there should
  /// not be a hundred of them.
  double? stepOf(double min, double max, int? divisions) =>
      divisions == null &&
          max > min &&
          RawTapTargets.of(context).inputOn() == RawInput.touch
      ? (max - min) / 20
      : null;

  /// How large a slider wants to be.
  Size usualSize(Set<WidgetState> states) =>
      Size(_usualWidth, sizeOfThumb(states).height);

  /// A thumb.
  Widget thumb(Set<WidgetState> states) =>
      Part(look: _thumbLook(states), states: states);

  /// The track, with a [thumb] of this width at each of the [places]. Without
  /// [thumbs], somebody else shows them. If the track [isMoved], something
  /// around it already fades and turns it. Without a [width], it is as wide as
  /// the space for it.
  Widget track(
    Glide places,
    Set<WidgetState> states, {
    double? width,
    required double thumb,
    List<Widget> thumbs = const [],
    bool isMoved = false,
  }) {
    final fill = _fillLook(states);
    final look = lookInside(rail(states), isWide: true);
    return OverflowBox(
      minWidth: width,
      maxWidth: width,
      minHeight: 0,
      // While it gets lower, it is still higher than the slider will be.
      maxHeight: look.height == double.infinity ? null : double.infinity,
      child: Track(
        look: isMoved ? Track.withoutMoves(look) : look,
        states: states,
        places: places,
        fill: Part(look: fill, states: states),
        isFillFree: fill.height != null,
        thumbWidth: thumb,
        thumbs: thumbs,
      ),
    );
  }

  /// How much space there has to be for a thumb: the padding of the track is at
  /// its sides, so it never comes closer to the ends.
  Size placeOfThumb(Set<WidgetState> states) {
    final Size(:width, :height) = sizeOfThumb(states);
    return Size(width + paddingOf(context, rail(states)).horizontal, height);
  }

  /// How wide a thumb is that nobody touches, and how high everything is that
  /// a finger can touch.
  Size sizeOfThumb(Set<WidgetState> states) {
    final look = _thumbLook(states);
    double size(double? length, double other) =>
        length != null && length.isFinite ? length : other;
    return Size(
      size(look.width, 20),
      [
        RawTapTargets.of(context).sizeOn().height,
        size(look.height, 0),
        size(rail(states).height, 0),
      ].reduce(max),
    );
  }
}
