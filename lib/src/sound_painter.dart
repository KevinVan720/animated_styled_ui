import 'dart:math' show max, pi;

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// One bar of a sound. All of its numbers are from 0 to 1.
///
/// It is somewhere between the start and the end of the row, and its height
/// goes along with its level. The others say how much there is to see of it,
/// and whether anybody can have heard it. Before a recording is long enough for
/// the whole row, there are bars that still wait for something.
typedef SoundBar = ({double at, double level, double there, double isSound});

/// What has been recorded so far. It changes in each frame, so only the painter
/// follows it.
class Recorded extends ChangeNotifier {
  List<double> _levels = const [];
  double _shift = 0;

  /// Goes on to these [levels]. Since the last of them has come, all of them
  /// have moved by such a part of the space for a bar.
  void goOn(List<double> levels, double shift) {
    _levels = levels;
    _shift = shift;
    notifyListeners();
  }

  /// The first bar fades out at the start, while the last one grows at the end.
  List<SoundBar> _bars({required bool canMove}) => [
    for (final (index, level) in _levels.indexed)
      if (index == 0 && canMove)
        _bar(index, level, 1 - _shift)
      else if (index == _levels.length - 1 && canMove)
        _bar(index, level * _shift, _shift)
      else
        _bar(index, level, 1),
  ];

  SoundBar _bar(int index, double level, double there) => (
    at: (index + 0.5 - _shift) / _levels.length,
    level: level,
    there: there,
    isSound: _levels[index] > 0 ? 1 : 0,
  );
}

/// All bars of a sound, which are drawn at once.
///
/// Each of them can look like any box. If the look of them changes, or the
/// sound, they are on their way there like any other style.
class SoundPainter extends StylePainter {
  /// Creates the bars for some [levels].
  SoundPainter({
    required this.canMove,
    required List<double> levels,
    required this.played,
    required this.plain,
    required this.heard,
    required this.pixel,
  }) : _recorded = null,
       _share = null,
       _bars = [
         for (final (index, level) in levels.indexed)
           (
             at: (index + 0.5) / levels.length,
             level: level,
             there: 1,
             isSound: 1,
           ),
       ];

  /// Creates the bars of what is recorded right now.
  const SoundPainter.recording({
    required this.canMove,
    required Recorded this._recorded,
    required this.played,
    required this.plain,
    required this.heard,
    required this.pixel,
  }) : _bars = null,
       _share = null;

  const SoundPainter._between({
    required List<SoundBar> this._bars,
    required double this._share,
    required this.played,
    required this.plain,
    required this.heard,
    required this.pixel,
  }) : canMove = true,
       _recorded = null;

  /// Whether they can go to other places. If somebody wants less motion, the
  /// old ones fade into the new ones instead.
  final bool canMove;

  /// How much of the sound has been heard, from 0 to 1.
  final Glide played;

  /// What a bar looks like, and what it looks like once it has been heard. Both
  /// have a width.
  final Style plain, heard;

  /// The size of a pixel of the screen. The bars are at whole ones, so that they
  /// have sharp edges.
  final double pixel;

  final List<SoundBar>? _bars;
  final Recorded? _recorded;

  /// How much of the row a bar takes, while they are on their way to others.
  final double? _share;

  /// All bars from the start to the end.
  List<SoundBar> get bars => _bars ?? _recorded!._bars(canMove: canMove);

  @override
  void paint(Canvas canvas, StyledBox box) {
    final StyledBox(:size, :textDirection) = box;
    final bars = this.bars;
    if (size.isEmpty || bars.isEmpty) return;
    final direction = textDirection ?? TextDirection.ltr;
    final share = _share ?? 1 / bars.length, until = played.values.single;
    final marks = [
      for (final bar in bars)
        if (bar.there > 0)
          if (_lookOf(bar, (until - bar.at) / share + 0.5) case final look)
            (look, _placeOf(bar, look, size, direction), bar.there),
    ];
    for (final part in MarkPart.besideOthers) {
      for (final (look, rect, there) in marks) {
        canvas.save();
        _move(canvas, look, rect, direction);
        paintMark(
          canvas,
          rect,
          look,
          opacity: there,
          direction: direction,
          only: part,
        );
        canvas.restore();
      }
    }
  }

