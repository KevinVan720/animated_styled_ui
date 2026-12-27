import 'dart:math' show max;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// What is written at one side of a chart, and where. What is below it counts
/// from the start, and what is beside it from the bottom.
@immutable
class AxisTexts {
  /// Creates some [texts] at some of these [places], with the same keys.
  const AxisTexts(this.places, this.texts);

  /// About [count] numbers of a [scale]. The function [placeOf] says where a
  /// number is, if that isn't its place on the scale.
  factory AxisTexts.numbers(
    RawLinearScale scale,
    RawWidgetsLocalizations words, {
    required RawChartValueFormat format,
    required int count,
    double Function(double value)? placeOf,
  }) {
    final RawLinearScale(:min, :max) = scale;
    final place = placeOf ?? scale.map;
    final ticks = format.labelTicks(scale.ticks(words, count: count), words);
    // If a format rounds its numbers, two of them can look the same.
    final names = keysOf([for (final tick in ticks) tick.label]);
    final keys = [
      for (final (i, tick) in ticks.indexed) tick.value == 0 ? zero : names[i],
    ];
    final unit = (place(max) - place(min)) / (max - min);
    return AxisTexts(
      AxisPlaces({
        for (final (i, key) in keys.indexed) key: place(ticks[i].value),
      }, unit: unit > 0 && unit.isFinite ? unit : 1),
      {for (final (i, key) in keys.indexed) key: ticks[i].label},
    );
  }

  /// The key of the number 0, also if it is written in another way.
  static const zero = 0;

  /// Nothing.
  static const none = AxisTexts(AxisPlaces.none, {});

  /// All places at this side, from 0 to 1.
  final AxisPlaces places;

  /// The texts, in their order.
  final Map<Object, String> texts;
}

/// Lines or texts at some of the places of a chart.
///
/// They go along with these. So what is new comes from where it would have been
/// before, and what is gone goes to where it would be now. If a place is
/// somewhere else at once, because somebody wants less motion, then the old
/// ones fade into the new ones.
class ChartTicks extends StatefulWidget {
  /// Creates something at the places with these keys.
  const ChartTicks({
    super.key,
    required this.clock,
    required this.places,
    required this.axis,
    required this.motion,
    this.alignment = Alignment.center,
    this.staysInside = false,
    this.overhang = 1,
    required this.children,
  });

  /// Tells when something is at another place.
  final Listenable clock;

  /// Finds out where everything at this side of the chart is now.
  final AxisPlaces Function() places;

  /// Whether they are beside or above each other. The middle of each of them is
  /// at its place, counted from the start or from the bottom.
  final Axis axis;

  /// How they appear and go away.
  final StyleMotion motion;

  /// Where they are in the other direction.
  final AlignmentGeometry alignment;

  /// Whether something at the edge of the chart is beside its place, if it
  /// would stick out there. See [shiftAt].
  final bool staysInside;

  /// How far something at the edge of the chart can stick out.
  final double overhang;

  /// What there is, with the keys of its places.
  final Map<Object, Widget> children;

  /// How far the middle of a text has to be away from its [place], so that all
  /// of it is in a chart with this [width]. The text is twice the [half] wide.
  static double shiftAt(
    double place, {
    required double half,
    required double width,
  }) => max(0.0, half - place * width) - max(0.0, half - (1 - place) * width);

  @override
  State<ChartTicks> createState() => _ChartTicksState();
}

/// Something that is there, or still on its way out.
class _Tick {
  _Tick(this.key, {required this.isNew});

  Object key;

  /// Where it is now, and the places in the chart that it is between.
  late double place;
  late Mix<double> goals;
  late Widget child;

  /// Whether it hasn't been there from the start.
  final bool isNew;
  bool isGone = false;
}

class _ChartTicksState extends State<ChartTicks> {
  final _ticks = <_Tick>[];

  @override
  void initState() {
    super.initState();
    widget.clock.addListener(_follow);
    for (final MapEntry(:key, value: child) in widget.children.entries) {
      _ticks.add(_Tick(key, isNew: false)..child = child);
    }
    _follow();
  }

