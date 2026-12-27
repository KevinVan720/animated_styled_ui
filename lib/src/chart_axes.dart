import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_places.dart';
import 'package:animated_styled_ui/src/chart_readout.dart';
import 'package:animated_styled_ui/src/chart_ticks.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// How much space the texts at the sides of a chart need.
class AxisSpace {
  /// Finds out how large the texts are.
  AxisSpace(
    this._looks, {
    required this.hasLabels,
    required this.hasButton,
    this.hasNumbers = true,
    this.hasBands = false,
    this.hasTitles = (false, false),
  }) : _line = _looks.sizeOf('0').height;

  final ChartLooks _looks;

  /// Whether there is a text at the bottom.
  final bool hasLabels;

  /// Whether there is a button in the corner at the bottom.
  final bool hasButton;

  /// Whether the texts at the start are at lines, and not in the middle between
  /// them.
  final bool hasNumbers;

  /// Whether each number has its own band. Otherwise, there can be a dot around
  /// a point at the edge.
  final bool hasBands;

  /// Whether the numbers at the bottom and those at the start have a title.
  final (bool, bool) hasTitles;

  /// How high one line of text is.
  final double _line;

  /// The space between the texts and the chart.
  static const gap = 8.0;

  double get _half => hasNumbers ? _line / 2 : 0;
  double get _top => hasTitles.$2 ? _half + _line + gap / 2 : _half;
  double get _bottom => [
    _half,
    if (hasLabels) gap + _line + (hasTitles.$1 ? _line + gap / 2 : 0),
    // The button is beside the texts.
    if (hasButton) gap + _line / 2 + InnerButton.size / 2,
  ].reduce(max);

  /// How far the button is from the bottom. It is beside the texts there, so a
  /// title is below it.
  double get belowButton =>
      max(0, _bottom - gap - _line / 2 - InnerButton.size / 2);

  /// The space around a chart that is this wide, with these [labels] at the
  /// start. If they don't fit at all, there is none for them.
  EdgeInsetsDirectional around(
    Iterable<String> labels, {
    required double width,
  }) {
    // The button is below the chart, and beside the texts there.
    final least = hasButton && hasLabels ? InnerButton.size : 0.0;
    final widest = _looks.widestOf(labels).ceilToDouble() + gap;
    return EdgeInsetsDirectional.only(
      start: widest == gap || widest > width / 2 ? least : max(least, widest),
      top: _top,
      end: hasBands ? 0 : 5,
      bottom: _bottom,
    );
  }

  /// How many numbers should be above each other in a chart that is this high.
  int ticksIn(double height) =>
      ((height - _top - _bottom) / max(40, _line * 2.2)).floor().clamp(1, 6);
}

/// Where everything in a chart is at one moment.
@immutable
class _Plot {
  const _Plot({
    required this.canMove,
    required this.marks,
    required this.x,
    required this.y,
    required this.space,
  });

  /// Whether it can go to other places. Otherwise, it is there at once, and
  /// only the old marks fade into the new ones.
  final bool canMove;

  /// The box with all marks.
  final Style marks;

  /// Where something can be written below the marks, and beside them.
  final AxisPlaces x, y;

  /// The space around the marks.
  final EdgeInsetsDirectional space;

  _Plot withMarks(StylePainter painter) => _Plot(
    canMove: canMove,
    marks: marks.merge(Style(painter: painter)),
    x: x,
    y: y,
    space: space,
  );

  static _Plot between(_Plot from, _Plot to, double t) => _Plot(
    canMove: to.canMove,
    marks: Style.lerp(from.marks, to.marks, t),
    x: to.canMove ? from.x.moveTo(to.x, t) : to.x,
    y: to.canMove ? from.y.moveTo(to.y, t) : to.y,
    space: to.canMove
        ? EdgeInsetsDirectional.lerp(from.space, to.space, t)!
        : to.space,
  );

  @override
  bool operator ==(Object other) =>
      other is _Plot &&
      other.canMove == canMove &&
      other.marks == marks &&
      other.x == x &&
      other.y == y &&
      other.space == space;

  @override
  int get hashCode => Object.hash(canMove, marks, x, y, space);
}

/// A chart with texts at its sides, and lines behind its marks.
///
/// All of it moves together. So a mark is always where the texts beside it say,
/// also if somebody changes their mind on the way.
class ChartAxes extends StatelessWidget {
  /// Creates what is in a chart.
  const ChartAxes({
    super.key,
    required this.looks,
    required this.size,
    required this.space,
    this.x = AxisTexts.none,
    this.y = AxisTexts.none,
    this.xTitle,
    this.yTitle,
    this.hasLines = (false, false),
    this.hasZeroLine = false,
    this.picked,
    this.isPicked = false,
    required this.marks,
    this.marksBefore,
    this.marksStyle,
    this.emptyText,
    this.readout,
    this.readoutAt,
    this.readoutGap = 12,
    required this.isFocused,
  });

