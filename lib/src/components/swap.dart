import 'package:animated_styled_ui/src/in_text.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/other_side.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawSwap;

/// Something that turns into something else, such as the icon of a button, a
/// word in a sentence, or a whole card.
///
/// ```dart
/// StyledSwap(
///   value: isPlaying,
///   builder: (context, isPlaying) =>
///       Icon(isPlaying ? Icons.pause : Icons.play_arrow),
/// )
/// ```
///
/// Its place gets as large as the new one, so nothing around it jumps. If it
/// changes back on the way, the first one comes back from where it is, with
/// everything that somebody has typed or opened in it. In the middle of a text,
/// in a [WidgetSpan], a word looks like those around it.
///
/// The [Style.hidden] of the [style] says where the new one comes from. The old
/// one goes on to the other side:
///
/// ```dart
/// // From the right, and out at the left.
/// style: const Style(hidden: Style(offsetFraction: Offset(1, 0))),
/// ```
///
/// Only the new one can be read and used. If the old one had the focus, the
/// first button or field of the new one gets it. A screen reader doesn't say by
/// itself that something has changed. If somebody has to know that at once, put
/// a [Semantics] with a `liveRegion` around it.
class StyledSwap<T> extends StatelessWidget {
  /// Creates a place for whatever belongs to the [value].
  const StyledSwap({
    super.key,
    required this.value,
    required this.builder,
    this.alignment,
    this.style,
  });

  /// What it shows. Another one, by its `==`, is a change.
  final T value;

  /// Builds what belongs to a value. While something old goes away, this is
  /// also called for the old value.
  final Widget Function(BuildContext context, T value) builder;

  /// Where both are in the place while that gets larger or smaller. Without
  /// this, they stay where the old one has been.
  final AlignmentGeometry? alignment;

  /// What the box around each of them looks like, on top of
  /// [StyledThemeData.swap].
  ///
  /// Its [Style.motion] is also how the place gets as large as the new one. If
  /// the old one is larger than the place on the way, it is cut off there, but
  /// not with a [Style.clipBehavior] of [Clip.none]. With any other one, nobody
  /// sees anything outside of the place.
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(motion: base.motion, hidden: const Style(opacity: 0)),
      part: (theme) => theme.swap,
      own: style,
    );
    final inside = lookInside(look);
    final hasFill = inside.color != null || inside.gradient != null;
    return InText(
      child: Place(
        look: look,
        child: ClipRect(
          clipBehavior: look.clipBehavior ?? Clip.none,
          child: RawSwap(
            value: value,
            alignment: alignment,
            motion: rawMotionInStep(look.motion),
            clipBehavior: look.clipBehavior ?? Clip.hardEdge,
            builder: (context, value) => _Piece(
              look: inside,
              ground: hasFill ? base.inside(inside).page : null,
              child: Builder(builder: (context) => builder(context, value)),
            ),
            transitionBuilder: (context, details, child) => _Way(
              presence: details.presence,
              isAhead: details.isAhead,
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<T>('value', value))
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'alignment',
          alignment,
          defaultValue: null,
        ),
      );
  }
}

/// How something comes, or how it goes. While it is just there, this isn't
/// around it.
class _Way extends InheritedWidget {
  const _Way({
    required this.presence,
    required this.isAhead,
    required super.child,
  });

  /// How much of it is there, from 0 to 1.
  final Animation<double> presence;

  /// Whether this is on the side where new ones come from.
  final bool isAhead;

  @override
  bool updateShouldNotify(_Way oldWidget) =>
      presence != oldWidget.presence || isAhead != oldWidget.isAhead;
}

/// What belongs to one of the values, in its box.
class _Piece extends StatefulWidget {
  const _Piece({required this.look, required this.ground, required this.child});

  final Style look;
  final Color? ground;
  final Widget child;

  @override
  State<_Piece> createState() => _PieceState();
}

class _PieceState extends State<_Piece> {
  /// The way that it is on, or the last one.
  _Way? _way;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _way = context.dependOnInheritedWidgetOfExactType<_Way>() ?? _way;
  }

  /// Both sides are always there, and one of them is all the way open. If there
  /// was only one that changed, the box would first have to move to that.
  Keyframes _from(Style closed, {required bool isAhead}) => Keyframes(
    [closed, const Style()],
    timeline: StyleTimeline.animation(
      _way != null && _way!.isAhead == isAhead
          ? _way!.presence
          : kAlwaysCompleteAnimation,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final _Piece(:look, :ground, :child) = widget;
    final hidden = comingFrom(
      look.hidden,
      plain: const Style(opacity: 0, offset: Offset(0, 6)),
    );
    return LazyContainer(
      style: look,
      startsHidden: false,
      hasBegun: _way != null,
      animations: [
        _from(hidden, isAhead: true),
        _from(otherSideOf(look, hidden), isAhead: false),
      ],
      ground: ground,
      child: child,
    );
  }
}