  @override
  void didUpdateWidget(ChartTicks oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clock != oldWidget.clock) {
      oldWidget.clock.removeListener(_follow);
      widget.clock.addListener(_follow);
    }
    final children = widget.children, at = widget.places().at;
    final last = <Object, _Tick>{};
    for (final tick in _ticks) {
      final place = at[tick.key];
      // Nothing jumps. If it seems so, then this is another one with the same
      // name.
      final isThere = place != null && (place - tick.place).abs() < 1e-6;
      if (!isThere) tick.key = (gone: tick.key);
      tick.isGone = !children.containsKey(tick.key);
      if (!tick.isGone) last[tick.key] = tick;
    }
    for (final MapEntry(:key, value: child) in children.entries) {
      final tick = last[key] ?? _Tick(key, isNew: true);
      if (!last.containsKey(key)) _ticks.add(tick);
      tick.child = child;
    }
    _follow();
  }

  /// Goes along with the places. What isn't at any of them stays where it is.
  void _follow() {
    final places = widget.places();
    for (final tick in _ticks) {
      if (places.at[tick.key] case final place?) {
        tick
          ..place = place
          ..goals = places.goalsOf(tick.key);
      }
    }
  }

  @override
  void dispose() {
    widget.clock.removeListener(_follow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ChartTicks(:clock, :motion, :overhang) = widget;
    // Each box is only as large as what is in it. Otherwise, it would drag
    // behind a chart that gets larger while it appears.
    final boxes = {
      for (final tick in _ticks)
        tick: MovingBox(
          style: Style(motion: motion, hidden: const Style(opacity: 0)),
          startsHidden: tick.isNew,
          hidden: tick.isGone,
          onEnd: () {
            if (tick.isGone) setState(() => _ticks.remove(tick));
          },
          child: tick.child,
        ),
    };
    final direction = Directionality.of(context);
    return ClipRect(
      clipper: _Around(overhang),
      child: ListenableBuilder(
        listenable: clock,
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            for (final MapEntry(key: tick, value: box) in boxes.entries)
              CustomSingleChildLayout(
                key: ObjectKey(tick),
                delegate: _AtPlace(
                  tick.place,
                  goals: widget.staysInside ? tick.goals : null,
                  axis: widget.axis,
                  alignment: widget.alignment.resolve(direction),
                  direction: direction,
                ),
                child: box,
              ),
          ],
        ),
      ),
    );
  }
}

/// Puts the middle of something at a [place] in the chart.
class _AtPlace extends SingleChildLayoutDelegate {
  const _AtPlace(
    this.place, {
    required this.goals,
    required this.axis,
    required this.alignment,
    required this.direction,
  });

  final double place;

  /// The places from which it has to be away as far as it needs. On the way
  /// from one to another, that changes steadily.
  final Mix<double>? goals;
  final Axis axis;
  final Alignment alignment;
  final TextDirection direction;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final Offset(:dx, :dy) = alignment.alongOffset(size - child as Offset);
    if (axis == Axis.vertical) {
      return Offset(dx, (1 - place) * size.height - child.height / 2);
    }
    final half = child.width / 2, width = size.width;
    final shift = goals?.sum(
      (goal) => ChartTicks.shiftAt(goal, half: half, width: width),
    );
    final fromStart = place * width + (shift ?? 0);
    return Offset(switch (direction) {
      TextDirection.ltr => fromStart - half,
      TextDirection.rtl => width - fromStart - half,
    }, dy);
  }

  @override
  bool shouldRelayout(_AtPlace oldDelegate) =>
      oldDelegate.place != place ||
      oldDelegate.goals != goals ||
      oldDelegate.axis != axis ||
      oldDelegate.alignment != alignment ||
      oldDelegate.direction != direction;
}

/// A box with some space around it.
class _Around extends CustomClipper<Rect> {
  const _Around(this.space);

  final double space;

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(space);

  @override
  bool shouldReclip(_Around oldClipper) => oldClipper.space != space;
}
