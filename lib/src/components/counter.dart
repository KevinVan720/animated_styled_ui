import 'package:animated_styled_ui/src/in_text.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/other_side.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/scaled.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A number whose digits roll to the next one, such as a price, a score, or how
/// many people like something.
///
/// ```dart
/// StyledCounter(likes)
/// ```
///
/// It has the font of the texts around it, and stands on the same line. That is
/// also true in the middle of a text, in a [WidgetSpan]. With a [format], it can
/// have a unit:
///
/// ```dart
/// StyledCounter(
///   balance,
///   format: (value) => '${value.toStringAsFixed(2)} €',
///   style: const Style(textStyle: TextStyle(fontSize: 40)),
/// )
/// ```
///
/// Only the digits roll that change. All of them are equally wide, so nothing
/// beside them moves. The [Style.hidden] of the [style] says where a digit comes
/// from if the number goes up. The old one goes on to the other side, and if the
/// number goes down, it is the other way round:
///
/// ```dart
/// // Like the numbers on a real counter.
/// style: const Style(
///   clipBehavior: Clip.hardEdge,
///   hidden: Style(opacity: 1, offsetFraction: Offset(0, 1)),
/// )
/// ```
///
/// The number can also change in each frame, for a stopwatch or beside a slider.
/// Digits that nobody could follow don't roll then, they are just there.
///
/// If there is less space than the number needs, it gets smaller. A screen
/// reader reads all of it at once, and never a digit that is still on its way.
class StyledCounter extends StatefulWidget {
  /// Creates a number that rolls.
  const StyledCounter(
    this.value, {
    super.key,
    this.format,
    this.stagger = const Duration(milliseconds: 30),
    this.style,
  });

  /// The number.
  final num value;

  /// Writes the number, for example with a unit. Without this, it is written
  /// like everybody does in the language of the app.
  final String Function(num value)? format;

  /// How long each digit that changes waits for the one before it.
  final Duration stagger;

  /// What the box around the number looks like, on top of
  /// [StyledThemeData.counter].
  ///
  /// Its [Style.motion] is how the digits roll, and its [Style.hidden] is what
  /// one looks like before it comes. If the box has a color, no digit can be
  /// seen outside of it.
  final Style? style;

  @override
  State<StyledCounter> createState() => _StyledCounterState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<num>('value', value))
      ..add(
        ObjectFlagProperty<String Function(num value)?>.has('format', format),
      )
      ..add(DiagnosticsProperty<Duration>('stagger', stagger));
  }
}

class _StyledCounterState extends State<StyledCounter> {
  /// Digits, marks and whole words, which [RawCounter] counts in the same way.
  /// Those that only say in which direction a text goes don't count.
  static final _piece = RegExp(
    r'\p{L}[\p{L}\p{M}]*|[^\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]',
    unicode: true,
  );

  /// What there is now, and when each of it has changed. The last one comes
  /// first, because a number gets longer at its start.
  List<String> _pieces = const [];
  final _changedAt = <int, Duration>{};

  /// The places that change too fast to roll, and whether nothing else has
  /// changed the last time.
  final _fast = <int>{};
  bool _isFast = false;

  /// Finds out which places have changed. Nobody can follow a digit that
  /// changes again as [soon] as this.
  void _show(String text, {required Duration soon}) {
    final before = _pieces;
    _pieces = [..._piece.allMatches(text).map((match) => match[0]!)].reversed
        .toList();
    if (before.isEmpty || listEquals(before, _pieces)) return;
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final count = before.length > _pieces.length
        ? before.length
        : _pieces.length;
    _isFast = true;
    for (var place = 0; place < count; place++) {
      if (before.elementAtOrNull(place) == _pieces.elementAtOrNull(place)) {
        continue;
      }
      final last = _changedAt[place];
      _changedAt[place] = now;
      if (last != null && now - last < soon) {
        _fast.add(place);
      } else {
        _fast.remove(place);
        _isFast = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final StyledCounter(:value, :format, :stagger, :style) = widget;
    final base = BaseLook.of(context);
    var look = lookOf(
      context,
      base: base,
      plain: Style(motion: base.slowMotion, hidden: const Style(opacity: 0)),
      part: (theme) => theme.counter,
      own: style,
    );
    if (look.color != null || look.gradient != null) {
      look = const Style(clipBehavior: Clip.antiAlias).merge(look);
    }
    final hidden = comingFrom(
      look.hidden,
      plain: const Style(opacity: 0, offsetFraction: Offset(0, 0.7)),
    );
    _show(
      format?.call(value) ??
          RawWidgetsLocalizations.of(context).formatDecimal(value),
      // By then, it has gone most of the way.
      soon: switch (look.motion) {
        final motion? => timeOf(motion) * 0.3,
        null => Duration.zero,
      },
    );
    return InText(
      child: Part(
        look: look,
        appears: false,
        child: Scaled(
          alignment: _alignmentIn(context, look),
          child: RawCounter(
            value: value,
            format: format,
            stagger: _isFast ? Duration.zero : stagger,
            motion: _isFast ? RawMotion.none : rawMotionInStep(look.motion),
            // For a font that has no such digits itself.
            tabular: true,
            transitionBuilder: (context, details, isUp, child) {
              if (_fast.contains(details.place)) {
                return details.isLeaving ? const SizedBox.shrink() : child;
              }
              return _Digit(
                presence: details.presence,
                isOnTheOtherSide: details.isAhead != isUp,
                hidden: hidden,
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }

  /// Where the number is in a box that is larger. Like any other text, it is at
  /// the start of a wide page, but a small box is around the middle of it.
  static AlignmentGeometry _alignmentIn(BuildContext context, Style look) =>
      switch (look.textAlign ?? DefaultTextStyle.of(context).textAlign) {
        TextAlign.end => AlignmentDirectional.centerEnd,
        TextAlign.left => Alignment.centerLeft,
        TextAlign.right => Alignment.centerRight,
        TextAlign.center => Alignment.center,
        null when look.width != null || look.minWidth != null =>
          Alignment.center,
        _ => AlignmentDirectional.centerStart,
      };
}

/// A digit on its way in or out.
class _Digit extends StatefulWidget {
  const _Digit({
    required this.presence,
    required this.isOnTheOtherSide,
    required this.hidden,
    required this.child,
  });

  /// How much of it is there, from 0 to 1.
  final Animation<double> presence;

  /// Whether it isn't on the side of the [hidden] look.
  final bool isOnTheOtherSide;

  /// What it looks like before it comes, if the number goes up.
  final Style hidden;

  final Widget child;

  @override
  State<_Digit> createState() => _DigitState();
}

class _DigitState extends State<_Digit> {
  /// If the number turns around on the way, the digit stays on its side.
  late final bool _isOnTheOtherSide = widget.isOnTheOtherSide;

  @override
  Widget build(BuildContext context) {
    final _Digit(:presence, :hidden, :child) = widget;
    return StyledContainer.controlled(
      states: const {},
      style: const Style(motion: StyleMotion.none),
      startsHidden: false,
      animations: [
        Keyframes([
          _isOnTheOtherSide ? otherSideOf(const Style(), hidden) : hidden,
          const Style(),
        ], timeline: StyleTimeline.animation(presence)),
      ],
      child: child,
    );
  }
}
