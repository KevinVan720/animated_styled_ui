import 'dart:async';
import 'dart:math' as math;

import 'package:animated_styled_ui/src/copies.dart';
import 'package:animated_styled_ui/src/drags.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/ruler_scale.dart';
import 'package:animated_styled_ui/src/soft_ends.dart';
import 'package:animated_styled_ui/src/number_steps.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Chooses a number by sliding a scale below a mark, as on a tape measure. This
/// is good for a long range with small steps.
///
/// ```dart
/// StyledRulerPicker(
///   value: weight,
///   onChanged: (value) => setState(() => weight = value),
///   min: 30,
///   max: 150,
///   valueFormat: const RawChartValueFormat(suffix: ' kg'),
///   semanticLabel: 'Weight',
/// )
/// ```
///
/// It has numbers at its longer lines, but it doesn't write the [value] itself.
/// So a page usually shows that in a [Text] above it.
///
/// After a fling, it slides on for a while, and then stops at a line. A tap on
/// a line goes there.
///
/// It is as wide as it can be, or 240 where nothing limits it.
class StyledRulerPicker extends StatefulWidget {
  /// Creates a ruler.
  const StyledRulerPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.majorEvery = 10,
    this.valueFormat,
    this.style,
    this.tickStyle,
    this.labelStyle,
    this.indicatorStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(min < max, 'The min of a ruler is less than its max.'),
       assert(step > 0, 'The step of a ruler is more than 0.'),
       assert(majorEvery > 0, 'There is a longer line after some steps.');

  /// The number below the mark, from [min] to [max].
  final double value;

  /// Called with each number that comes below the mark while somebody moves the
  /// ruler. Without it, the ruler is disabled.
  final ValueChanged<double>? onChanged;

  /// Called when somebody starts to move the ruler, and when it has come to
  /// rest.
  final ValueChanged<double>? onChangeStart, onChangeEnd;

  /// The number at the start.
  final double min;

  /// The number at the end.
  final double max;

  /// How far apart the lines are, as a number.
  final double step;

  /// After how many steps there is a longer line with a number. The Page Up and
  /// Page Down keys go that far.
  final int majorEvery;

  /// Writes the numbers at the longer lines, and what a screen reader says.
  final RawChartValueFormat? valueFormat;

  /// What the box around the ruler looks like, on top of
  /// [StyledThemeData.rulerPicker].
  ///
  /// If the [value] changes, the lines move as its [Style.motion] says. They
  /// stay with a finger that drags them.
  final Style? style;

  /// What each line looks like, on top of [StyledThemeData.rulerTick]. The
  /// longer ones are in the state [WidgetState.selected].
  ///
  /// The space at the sides of a line says how far away the next one is.
  final Style? tickStyle;

  /// What the numbers look like, on top of [StyledThemeData.rulerLabel].
  final Style? labelStyle;

  /// What the mark in the middle looks like, on top of
  /// [StyledThemeData.rulerIndicator].
  final Style? indicatorStyle;

  /// What a screen reader calls it.
  final String? semanticLabel;

  /// Lets you give the ruler the focus.
  final FocusNode? focusNode;

  /// Whether the ruler has the focus at the start.
  final bool autofocus;

  @override
  State<StyledRulerPicker> createState() => _StyledRulerPickerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('value', value))
      ..add(DoubleProperty('min', min, defaultValue: 0))
      ..add(DoubleProperty('max', max, defaultValue: 100))
      ..add(DoubleProperty('step', step, defaultValue: 1))
      ..add(FlagProperty('enabled', value: onChanged != null, ifFalse: 'off'));
  }
}

