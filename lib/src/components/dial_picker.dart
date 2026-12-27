import 'dart:math' as math;

import 'package:animated_styled_ui/src/dial.dart';
import 'package:animated_styled_ui/src/dial_lines.dart';
import 'package:animated_styled_ui/src/drags.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/number_steps.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Chooses a number by turning a knob, as on a thermostat.
///
/// ```dart
/// StyledDialPicker(
///   value: temperature,
///   onChanged: (value) => setState(() => temperature = value),
///   min: 10,
///   max: 30,
///   step: 0.5,
///   labelText: 'Living room',
///   valueFormat: const RawChartValueFormat(suffix: ' °C'),
/// )
/// ```
///
/// Somebody can press anywhere on it, or drag along the ring, also in a list.
/// The number stays at its end if a finger goes on through the gap at the
/// bottom.
///
/// The [Style.color] or the [Style.gradient] is the one of the ring, and the
/// width of its [Style.side] is how thick it is.
class StyledDialPicker extends StatefulWidget {
  /// Creates a dial.
  const StyledDialPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.majorEvery = 10,
    this.labelText,
    this.valueFormat,
    this.size,
    this.style,
    this.fillStyle,
    this.thumbStyle,
    this.tickStyle,
    this.labelStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(min < max, 'The min of a dial is less than its max.'),
       assert(step > 0, 'The step of a dial is more than 0.'),
       assert(majorEvery > 0, 'There is a longer line after some steps.');

  /// The number, from [min] to [max].
  final double value;

  /// Called with the new number while somebody turns the dial. Without it, the
  /// dial is disabled.
  final ValueChanged<double>? onChanged;

  /// Called when somebody starts to turn the dial, and when they are done.
  final ValueChanged<double>? onChangeStart, onChangeEnd;

  /// The number at the start.
  final double min;

  /// The number at the end.
  final double max;

  /// How far apart the numbers are that somebody can choose.
  final double step;

  /// After how many steps there is a longer line. The Page Up and Page Down
  /// keys go that far.
  ///
  /// If there isn't enough space for a line at each step, there are fewer.
  final int majorEvery;

  /// What this is about. It is below the [value].
  final String? labelText;

  /// Writes the [value], for example with a unit.
  final RawChartValueFormat? valueFormat;

  /// How wide and high it is. The line of the ring and the number in the middle
  /// have a size that fits.
  final double? size;

  /// What the ring looks like, on top of [StyledThemeData.dialTrack]. Its
  /// [Style.textStyle] is the one of the number.
  ///
  /// If the [value] changes, the thumb moves as its [Style.motion] says. It
  /// stays with a finger that drags it.
  final Style? style;

  /// What the ring looks like up to the [value], on top of
  /// [StyledThemeData.dialFill].
  final Style? fillStyle;

  /// What the thumb looks like, on top of [StyledThemeData.dialThumb].
  final Style? thumbStyle;

  /// What each line inside of the ring looks like, on top of
  /// [StyledThemeData.dialTick]. The longer ones are in the state
  /// [WidgetState.selected].
  final Style? tickStyle;

  /// What the [labelText] looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What a screen reader calls it, if there is no [labelText].
  final String? semanticLabel;

  /// Lets you give the dial the focus.
  final FocusNode? focusNode;

  /// Whether the dial has the focus at the start.
  final bool autofocus;

  @override
  State<StyledDialPicker> createState() => _StyledDialPickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('value', value))
      ..add(DoubleProperty('min', min, defaultValue: 0))
      ..add(DoubleProperty('max', max, defaultValue: 100))
      ..add(DoubleProperty('step', step, defaultValue: 1))
      ..add(StringProperty('labelText', labelText, defaultValue: null))
      ..add(FlagProperty('enabled', value: onChanged != null, ifFalse: 'off'));
  }
}

