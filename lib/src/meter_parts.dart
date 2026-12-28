import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/chart.dart';
import 'package:animated_styled_ui/src/chart_frame.dart';
import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/meter.dart';
import 'package:animated_styled_ui/src/filled_bar.dart';
import 'package:animated_styled_ui/src/flowing.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/meters.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The content of a [StyledMeter.parts].
class MeterParts extends StatelessWidget {
  /// Creates the content of this [meter].
  const MeterParts(this.meter, {super.key});

  /// What it shows.
  final StyledMeter meter;

  /// How much there is to see of a part while somebody points at another one.
  static const _faded = 0.3;

  @override
  Widget build(BuildContext context) {
    final StyledMeter(:labelText, :semanticLabel, :total, :freeLabel) = meter;
    final parts = [
      for (final RawMeterPart(:label, :value, :color) in meter.parts!)
        RawMeterPart(label, known(value) ?? 0, color: color),
    ];
    final keys = keysOf([for (final part in parts) part.label]);
    final words = RawWidgetsLocalizations.of(context);
    String textOf(double value) =>
        meter.valueFormat?.format(value, words) ?? words.formatDecimal(value);
    return SeriesColors(
      keys: keys,
      builder: (context, colors) => RawPartsMeter(
        parts: parts,
        total: known(total),
        freeLabel: freeLabel,
        formatValue: textOf,
        semanticLabel: semanticLabel ?? labelText ?? '',
        onActivePartChanged: meter.onActivePartChanged,
        // The parts move by themselves.
        motion: RawMotion.none,
        builder: (context, details) =>
            _build(context, details, keys, colors, textOf),
      ),
    );
  }