/// Moves the lines below the mark.
///
/// The [RawRulerPicker] in ui_core shows other numbers while the space between
/// its lines changes. And its lines turn into other ones while it moves, so
/// none of them can change its look smoothly.
class _StyledRulerPickerState extends State<StyledRulerPicker>
    with SingleTickerProviderStateMixin, Drags<StyledRulerPicker, double> {
  @override
  bool get isEnabled => widget.onChanged != null;

  @override
  ValueChanged<double>? get onChangeEnd => widget.onChangeEnd;

  Steps get _steps =>
      Steps(min: widget.min, max: widget.max, step: widget.step);

  /// How many lines are before the mark.
  late final _place = AnimationController.unbounded(
    vsync: this,
    value: _steps.before(widget.value),
  )..addListener(_tell);
  late final _lines = RulerLines(_place);

  /// Where it is going or already is, unless a finger moves it.
  late double? _goal = _place.value;

  /// How it goes there.
  StyleMotion? _motion;

  /// Whether a finger moves it now. It is still held while it slides on.
  bool _isDragged = false;

  /// Whether a finger has just stopped it.
  bool _isCaught = false;

  /// The end of the last turn of a mouse wheel.
  Timer? _wheel;

  @override
  void didUpdateWidget(StyledRulerPicker oldWidget) {
    final wasHeld = held != null;
    super.didUpdateWidget(oldWidget);
    if (wasHeld && held == null) {
      _wheel?.cancel();
      _isDragged = false;
      _goal = null;
    }
    final StyledRulerPicker(:min, :step) = oldWidget;
    if (min != widget.min || step != widget.step) {
      // The same number stays below the mark, although it is at another line.
      final speed = _place.velocity * step / widget.step;
      final isSliding = _place.isAnimating;
      final last = held;
      held = null;
      _place.value = (min + _place.value * step - widget.min) / widget.step;
      held = last;
      _goal = null;
      if (held != null && isSliding) _slide(speed);
    }
    if (held == null) _glide();
  }

  @override
  void dispose() {
    _wheel?.cancel();
    _place.dispose();
    super.dispose();
  }

  /// Goes to the number that the app has.
  void _glide() {
    final goal = _steps.before(widget.value);
    if (goal == _goal) return;
    _goal = goal;
    unawaited(_drive(goal));
  }

  TickerFuture _drive(double goal) =>
      rawMotionOf(slideIn(context, _motion)).drive(_place, goal);

  /// Tells the app which number is below the mark now.
  void _tell() {
    if (held == null) return;
    final steps = _steps;
    final value = steps.at(_place.value.round().clamp(0, steps.count));
    if (value == held) return;
    held = value;
    RawHaptics.of(context).selectionChanged?.call();
    widget.onChanged?.call(value);
  }

  void _catch() {
    _isCaught = held != null;
    if (!_isCaught) return;
    _wheel?.cancel();
    _place.stop();
  }

  void _start({bool isDragged = true}) {
    final isNew = held == null;
    _wheel?.cancel();
    _place.stop();
    _goal = null;
    setState(() {
      _isDragged = isDragged;
      held ??= widget.value;
    });
    if (isNew) widget.onChangeStart?.call(widget.value);
  }

  /// Moves the lines this [way] to the right.
  void _move(double way) => _place.value = (_place.value - _lines.linesIn(way))
      .clamp(0.0, _steps.count.toDouble());

  /// Lets the lines slide on, with a [speed] in lines per second.
  void _slide(double speed) {
    final place = _place.value;
    // This is as far as a list would go.
    final goal = FrictionSimulation(
      0.135,
      place,
      speed,
    ).finalX.clamp(0.0, _steps.count.toDouble()).roundToDouble();
    _goal = goal;
    // It is so slow at the end that nobody sees how it stops.
    final slowest = 10 / _lines.spacing;
    final way = speed.abs() > slowest && (goal - place) * speed > 0
        ? _place.animateWith(
            FrictionSimulation.through(
              place,
              goal,
              speed,
              slowest * speed.sign,
            ),
          )
        : _drive(goal);
    unawaited(way.then((_) => _end()));
  }

  void _letGo([double speed = 0]) {
    if (held == null) return;
    setState(() => _isDragged = false);
    _slide(speed);
  }

  /// It has come to rest at a line.
  void _end() {
    if (!mounted || held == null) return;
    _place.value = _goal!;
    _finish();
  }

  /// A key or a screen reader has moved it. That stops everything else.
  void _startAgain(double value) {
    if (held != null) {
      _place.stop();
      _goal = null;
      _finish();
    }
    widget.onChangeStart?.call(value);
  }

  void _finish() {
    final last = held!;
    _wheel?.cancel();
    setState(() {
      held = null;
      _isDragged = false;
    });
    widget.onChangeEnd?.call(last);
    // The app may have another opinion.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && held == null) _glide();
    });
  }

  void _goTo(Offset place) {
    // A tap on a moving ruler only stops it.
    if (_isCaught) return;
    final steps = _steps;
    final line = (_place.value + _lines.linesIn(_lines.wayOf(place))).round();
    final value = steps.at(line.clamp(0, steps.count));
    if (value == widget.value) return;
    widget.onChangeStart?.call(widget.value);
    RawHaptics.of(context).selectionChanged?.call();
    widget.onChanged?.call(value);
    widget.onChangeEnd?.call(value);
  }

  /// Follows a mouse wheel, unless that scrolls the page.
  void _scroll(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    var Offset(:dx, :dy) = event.scrollDelta;
    if (event.kind == PointerDeviceKind.mouse &&
        HardwareKeyboard.instance.isShiftPressed) {
      (dx, dy) = (dy, dx);
    }
    final double way;
    if (dx.abs() > dy.abs()) {
      way = -dx;
    } else if (Scrollable.maybeOf(context, axis: Axis.vertical) == null) {
      way = _lines.isMirrored ? dy : -dy;
    } else {
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _start(isDragged: false);
      _move(way);
      _wheel = Timer(const Duration(milliseconds: 120), _letGo);
    });
  }

  @override
  Widget build(BuildContext context) {
    final StyledRulerPicker(:value, :min, :max, :step, :majorEvery) = widget;
    final steps = _steps;
    final base = BaseLook.of(context), direction = Directionality.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final format = widget.valueFormat ?? const RawChartValueFormat();
    String write(double value) => format.format(value, words);
    Style boxIn(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.symmetric(vertical: 4),
        shape: base.corners(),
        motion: base.motion,
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.rulerPicker,
      own: widget.style,
      states: states,
    );
    final place = boxIn({if (!isEnabled) WidgetState.disabled});
    _motion = place.motion;
    _lines
      ..count = steps.count
      ..majorEvery = majorEvery
      ..isMirrored = direction == TextDirection.rtl;
    return Place(
      look: place,
      usualWidth: Place.fieldWidth,
      child: RawValueHandle(
        value: value.clamp(min, max),
        onChanged: widget.onChanged,
        min: min,
        max: max,
        step: step,
        pageStep: step * majorEvery,
        clampValue: steps.closestTo,
        dragging: _isDragged,
        onChangeStart: _startAgain,
        onChangeEnd: widget.onChangeEnd,
        semanticLabel: widget.semanticLabel,
        semanticFormatterCallback: write,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        minimumSize: Size.zero,
        builder: (context, states) {
          final box = boxIn(states), inner = base.inside(box);
          final longStates = {...states, WidgetState.selected};
          final short = _tickIn(context, inner, states);
          final long = _tickIn(context, inner, longStates);
          final label = _labelIn(context, inner, states);
          if (_lines.width == 0) {
            // The first numbers are built before anything is measured.
            final Style(:width, :margin) = majorEvery == 1 ? long : short;
            _lines.spacing = math.max(
              1,
              (width ?? 0) + (margin?.resolve(direction).horizontal ?? 0),
            );
          }
          return Listener(
            onPointerSignal: isEnabled ? _scroll : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: isEnabled
                  ? (details) => _goTo(details.globalPosition)
                  : null,
              onHorizontalDragDown: isEnabled ? (_) => _catch() : null,
              onHorizontalDragStart: isEnabled ? (_) => _start() : null,
              onHorizontalDragUpdate: isEnabled
                  ? (details) => _move(details.delta.dx)
                  : null,
              onHorizontalDragEnd: isEnabled
                  ? (details) => _letGo(
                      _lines.linesIn(-details.velocity.pixelsPerSecond.dx),
                    )
                  : null,
              onHorizontalDragCancel: isEnabled ? _letGo : null,
              child: ExcludeSemantics(
                child: Part(
                  look: lookInside(box, isWide: true),
                  states: states,
                  child: SoftEnds(
                    length: 0.15,
                    child: RulerScale(
                      lines: _lines,
                      short: Copies(
                        look: short,
                        states: states,
                        spread: _lines.spreadShort,
                      ),
                      long: Copies(
                        look: long,
                        states: longStates,
                        spread: _lines.spreadLong,
                      ),
                      labelAt: (index) => Part(
                        look: label,
                        states: states,
                        appears: false,
                        child: Text(
                          write(steps.at(index)),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                      indicator: Part(
                        look: _indicatorIn(context, inner, states),
                        states: states,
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

  Style _tickIn(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      lookOf(
        context,
        base: base,
        plain: Style(
          width: 2,
          height: 12,
          margin: const EdgeInsets.all(4),
          color: base.tint(0.3),
          shape: const StadiumBorder(),
          motion: base.motion,
          selected: Style(height: 24, color: base.tint(0.5)),
        ),
        part: (theme) => theme.rulerTick,
        own: widget.tickStyle,
        states: states,
      );

  Style _labelIn(
    BuildContext context,
    BaseLook base,
    Set<WidgetState> states,
  ) => lookOf(
    context,
    base: base,
    plain: Style(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      textStyle: TextStyle(fontSize: 13, color: base.tint(0.7)),
      motion: base.motion,
    ),
    part: (theme) => theme.rulerLabel,
    own: widget.labelStyle,
    states: states,
  );

  Style _indicatorIn(
    BuildContext context,
    BaseLook base,
    Set<WidgetState> states,
  ) => lookOf(
    context,
    base: base,
    plain: Style(
      width: 3,
      height: 32,
      // Its focus ring needs that.
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: base.accentLine,
      shape: const StadiumBorder(),
      motion: base.motion,
      hovered: const Style(scale: 1.1),
      pressed: const Style(scale: 1.2),
      focused: base.focusRing,
    ),
    part: (theme) => theme.rulerIndicator,
    own: widget.indicatorStyle,
    states: states,
  );
}
