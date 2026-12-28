import 'dart:math' show max;

import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/work_mark.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What has happened, one after the other.
///
/// ```dart
/// StyledTimeline(
///   entries: const [
///     StyledTimelineEntry(title: Text('Packed'), timeText: '10:00'),
///     StyledTimelineEntry(
///       title: Text('Delivered'),
///       timeText: '14:20',
///       tone: StyledTone.success,
///       child: Text('It is in front of your door.'),
///     ),
///   ],
/// )
/// ```
///
/// A new entry opens, and one that is gone closes. If they don't only come at
/// the end, give each of them a [StyledTimelineEntry.key].
class StyledTimeline extends StatelessWidget {
  /// Creates a list of what has happened.
  const StyledTimeline({
    super.key,
    this.markStyle,
    this.lineStyle,
    this.timeStyle,
    required this.entries,
  });

  /// What the mark of each entry looks like, on top of
  /// [StyledThemeData.timelineMark].
  final Style? markStyle;

  /// What the line from each mark to the next one looks like, on top of
  /// [StyledThemeData.timelineLine].
  final Style? lineStyle;

  /// What the times look like, on top of [StyledThemeData.timelineTime].
  final Style? timeStyle;

  /// What has happened.
  final List<StyledTimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final marks = [
      for (final entry in entries)
        switch (_workIn(entry.icon)) {
          final work? => _placeOf(context, work).merge(entry.markStyle),
          null => lookOf(
            context,
            base: base,
            plain: _plainMark(base, entry),
            part: (theme) => theme.timelineMark,
            own: markStyle?.merge(entry.markStyle) ?? entry.markStyle,
          ),
        },
    ];
    // All titles start at the same place.
    final widest = marks.fold(0.0, (most, mark) => max(most, mark.width ?? 0));
    // A line ends where the next mark is. The last entry has none.
    final nextMarks = [...marks.skip(1), ?marks.lastOrNull];
    final line = lookOf(
      context,
      base: base,
      plain: Style(
        width: 2,
        color: base.tint(0.14),
        shape: const StadiumBorder(),
        motion: base.slowMotion,
      ),
      part: (theme) => theme.timelineLine,
      own: lineStyle,
    );
    final time = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(fontSize: 12.5, color: base.tint(0.7)),
        motion: base.motion,
      ),
      part: (theme) => theme.timelineTime,
      own: timeStyle,
    );
    final slide = slideIn(context, base.slowMotion);
    final fontSize = lettersOf(context).fontSize ?? 14;
    return LimitedBox(
      maxWidth: Place.fieldWidth,
      child: ComeAndGo(
        children: [
          for (final (index, entry) in entries.indexed)
            Semantics(
              key: PartKey(entry.key ?? index),
              container: true,
              child: Gliding(
                places: [nextMarks[index].height ?? 0],
                motion: nextMarks[index].motion,
                builder: (context, nextMarkHeight) => _Entry(
                  nextMarkHeight: nextMarkHeight,
                  direction: Directionality.of(context),
                  letters:
                      MediaQuery.textScalerOf(context).scale(fontSize) * 0.7,
                  mark: ExcludeSemantics(
                    excluding: _workIn(entry.icon) == null,
                    child: MovingBox(
                      style: Style(width: widest, motion: slide),
                      child: Hug(
                        child: Part(
                          look: marks[index],
                          ground: base.inside(marks[index]).page,
                          child: Center(
                            child: ChangingChild(
                              given: entry.icon,
                              child: switch (entry.icon) {
                                final icon? => IconsLikeText(
                                  canGrow: false,
                                  child: icon,
                                ),
                                null => null,
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  line: MovingBox(
                    style: Style(
                      motion: motionIn(context, base.slowMotion),
                      hidden: const Style(opacity: 0),
                    ),
                    startsHidden: false,
                    hidden: index == entries.length - 1,
                    child: Part(look: line),
                  ),
                  child: MovingBox(
                    style: Style(
                      padding: EdgeInsets.only(
                        bottom: index == entries.length - 1 ? 0 : 20,
                      ),
                      motion: slide,
                    ),
                    child: ComeAndGo(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeyedSubtree(
                          key: const PartKey('title'),
                          child: entry.title,
                        ),
                        if (entry.timeText case final text?)
                          Part(
                            key: const PartKey('time'),
                            look: time,
                            child: ChangingText(text),
                          ),
                        if (entry.child case final child?)
                          Padding(
                            key: const PartKey('child'),
                            padding: const EdgeInsets.only(top: 8),
                            child: child,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(IterableProperty<StyledTimelineEntry>('entries', entries));
  }
}

/// One thing that has happened, in a [StyledTimeline].
@immutable
class StyledTimelineEntry with Diagnosticable {
  /// Creates an entry.
  const StyledTimelineEntry({
    this.key,
    required this.title,
    this.timeText,
    this.tone = StyledTone.neutral,
    this.icon,
    this.markStyle,
    this.child,
  });

  /// Says which entry this still is after others have come or gone. Without
  /// one, this is its place.
  final Key? key;

  /// What has happened, usually a [Text].
  final Widget title;

  /// When that was, written in the way that people read it.
  final String? timeText;

  /// What the entry is about. Its mark has the color of that.
  final StyledTone tone;

  /// What is in the mark, such as an [Icon]. Then the mark is larger.
  ///
  /// A [StyledWorkMark] is the mark itself, and only has its own look. It grows
  /// with the letters, and a screen reader says how that work stands.
  final Widget? icon;

  /// What only the mark of this entry looks like, on top of
  /// [StyledTimeline.markStyle].
  final Style? markStyle;

  /// What else there is to say, below the title and the time.
  final Widget? child;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Widget>('title', title))
      ..add(StringProperty('timeText', timeText, defaultValue: null))
      ..add(
        EnumProperty<StyledTone>(
          'tone',
          tone,
          defaultValue: StyledTone.neutral,
        ),
      );
  }
}

/// The mark of some work, if that is all that there is in an [icon].
StyledWorkMark? _workIn(Widget? icon) => switch (icon) {
  final StyledWorkMark work => work,
  KeyedSubtree(:final child) => _workIn(child),
  _ => null,
};

/// The mark of some [work] has a look of its own, so this is only its place.
Style _placeOf(BuildContext context, StyledWorkMark work) {
  final Size(:width, :height) = sizeOfWorkMark(context, work);
  return Style(
    width: width,
    height: height,
    shape: const CircleBorder(),
    motion: BaseLook.of(context).motion,
  );
}

Style _plainMark(BaseLook base, StyledTimelineEntry entry) {
  final StyledTimelineEntry(:tone, :icon) = entry;
  final isNeutral = tone == StyledTone.neutral;
  final color = base.toneColor(tone);
  if (icon == null) {
    return Style(
      width: 10,
      height: 10,
      color: isNeutral ? base.groove : color,
      shape: const CircleBorder(),
      motion: base.motion,
    );
  }
  final circle = Style(
    width: 28,
    height: 28,
    color: isNeutral ? base.tint(0.09) : color.withValues(alpha: 0.14),
    shape: const CircleBorder(),
    motion: base.motion,
  );
  return circle.merge(
    Style(
      textStyle: TextStyle(
        fontSize: 12,
        color: base.inside(circle).toneText(tone),
      ),
    ),
  );
}

/// A mark beside the first line of a text, with a line from there to the next
/// mark.
class _Entry extends MultiChildRenderObjectWidget {
  _Entry({
    required this.direction,
    required this.letters,
    required this.nextMarkHeight,
    required Widget mark,
    required Widget line,
    required Widget child,
  }) : super(children: [mark, line, child]);

  final TextDirection direction;

  /// How high the letters of the first line are.
  final double letters;

  /// How high the mark is where the line ends.
  final Glide nextMarkHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEntry(direction, letters, nextMarkHeight);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderEntry)
      ..direction = direction
      ..letters = letters
      ..nextMarkHeight = nextMarkHeight;
  }
}

class _EntryParentData extends ContainerBoxParentData<RenderBox> {}

typedef _Places = ({
  Size all,
  Offset mark,
  Size markSize,
  double nextMarkTop,
  Offset child,
  BoxConstraints spaceForChild,
});

class _RenderEntry extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EntryParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EntryParentData> {
  _RenderEntry(this._direction, this._letters, this._nextMarkHeight);

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  double _letters;
  set letters(double value) {
    if (value == _letters) return;
    _letters = value;
    markNeedsLayout();
  }

  Glide _nextMarkHeight;
  set nextMarkHeight(Glide value) {
    // It may have changed without telling it.
    markNeedsLayout();
    if (value == _nextMarkHeight) return;
    if (attached) _nextMarkHeight.removeListener(markNeedsLayout);
    _nextMarkHeight = value;
    if (attached) _nextMarkHeight.addListener(markNeedsLayout);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _nextMarkHeight.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _nextMarkHeight.removeListener(markNeedsLayout);
    super.detach();
  }

  /// The space between a mark and the text, and between a mark and the line.
  static const _gapBeside = 12.0, _gapAlong = 4.0;

  RenderBox get _mark => firstChild!;
  RenderBox get _line => childAfter(_mark)!;
  RenderBox get _child => lastChild!;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! _EntryParentData) {
      child.parentData = _EntryParentData();
    }
  }

  _Places _place(
    BoxConstraints constraints,
    ChildLayouter layout,
    ChildBaselineGetter baselineOf,
  ) {
    final width = constraints.maxWidth;
    final mark = layout(_mark, BoxConstraints(maxWidth: width));
    final start = mark.width + _gapBeside;
    final spaceForChild = BoxConstraints(maxWidth: max(0, width - start));
    final child = layout(_child, spaceForChild);
    final line = baselineOf(_child, spaceForChild, TextBaseline.alphabetic);
    // How far the middle of a mark is below that of the first letters, if both
    // start at the top. Whole pixels keep its edges sharp.
    double shift(double markHeight) => line == null
        ? 0
        : (markHeight / 2 - (line - _letters / 2)).roundToDouble();
    final top = max(0.0, shift(mark.height));
    final markTop = max(0.0, -shift(mark.height));
    final all = constraints.constrain(
      Size(width, max(top + child.height, markTop + mark.height)),
    );
    final isMirrored = _direction == TextDirection.rtl;
    return (
      all: all,
      mark: Offset(isMirrored ? width - mark.width : 0, markTop),
      markSize: mark,
      nextMarkTop: max(0, -shift(_nextMarkHeight.values.single)),
      child: Offset(isMirrored ? width - start - child.width : start, top),
      spaceForChild: spaceForChild,
    );
  }

  _Places _dry(BoxConstraints constraints) => _place(
    constraints,
    ChildLayoutHelper.dryLayoutChild,
    ChildLayoutHelper.getDryBaseline,
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) => _dry(constraints).all;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final places = _dry(constraints);
    final line = _child.getDryBaseline(places.spaceForChild, baseline);
    return line == null ? null : places.child.dy + line;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = _child.getDistanceToActualBaseline(baseline);
    return line == null
        ? null
        : (_child.parentData! as _EntryParentData).offset.dy + line;
  }

  @override
  void performLayout() {
    final places = _place(
      constraints,
      ChildLayoutHelper.layoutChild,
      ChildLayoutHelper.getBaseline,
    );
    final _Places(:all, :mark, :markSize, :nextMarkTop) = places;
    size = all;
    final start = mark.dy + markSize.height + _gapAlong;
    final end = all.height + nextMarkTop - _gapAlong;
    _line.layout(
      BoxConstraints(maxWidth: markSize.width)
          .tighten(height: max(0, end - start)),
      parentUsesSize: true,
    );
    (_mark.parentData! as _EntryParentData).offset = mark;
    (_child.parentData! as _EntryParentData).offset = places.child;
    (_line.parentData! as _EntryParentData).offset = Offset(
      mark.dx + (markSize.width - _line.size.width) / 2,
      start,
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _mark.getMinIntrinsicWidth(double.infinity) +
      _gapBeside +
      _child.getMinIntrinsicWidth(double.infinity);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _mark.getMaxIntrinsicWidth(double.infinity) +
      _gapBeside +
      _child.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _dry(BoxConstraints(maxWidth: width)).all.height;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