  /// What a [bar] looks like if such a [part] of it has been heard, or more than
  /// all of it.
  Style _lookOf(SoundBar bar, double part) =>
      switch (part.clamp(0.0, 1.0) * bar.isSound) {
        <= 0.001 => plain,
        >= 0.999 => heard,
        final part => Style.lerp(plain, heard, part),
      };

  Rect _placeOf(SoundBar bar, Style look, Size size, TextDirection direction) {
    double sharp(double place) => (place / pixel).roundToDouble() * pixel;
    final margin = (look.margin ?? EdgeInsets.zero).resolve(direction);
    final alignment = look.selfAlignment?.resolve(direction);
    final width = look.width!, space = max(0.0, size.height - margin.vertical);
    final least = (look.minHeight ?? width).clamp(0.0, space);
    final height = sharp(least + (space - least) * bar.level);
    final at = direction == TextDirection.ltr ? bar.at : 1 - bar.at;
    final left =
        at * size.width - (width + margin.horizontal) / 2 + margin.left;
    return Rect.fromLTWH(
      // What is recorded moves along slowly, so there it would tremble.
      _recorded == null ? sharp(left) : left,
      sharp(margin.top + (space - height) * (1 + (alignment?.y ?? 0)) / 2),
      width,
      height,
    );
  }

  /// Moves, turns and scales what is drawn in this [rect] like a box with this
  /// [look].
  static void _move(
    Canvas canvas,
    Style look,
    Rect rect,
    TextDirection direction,
  ) {
    final Style(:offset, :offsetFraction, :scale, :turns) = look;
    if ((offset, offsetFraction, scale, turns) == (null, null, null, null)) {
      return;
    }
    final Offset(:dx, :dy) = (look.transformAlignment ?? Alignment.center)
        .resolve(direction)
        .withinRect(rect);
    canvas
      ..translate(
        dx + (offset?.dx ?? 0) + (offsetFraction?.dx ?? 0) * rect.width,
        dy + (offset?.dy ?? 0) + (offsetFraction?.dy ?? 0) * rect.height,
      )
      ..rotate((turns ?? 0) * 2 * pi)
      ..scale(scale ?? 1)
      ..translate(-dx, -dy);
  }

  @override
  StylePainter? lerpTo(StylePainter next, double t) {
    if (next is! SoundPainter || !next.canMove) return null;
    final before = bars, after = next.bars;
    if (before.isEmpty || after.isEmpty) return next;
    return SoundPainter._between(
      bars: _barsBetween(before, after, t),
      share: between(
        _share ?? 1 / before.length,
        next._share ?? 1 / after.length,
        t,
      ),
      played: next.played,
      plain: Style.lerp(plain, next.plain, t),
      heard: Style.lerp(heard, next.heard, t),
      pixel: next.pixel,
    );
  }

  /// If there are more bars than before, some of them come out of the same one.
  /// If there are fewer, some of them turn into one.
  static List<SoundBar> _barsBetween(
    List<SoundBar> before,
    List<SoundBar> after,
    double t,
  ) {
    final most = max(before.length, after.length);
    SoundBar barOf(List<SoundBar> bars, int index) {
      final place = index * bars.length ~/ most;
      final bar = bars[place];
      final isFirst = index == 0 || (index - 1) * bars.length ~/ most != place;
      return isFirst
          ? bar
          : (at: bar.at, level: bar.level, there: 0, isSound: bar.isSound);
    }

    return [
      for (var index = 0; index < most; index++)
        if ((barOf(before, index), barOf(after, index)) case (final a, final b))
          (
            at: between(a.at, b.at, t),
            level: between(a.level, b.level, t),
            there: between(a.there, b.there, t),
            isSound: between(a.isSound, b.isSound, t),
          ),
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is SoundPainter &&
      other.canMove == canMove &&
      other.played == played &&
      other.plain == plain &&
      other.heard == heard &&
      other.pixel == pixel &&
      other._recorded == _recorded &&
      other._share == _share &&
      listEquals(other._bars, _bars);

  @override
  int get hashCode => Object.hash(
    canMove,
    played,
    plain,
    heard,
    pixel,
    _recorded,
    _share,
    _bars == null ? null : Object.hashAll(_bars),
  );
}
