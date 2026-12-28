import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/growing.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/other_side.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/written.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawArrival, RawArrivalPainter, RawArrivingText;

/// A text that is still being written, such as an answer of an AI, or what
/// somebody says.
///
/// Give it all of the text so far, again and again. The new words come in one
/// after another, and those that are there already stay where they are:
///
/// ```dart
/// StyledArrivingText(answer, done: isComplete)
/// ```
///
/// After the last word, there is a dot, as long as it isn't [done]. The last
/// word only comes when it is complete, so it never moves to another line.
///
/// The [Style.hidden] of the [style] is what words look like before they come:
///
/// ```dart
/// // Each word is in a yellow box at first.
/// style: const Style(
///   hidden: Style(opacity: 1, color: Color(0xFFFFE066)),
/// )
/// ```
///
/// Words are only drawn. So there, just the opacity, the offsets, the scale, the
/// turns, the color of the text, and the colors, the shape, the border and the
/// shadows of the box behind it count.
///
/// A long text should be a list, with one of these for each paragraph. The last
/// one [isNew]. Then only that is laid out again for each new word.
///
/// Somebody can already read, select and copy what is there. A screen reader
/// doesn't say by itself that there is more.
class StyledArrivingText extends StatefulWidget {
  /// Creates a text that is as long as what has arrived of it.
  const StyledArrivingText(
    String this.data, {
    super.key,
    required this.done,
    this.isNew = false,
    this.style,
    this.cursorStyle,
  }) : textSpan = null;

  /// Creates a text with links, different styles or small widgets in it.
  ///
  /// ```dart
  /// StyledArrivingText.rich(
  ///   TextSpan(children: [for (final part in parts) spanOf(part)]),
  ///   done: isComplete,
  /// )
  /// ```
  ///
  /// A widget should not be higher than its line. Otherwise, the words beside it
  /// move when it comes.
  const StyledArrivingText.rich(
    InlineSpan this.textSpan, {
    super.key,
    required this.done,
    this.isNew = false,
    this.style,
    this.cursorStyle,
  }) : data = null;

  /// All of the text so far.
  final String? data;

  /// The same as a span.
  final InlineSpan? textSpan;

  /// Whether this is all of it.
  final bool done;

  /// Whether the words also come in that it starts with. Otherwise, they are
  /// just there.
  final bool isNew;

  /// What the box around the text looks like, on top of
  /// [StyledThemeData.arrivingText].
  ///
  /// Its [Style.motion] is also how each word comes, and its [Style.hidden]
  /// what a word looks like before that.
  final Style? style;

  /// What the dot after the last word looks like, on top of
  /// [StyledThemeData.arrivingCursor]. It can be as high as the line. Its
  /// [Style.margin] is how far it is from the word.
  final Style? cursorStyle;

  @override
  State<StyledArrivingText> createState() => _StyledArrivingTextState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('data', data, defaultValue: null))
      ..add(
        DiagnosticsProperty<InlineSpan>(
          'textSpan',
          textSpan,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('done', value: done, ifFalse: 'arriving'))
      ..add(FlagProperty('isNew', value: isNew, ifTrue: 'new'));
  }
}

class _StyledArrivingTextState extends State<StyledArrivingText> {
  final _arrivals = Arrivals();

  late InlineSpan _span = _spanOf(widget);

  /// Whether there is a cursor, also if that is on its way out.
  late bool _hasCursor = !widget.done;