  /// What it looks like.
  final ChartLooks looks;

  /// How large all of it is, or will be soon. This decides which texts have
  /// enough space.
  final Size size;

  /// The space around the marks in there.
  final EdgeInsetsDirectional space;

  /// What is written below the chart, and beside it.
  final AxisTexts x, y;

  /// What the numbers at the bottom and at the start are. The first one is at
  /// their end, and the other one above them.
  final String? xTitle, yTitle;

  /// Whether there is a line at each place of [x], and at each place of [y].
  final (bool, bool) hasLines;

  /// Whether the line at the number 0 is stronger than the others.
  final bool hasZeroLine;

  /// Where a line goes up that shows the place that somebody points at.
  final double? picked;

  /// Whether somebody points at anything.
  final bool isPicked;

  /// What is drawn.
  final StylePainter marks;

  /// What was drawn before anything was there, if it should come from
  /// somewhere.
  final StylePainter? marksBefore;

  /// The style of the box in which it is drawn.
  final Style? marksStyle;

  /// What is in the middle, if nothing is drawn.
  final String? emptyText;

  /// What there is to say about the place that somebody points at.
  final ReadoutText? readout;

  /// How far that is from the start and from the bottom, from 0 to 1. If only
  /// one of them matters, it is at the top.
  final (double, double)? readoutAt;

  /// The space between that place and what there is to say.
  final double readoutGap;

  /// Whether the chart has the focus.
  final bool isFocused;

  static Widget _onTop(BuildContext context, List<Widget> children) =>
      Stack(fit: StackFit.expand, children: children);

  @override
  Widget build(BuildContext context) {
    // What follows a finger or a mouse has to be fast.
    final motion = motionIn(
      context,
      (isPicked ? looks.line.motion : looks.motion) ??
          const StyleMotion.spring(),
    );
    final plot = _Plot(
      canMove: canSlide(context),
      marks: (marksStyle ?? const Style()).merge(Style(painter: marks)),
      x: x.places,
      y: y.places,
      space: space,
    );
    return Morphing(
      value: plot,
      from: switch (marksBefore) {
        final before? => plot.withMarks(before),
        null => null,
      },
      between: _Plot.between,
      motion: motion,
      builder: (context, now) => _content(context, now, motion),
    );
  }