  Widget _build(
    BuildContext context,
    RawPartsMeterDetails details,
    List<Object> keys,
    List<int> colors,
    String Function(double value) textOf,
  ) {
    final base = BaseLook.of(context);
    final RawPartsMeterDetails(:parts, :free, :active, :activePart) = details;
    Style fillOf(Color color, {bool isPicked = false}) => lookOf(
      context,
      base: base,
      plain: FilledBar.plainFill(base, color),
      part: (theme) => switch (theme.meterFill) {
        final style? => withoutColors(style),
        null => null,
      },
      own: meter.fillStyle,
      states: {if (isPicked) WidgetState.hovered},
      answersTo: answersToPress,
    );
    final track = lookOf(
      context,
      base: base,
      plain: FilledBar.plainTrack(
        base,
        fillOf(base.accent),
      ).merge(Style(height: 10, focused: base.focusRing)),
      part: (theme) => theme.meter,
      own: meter.style,
      states: {
        if (details.states.contains(WidgetState.focused)) WidgetState.focused,
      },
    );
    final motion = active == null ? track.motion : base.motion;
    final looks = [
      for (final (i, part) in parts.indexed)
        fillOf(
          part.color ?? base.chartColors[colors[i] % base.chartColors.length],
          isPicked: i == active,
        ),
    ];
    final painter = _PartsPainter(
      canMove: canSlide(context),
      marks: [
        for (final (i, look) in looks.indexed)
          SeriesMarks(
            key: keys[i],
            look: boxOf(look).merge(
              Style(
                margin: look.margin,
                opacity: active == null || active == i
                    ? null
                    : _faded * (look.opacity ?? 1),
              ),
            ),
            there: parts[i].share > 0 ? 1 : 0,
            marks: [(share: parts[i].share, away: 0)],
          ),
      ],
    );
    final MeterTexts(:label, :value) = MeterTexts.of(
      context,
      style: meter.labelStyle,
      motion: track.motion,
    );
    // If their names aren't there, the first line is about the one that
    // somebody points at. So it always needs its space, unless the app says all
    // of that somewhere else.
    final picked = meter.legend ? null : activePart;
    final hasLine =
        meter.labelText != null || !meter.legend && meter.valueText != '';
    final name = hasLine ? picked?.label ?? meter.labelText ?? '' : null;
    final sum = parts.fold(0.0, (sum, part) => sum + part.value);
    return Place(
      look: track,
      usualWidth: Place.fieldWidth,
      hasContent: false,
      child: ComeAndGo(
        children: [
          if (name != null)
            MeterLine(
              key: const PartKey('texts'),
              label: label(name),
              value: value(
                picked?.valueText ?? meter.valueText ?? textOf(sum),
                order: picked?.value ?? sum,
              ),
            ),
          Part(
            key: const PartKey('bar'),
            look: lookInside(track, isWide: true),
            child: RawPartsMeterBar(
              child: CustomMultiChildLayout(
                delegate: _PartsLayout(painter, Directionality.of(context)),
                children: [
                  LayoutId(
                    id: #marks,
                    child: MarksBox(
                      marks: painter,
                      before: looks.any((look) => look.hidden != null)
                          ? painter.without({...keys})
                          : null,
                      motion: motion,
                    ),
                  ),
                  for (
                    var i = 0;
                    i < parts.length + (free == null ? 0 : 1);
                    i++
                  )
                    LayoutId(
                      id: i,
                      child: RawPartsMeterItem(
                        index: i,
                        child: const SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (meter.legend)
            Padding(
              key: const PartKey('legend'),
              padding: const EdgeInsets.only(top: _PartsLayout.reach),
              child: _legend(context, base, [
                for (final (i, part) in parts.indexed)
                  (key: keys[i], look: looks[i], part: part),
                if (free != null) (key: #free, look: track, part: free),
              ], active),
            ),
        ],
      ),
    );
  }

  /// The names of all parts below the bar.
  Widget _legend(
    BuildContext context,
    BaseLook base,
    List<({Object key, Style look, RawMeterPartDetails part})> entries,
    int? active,
  ) {
    final text = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(
          fontSize: 13,
          color: base.paleText,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        motion: base.motion,
      ),
      part: (theme) => theme.chartLabel,
      own: meter.labelStyle,
    );
    final letters = MediaQuery.textScalerOf(context)
        .scale(text.textStyle?.fontSize ?? 13);
    final size = (letters * 0.75).roundToDouble();
    return ComeAndGo(
      direction: Axis.horizontal,
      motion: base.slowMotion,
      builder: (context, children) =>
          Flowing(motion: base.slowMotion, children: children),
      children: [
        for (final (i, (:key, :look, :part)) in entries.indexed)
          RawPartsMeterItem(
            key: PartKey(key),
            index: i,
            child: Part(
              look: Style(
                padding: const EdgeInsetsDirectional.only(
                  end: 16,
                  top: 3,
                  bottom: 3,
                ),
                opacity: active == null || active == i ? 1 : 0.4,
                motion: base.motion,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Part(look: legendMark(base, look, size)),
                  Flexible(
                    // With large letters, both can need a line of their own.
                    child: Wrap(
                      spacing: 6,
                      children: [
                        Part(look: text, child: Text(part.label)),
                        Part(
                          look: text.merge(
                            Style(textStyle: TextStyle(color: base.ink)),
                          ),
                          child: Changing(
                            value: part.valueText,
                            order: part.value,
                            motion: base.slowMotion,
                            child: Text(part.valueText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// How much of the bar a part takes, and how far it is away from its place, both
/// as a part of its width.
typedef _Share = ({double share, double away});

/// The parts in the track, one after the other. Each one is a series whose only
/// mark is its share.
class _PartsPainter extends MarksPainter<_PartsPainter> {
  const _PartsPainter({required super.canMove, required this.marks});

  final List<SeriesMarks<_Share>> marks;

  /// The space between two of them, and how wide each one is at least. If there
  /// is very little of something, there is still something to see.
  static const _gap = 2.0, _least = 4.0;

  @override
  List<Object?> get parts => marks;

  @override
  _PartsPainter without(Set<Object> keys) => _PartsPainter(
    canMove: canMove,
    marks: [
      for (final part in marks) keys.contains(part.key) ? _empty(part) : part,
    ],
  );

  static SeriesMarks<_Share> _empty(SeriesMarks<_Share> part) => SeriesMarks(
    key: part.key,
    look: part.look,
    there: 0,
    marks: const [(share: 0, away: 0)],
  );

  @override
  _PartsPainter moveTo(_PartsPainter next, double t) {
    // Where each of them starts now.
    final starts = <Object, double>{};
    var start = 0.0;
    for (final part in marks) {
      final (:share, :away) = part.marks.single;
      starts[part.key] = start + away;
      start += share;
    }
    // In another order, they would start somewhere else. So they go from here to
    // there, and pass each other.
    start = 0;
    final now = <SeriesMarks<_Share>>[];
    for (final (a, b) in pairsOf(marks, next.marks, (one) => one.key)) {
      final from = a ?? _empty(b!), to = b ?? _empty(a!);
      final share = from.marks.single.share;
      final way = (starts[from.key] ?? start) - start;
      now.add(
        from.moveTo(to, t, [
          (
            share: between(share, to.marks.single.share, t),
            away: way * (1 - t),
          ),
        ]),
      );
      start += share;
    }
    return _PartsPainter(canMove: true, marks: now);
  }

  /// How wide each part is, with the space after it, and in the end what is
  /// left. All of them together are the [width].
  List<double> _widthsIn(double width) {
    double sumOf(Iterable<double> all) => all.fold(0, (sum, it) => sum + it);
    final shares = [
      for (final part in marks) max(0.0, part.marks.single.share),
    ];
    final own = [
      for (final share in [...shares, max(0.0, 1 - sumOf(shares))])
        share * width,
    ];
    final least = [
      for (final part in marks)
        (_least + _gap + (part.look.margin?.horizontal ?? 0)) *
            part.there.clamp(0, 1),
      min(own.last, _least + _gap),
    ];
    final missing = sumOf([
      for (final (i, it) in own.indexed) max(0, least[i] - it),
    ]);
    final free = sumOf([
      for (final (i, it) in own.indexed) max(0, it - least[i]),
    ]);
    if (missing > free) {
      // There are too many of them.
      final all = sumOf(least);
      return [for (final it in least) it * width / all];
    }
    return [
      for (final (i, it) in own.indexed)
        it <= least[i]
            ? least[i]
            : least[i] + (it - least[i]) * (1 - missing / free),
    ];
  }

  /// Where they are in a bar of this [size], like that.
  List<Rect> placesIn(Size size, TextDirection? direction) {
    final places = <Rect>[];
    var start = 0.0;
    for (final (i, width) in _widthsIn(size.width).indexed) {
      final part = marks.elementAtOrNull(i)?.marks.single;
      final left = start + size.width * (part?.away ?? 0);
      places.add(
        Rect.fromLTWH(
          direction == TextDirection.rtl ? size.width - left - width : left,
          0,
          width,
          size.height,
        ),
      );
      start += width;
    }
    return places;
  }

  @override
  void paint(Canvas canvas, StyledBox box) {
    final StyledBox(:size, :textDirection) = box;
    if (size.isEmpty) return;
    final places = placesIn(size, textDirection);
    final isRtl = textDirection == TextDirection.rtl;
    Rect drawn(int i) {
      final Rect(:left, :right, :width) = places[i];
      final Style(:margin, :height) = marks[i].look;
      // There is no space after the one at the end of the bar.
      final after = isRtl ? left : size.width - right;
      final gap = max(0.0, min(_gap, min(after, width / 3)));
      final place = (margin ?? EdgeInsets.zero)
          .resolve(textDirection)
          .deflateRect(
            Rect.fromLTRB(
              isRtl ? left + gap : left,
              0,
              isRtl ? right : right - gap,
              size.height,
            ),
          );
      return height == null
          ? place
          : Rect.fromCenter(
              center: place.center,
              width: place.width,
              height: height,
            );
    }

    for (final only in MarkPart.besideOthers) {
      for (final (i, part) in marks.indexed) {
        final place = drawn(i);
        if (place.width <= 0 || place.height <= 0) continue;
        paintMark(
          canvas,
          place,
          part.look,
          direction: textDirection,
          only: only,
        );
      }
    }
  }
}

/// The bar, and where each part is in it. Without that, somebody who points at a
/// very small one would find the one next to it.
class _PartsLayout extends MultiChildLayoutDelegate {
  _PartsLayout(this.parts, this.direction);

  final _PartsPainter parts;
  final TextDirection direction;

  /// How far above and below the bar a pointer finds them, and how far below it
  /// their names are.
  static const reach = 6.0;

  @override
  void performLayout(Size size) {
    layoutChild(#marks, BoxConstraints.tight(size));
    for (final (i, place) in parts.placesIn(size, direction).indexed) {
      if (!hasChild(i)) continue;
      layoutChild(
        i,
        BoxConstraints.tightFor(
          width: place.width,
          height: place.height + 2 * reach,
        ),
      );
      positionChild(i, place.topLeft - const Offset(0, reach));
    }
  }

  @override
  bool shouldRelayout(_PartsLayout old) =>
      old.parts != parts || old.direction != direction;
}