  @override
  void didUpdateWidget(StyledArrivingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data ||
        widget.textSpan != oldWidget.textSpan) {
      _span = _spanOf(widget);
    }
    if (!widget.done) _hasCursor = true;
  }

  InlineSpan _spanOf(StyledArrivingText widget) => switch (widget.textSpan) {
    final span? => _withWidgets(span),
    null => TextSpan(text: widget.data),
  };

  /// The same text, with widgets in it that come in along with the words.
  InlineSpan _withWidgets(InlineSpan span) {
    if (span.visitChildren((span) => span is! WidgetSpan)) return span;
    return switch (span) {
      WidgetSpan(
        :final alignment,
        :final baseline,
        :final style,
        :final child,
      ) =>
        WidgetSpan(
          alignment: alignment,
          baseline: baseline,
          style: style,
          child: AmongWords(arrivals: _arrivals, child: child),
        ),
      TextSpan(:final children?) => TextSpan(
        text: span.text,
        style: span.style,
        recognizer: span.recognizer,
        mouseCursor: span.mouseCursor,
        onEnter: span.onEnter,
        onExit: span.onExit,
        semanticsLabel: span.semanticsLabel,
        semanticsIdentifier: span.semanticsIdentifier,
        locale: span.locale,
        spellOut: span.spellOut,
        children: [for (final child in children) _withWidgets(child)],
      ),
      _ => span,
    };
  }

  @override
  Widget build(BuildContext context) {
    final StyledArrivingText(:done, :isNew, :style) = widget;
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(motion: base.slowMotion, hidden: const Style(opacity: 0)),
      part: (theme) => theme.arrivingText,
      own: style,
    );
    final inside = base.inside(look);
    final letters = lettersOf(context).merge(look.textStyle);
    final hasFill = look.color != null || look.gradient != null;
    final motion = slideIn(context, look.motion);
    _arrivals.hidden = _wordsIn(look, inside);
    return Part(
      look: look,
      appears: false,
      ground: hasFill ? inside.page : null,
      child: Growing(
        motion: _soonerThan(motion),
        child: Written(
          arrivals: _arrivals,
          isNew: isNew,
          waits: motion != StyleMotion.none,
          isDone: done,
          text: RawArrivingText(
            _span,
            done: done,
            isNew: isNew,
            motion: rawMotionOf(look.motion),
            painter: _WordPainter(_arrivals, _arrivals.hidden),
          ),
          cursor: !_hasCursor
              ? null
              : LazyContainer(
                  style: _cursorIn(
                    context,
                    inside,
                    _span.style?.fontSize ?? letters.fontSize ?? 14,
                  ),
                  hidden: done,
                  onEnd: () {
                    if (widget.done) setState(() => _hasCursor = false);
                  },
                ),
        ),
      ),
    );
  }

  /// What words look like before they come. If they are in a box with a color
  /// then, somebody can already read them.
  static Style _wordsIn(Style look, BaseLook inside) {
    final hidden = comingFrom(
      look.hidden,
      plain: const Style(opacity: 0, offset: Offset(0, 4)),
    );
    final ink = inside.inside(hidden).ink;
    return ink == inside.ink || hidden.textStyle?.color != null
        ? hidden
        : hidden.merge(Style(textStyle: TextStyle(color: ink)));
  }

  /// There has to be some space for the words before anybody can see them. And
  /// it doesn't bounce each time that there is a new one.
  static StyleMotion _soonerThan(StyleMotion motion) => switch (motion) {
    SpringMotion(:final duration) => .spring(duration: duration * 0.6),
    CurveMotion(:final duration, :final curve) => .curve(duration * 0.6, curve),
  };

  Style _cursorIn(BuildContext context, BaseLook base, double fontSize) {
    final size = MediaQuery.textScalerOf(context).scale(fontSize / 2);
    return lookOf(
      context,
      base: base,
      plain: Style(
        width: size,
        height: size,
        margin: EdgeInsetsDirectional.only(start: size / 4),
        shape: const CircleBorder(),
        color: base.accentLine,
        motion: base.slowMotion,
        hidden: const Style(opacity: 0, scale: 0),
      ),
      part: (theme) => theme.arrivingCursor,
      own: widget.cursorStyle,
    );
  }
}

/// Draws words between their [hidden] look and where they stand.
class _WordPainter extends RawArrivalPainter {
  _WordPainter(this.arrivals, this.hidden);

  final Arrivals arrivals;
  final Style hidden;

  /// What is behind the words, if there is anything to see.
  late final Style? _box =
      hidden.color != null ||
          hidden.gradient != null ||
          hidden.painter != null ||
          (hidden.shadows?.isNotEmpty ?? false) ||
          borderOf(hidden) != null
      ? boxOf(hidden).merge(const Style(opacity: 1))
      : null;

  @override
  void paintArrival(Canvas canvas, RawArrival arrival) {
    final RawArrival(:box, :presence, :textDirection, :paint) = arrival;
    final words = (box: box, presence: presence, direction: textDirection);
    arrivals.words.add(words);
    final pale = (1 - presence).clamp(0.0, 1.0);
    canvas.transform(arrivals.wayOf(words).storage);
    final visible = 1 - (1 - (hidden.opacity ?? 1)) * pale;
    if (visible < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, visible));
    }
    if (_box case final look?) {
      paintMark(canvas, box, look, opacity: pale, direction: textDirection);
    }
    final color = hidden.textStyle?.color;
    if (color != null) {
      // All letters of a word change their colors, also those of a link.
      canvas.saveLayer(
        null,
        Paint()
          ..colorFilter = ColorFilter.mode(
            color.withValues(alpha: color.a * pale),
            BlendMode.srcATop,
          ),
      );
    }
    paint();
    if (color != null) canvas.restore();
    if (visible < 1) canvas.restore();
  }

  @override
  bool operator ==(Object other) =>
      other is _WordPainter &&
      other.arrivals == arrivals &&
      other.hidden == hidden;

  @override
  int get hashCode => Object.hash(arrivals, hidden);
}