class _StyledDialPickerState extends State<StyledDialPicker>
    with Drags<StyledDialPicker, double> {
  @override
  bool get isEnabled => widget.onChanged != null;

  @override
  ValueChanged<double>? get onChangeEnd => widget.onChangeEnd;

  double get _value => widget.value.clamp(widget.min, widget.max);

  Steps get _steps =>
      Steps(min: widget.min, max: widget.max, step: widget.step);

  /// How far along the ring the finger is. This goes on below 0 and above 1, so
  /// that nobody gets from one end to the other through the gap.
  double _finger = 0;

  /// How much the whole circle is, together with the gap.
  static const _circle = 1 / Dial.length;

  void _start(BuildContext dial, Offset finger) {
    setState(() => held = _value);
    widget.onChangeStart?.call(_value);
    _finger = _placeOf(dial, finger);
    _turn();
  }

  void _move(BuildContext dial, Offset finger) {
    if (held == null) return;
    final way = _placeOf(dial, finger) - _finger;
    _finger += way - (way / _circle).round() * _circle;
    _turn();
  }

  void _turn() {
    final StyledDialPicker(:min, :max, :onChanged!) = widget;
    final value = _steps.closestTo(min + _finger.clamp(0, 1) * (max - min));
    if (value == held) return;
    held = value;
    RawHaptics.of(context).selectionChanged?.call();
    onChanged(value);
  }

  void _end() {
    final last = held;
    if (last == null) return;
    setState(() => held = null);
    widget.onChangeEnd?.call(last);
  }

  double _placeOf(BuildContext dial, Offset finger) {
    final Offset(:dx, :dy) = finger - dial.size!.center(Offset.zero);
    final isMirrored = Directionality.of(context) == TextDirection.rtl;
    final turns = math.atan2(isMirrored ? -dx : dx, -dy) / (2 * math.pi);
    return (turns - Dial.start) / Dial.length;
  }

  @override
  Widget build(BuildContext context) {
    final StyledDialPicker(:min, :max, :step, :majorEvery, :size) = widget;
    final base = BaseLook.of(context), direction = Directionality.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final format = widget.valueFormat ?? const RawChartValueFormat();
    String write(double value) => format.format(value, words);
    DialLooks ringIn(Set<WidgetState> states) => DialLooks.of(
      context,
      base: base,
      size: 180,
      color: base.accentLine,
      motion: base.motion,
      track: (theme) => theme.dialTrack,
      fill: (theme) => theme.dialFill,
      ownTrack: Style(width: size, height: size).merge(widget.style),
      ownFill: widget.fillStyle,
      states: states,
      fillStates: states,
    );
    return Place(
      look: ringIn({if (!isEnabled) WidgetState.disabled}).track,
      child: Hug(
        child: RawValueHandle(
          value: _value,
          onChanged: widget.onChanged,
          min: min,
          max: max,
          step: step,
          pageStep: step * majorEvery,
          clampValue: _steps.closestTo,
          dragging: held != null,
          onChangeStart: widget.onChangeStart,
          onChangeEnd: widget.onChangeEnd,
          semanticLabel: widget.semanticLabel ?? widget.labelText,
          semanticFormatterCallback: write,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          minimumSize: Size.zero,
          builder: (context, states) {
            final ring = ringIn(states);
            final DialLooks(:line, :width) = ring;
            final thumb = _thumbIn(context, base, states, ring);
            final widest = [
              line,
              for (final size in [thumb.width, thumb.height])
                if (size != null && size.isFinite) size,
            ].reduce(math.max);

            final longStates = {...states, WidgetState.selected};
            final tick = _tickIn(context, base, states);
            final long = _tickIn(context, base, longStates);
            final around = (long.margin ?? EdgeInsets.zero).resolve(direction);
            final radius = (width - widest - line) / 2 - around.top;
            final steps = (max - min) / step;
            final stride = strideOf(
              steps,
              majorEvery: majorEvery,
              most:
                  Dial.length *
                  2 *
                  math.pi *
                  radius /
                  ((tick.width ?? 0) + around.horizontal),
            );
            final places = [for (var i = 0; i < steps + 1e-6; i += stride) i];
            return _Knob(
              isEnabled: isEnabled,
              edge: widest / 2,
              onStart: _start,
              onMove: _move,
              onEnd: _end,
              child: ExcludeSemantics(
                child: Dial(
                  looks: ring,
                  states: states,
                  fraction: (_value - min) / (max - min),
                  // From one step to the next, it moves smoothly if that is a
                  // long way.
                  isHeld: held != null && steps > 50,
                  edge: (widest - line) / 2,
                  linesHeight: (long.height ?? 0) + around.vertical,
                  lines: (glide) => [
                    for (final isLong in [false, true])
                      DialLines(
                        look: isLong ? long : tick,
                        states: isLong ? longStates : states,
                        fractions: [
                          for (final place in places)
                            if ((place % majorEvery == 0) == isLong)
                              place / steps,
                        ],
                        places: glide,
                      ),
                  ],
                  thumb: Part(look: thumb, states: states),
                  text: write(_value),
                  textMotion: held == null ? base.motion : StyleMotion.none,
                  labelText: widget.labelText,
                  labelStyle: widget.labelStyle,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Style _thumbIn(
    BuildContext context,
    BaseLook base,
    Set<WidgetState> states,
    DialLooks ring,
  ) {
    // It is larger on a large ring, but never too small to see it.
    final size = math.max(16.0, (ring.width / 7.5).roundToDouble());
    return lookOf(
      context,
      base: base,
      plain: Style(
        width: size,
        height: size,
        color: ring.fillColor,
        shape: const CircleBorder(),
        motion: base.motion,
        hovered: const Style(scale: 1.1),
        pressed: const Style(scale: 1.2),
        focused: base.focusRing,
      ),
      part: (theme) => theme.dialThumb,
      own: widget.thumbStyle,
      states: states,
    );
  }

  Style _tickIn(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      lookOf(
        context,
        base: base,
        plain: Style(
          width: 2,
          height: 4,
          margin: const EdgeInsets.fromLTRB(2, 5, 2, 0),
          color: base.tint(0.3),
          shape: const StadiumBorder(),
          motion: base.motion,
          selected: Style(height: 8, color: base.tint(0.5)),
        ),
        part: (theme) => theme.dialTick,
        own: widget.tickStyle,
        states: states,
      );
}

/// Tells a dial where a finger is on it.
///
/// The [RawDialPicker] in ui_core also changes its value when a finger only
/// scrolls the page, and the page takes each finger that wants to turn it up or
/// down. Through the gap, it gets from one end to the other.
class _Knob extends StatelessWidget {
  const _Knob({
    required this.isEnabled,
    required this.edge,
    required this.onStart,
    required this.onMove,
    required this.onEnd,
    required this.child,
  });

  final bool isEnabled;

  /// How far the middle of the ring's line is away from the edge.
  final double edge;

  /// Called with the context that has the size of the dial.
  final void Function(BuildContext dial, Offset finger) onStart, onMove;
  final VoidCallback onEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    gestures: {
      if (isEnabled) ...{
        _Turning: GestureRecognizerFactoryWithHandlers<_Turning>(
          _Turning.new,
          (turning) => turning
            ..isOnRing = ((place) {
              final size = context.size!;
              final far = (place - size.center(Offset.zero)).distance;
              return (far - size.shortestSide / 2 + edge).abs() <= 24;
            })
            ..onStart = ((details) => onStart(context, details.localPosition))
            ..onUpdate = ((details) => onMove(context, details.localPosition))
            ..onEnd = ((_) => onEnd()),
        ),
        TapGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
              TapGestureRecognizer.new,
              (tap) => tap.onTapUp = (details) {
                onStart(context, details.localPosition);
                onEnd();
              },
            ),
      },
    },
    child: child,
  );
}

/// Turns the dial from the first moment on if a finger is on the ring. Every
/// way is the right one there, also the one that would scroll a list.
///
/// Everywhere else, the list can have it.
class _Turning extends PanGestureRecognizer {
  _Turning() : super(supportedDevices: _devices) {
    dragStartBehavior = DragStartBehavior.down;
  }

  /// Two fingers on a trackpad only scroll the page.
  static final _devices = {
    for (final kind in PointerDeviceKind.values)
      if (kind != PointerDeviceKind.trackpad) kind,
  };

  late bool Function(Offset place) isOnRing;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (isOnRing(event.localPosition)) resolve(GestureDisposition.accepted);
  }
}