  Widget _content(
    BuildContext context,
    ValueListenable<_Plot> now,
    StyleMotion motion,
  ) {
    // If there isn't enough space, these are smaller, and nothing sticks out.
    Widget box(
      Style Function(EdgeInsetsDirectional space) look,
      Widget child,
    ) => ListenableBuilder(
      listenable: now,
      builder: (context, child) =>
          MovingBox(style: look(now.value.space).merge(_isThere), child: child),
      child: child,
    );

    Widget line(Axis axis, Style look) => Part(
      look: axis == Axis.vertical
          ? look
          : look.merge(Style(width: look.height, height: look.width)),
    );
    Widget grid(Axis axis, AxisTexts texts) => _ticks(
      now,
      axis: axis,
      motion: motion,
      overhang: max(looks.line.height ?? 1, looks.zeroLine.height ?? 1),
      children: {
        for (final key in texts.places.at.keys)
          key: line(
            axis,
            hasZeroLine && key == AxisTexts.zero ? looks.zeroLine : looks.line,
          ),
      },
    );

    return ChartRing(
      looks: looks,
      isFocused: isFocused,
      child: Stack(
        fit: StackFit.expand,
        children: [
          box(
            (space) => Style(padding: space),
            Stack(
              fit: StackFit.expand,
              children: [
                if (hasLines.$2) grid(Axis.vertical, y),
                if (hasLines.$1) grid(Axis.horizontal, x),
                ComeAndGo(
                  motion: motion,
                  builder: _onTop,
                  children: [
                    if (picked case final picked?)
                      MovingBox(
                        key: const PartKey('picked'),
                        style: Style(
                          offsetFraction: switch (Directionality.of(context)) {
                            TextDirection.ltr => Offset(picked - 0.5, 0),
                            TextDirection.rtl => Offset(0.5 - picked, 0),
                          },
                          motion: steady(slideIn(context, motion)),
                        ),
                        child: Center(
                          child: line(Axis.horizontal, looks.pickedLine),
                        ),
                      ),
                  ],
                ),
                ListenableBuilder(
                  listenable: now,
                  builder: (context, _) =>
                      Part(look: now.value.marks.merge(_isThere)),
                ),
                ComeAndGo(
                  motion: looks.motion,
                  builder: _onTop,
                  children: [
                    if (emptyText case final text?)
                      Center(
                        key: const PartKey('empty'),
                        child: Part(
                          look: looks.label,
                          child: Text(text, textAlign: TextAlign.center),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          box(
            (space) => Style(
              width: max(0, space.start - AxisSpace.gap),
              padding: EdgeInsets.only(top: space.top, bottom: space.bottom),
              selfAlignment: AlignmentDirectional.centerStart,
            ),
            _atStart(now, motion),
          ),
          box(
            (space) => Style(
              height: max(0, space.bottom - AxisSpace.gap),
              padding: EdgeInsetsDirectional.only(
                start: space.start,
                end: space.end,
              ),
              selfAlignment: Alignment.bottomCenter,
            ),
            _atBottom(now, motion),
          ),
          ComeAndGo(
            motion: looks.motion,
            builder: _onTop,
            children: [
              if (yTitle case final title?)
                _title(title, AlignmentDirectional.topStart),
              if (xTitle case final title?)
                Padding(
                  key: const PartKey('x'),
                  padding: EdgeInsetsDirectional.only(
                    start: space.start,
                    end: space.end,
                  ),
                  child: _title(title, AlignmentDirectional.bottomEnd),
                ),
            ],
          ),
          ChartReadout(
            looks: looks,
            at: readoutAt,
            space: space,
            gap: readoutGap,
            text: readout,
          ),
        ],
      ),
    );
  }

  /// For a box that doesn't move by itself, because it follows something.
  static const _isThere = Style(motion: StyleMotion.none);

  Widget _ticks(
    ValueListenable<_Plot> now, {
    required Axis axis,
    required StyleMotion motion,
    AlignmentGeometry alignment = Alignment.center,
    bool staysInside = false,
    double overhang = 1,
    required Map<Object, Widget> children,
  }) => ChartTicks(
    clock: now,
    places: () => axis == Axis.vertical ? now.value.y : now.value.x,
    axis: axis,
    motion: motion,
    alignment: alignment,
    staysInside: staysInside,
    overhang: overhang,
    children: children,
  );

  Widget _title(String text, AlignmentDirectional place) => Align(
    key: PartKey(place),
    alignment: place,
    child: Part(
      look: looks.label,
      child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  );

  Widget _text(String text, {bool isCut = false}) => Part(
    look: looks.label,
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: isCut ? TextOverflow.ellipsis : TextOverflow.visible,
    ),
  );

  /// The texts beside the chart, but only as many as fit there. There are none
  /// if they are too wide.
  Widget _atStart(ValueListenable<_Plot> now, StyleMotion motion) {
    final AxisTexts(:places, :texts) = y;
    final height = size.height - space.vertical;
    final hasSpace =
        looks.widestOf(texts.values) <= space.start - AxisSpace.gap;
    final half = looks.sizeOf('0').height / 2;
    final step = RawScaleTick.labelStep([
      for (final key in texts.keys)
        (places.at[key]! * height - half, places.at[key]! * height + half),
    ]);
    return _ticks(
      now,
      axis: Axis.vertical,
      motion: motion,
      alignment: AlignmentDirectional.centerEnd,
      overhang: half,
      children: {
        for (final (i, MapEntry(:key, :value)) in texts.entries.indexed)
          if (hasSpace && i % step == 0) key: _text(value),
      },
    );
  }

  /// The texts below the chart, but only as many as fit there.
  Widget _atBottom(ValueListenable<_Plot> now, StyleMotion motion) {
    final AxisTexts(:places, :texts) = x;
    final width = max(0.0, size.width - space.horizontal);
    final wanted = [for (final text in texts.values) looks.sizeOf(text).width];
    (double, double) around(double place, double own) {
      final half = min(own, width) / 2;
      final shift = ChartTicks.shiftAt(place, half: half, width: width);
      final middle = place * width + shift;
      return (middle - half, middle + half);
    }

    final step = RawScaleTick.labelStep([
      for (final (i, key) in texts.keys.indexed)
        around(places.at[key]!, wanted[i]),
    ], gap: 1.5 * AxisSpace.gap);
    return _ticks(
      now,
      axis: Axis.horizontal,
      motion: motion,
      alignment: Alignment.topCenter,
      staysInside: true,
      children: {
        for (final (i, MapEntry(:key, :value)) in texts.entries.indexed)
          if (i % step == 0) key: _text(value, isCut: wanted[i] > width),
      },
    );
  }
}
