import 'dart:math' show max;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/code_lines.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/growing.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/one_of.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/scrollbar.dart';
import 'package:animated_styled_ui/src/scrolls_if_needed.dart';
import 'package:animated_styled_ui/src/sideways.dart';
import 'package:animated_styled_ui/src/soft_sides.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show
        RawCodeBlock,
        RawCodeBlockDetails,
        RawCodeLine,
        RawGlyph,
        RawLineChange,
        RawTapTargets,
        RawWidgetsLocalizations;

/// Some lines of code, a command, or anything else that somebody may want to
/// copy.
///
/// ```dart
/// const StyledCodeBlock('flutter pub add animated_styled_ui')
/// ```
///
/// Its button copies all of it, and shows a check mark after that. Lines that
/// are too long can be scrolled to the side, unless they [wrap].
///
/// With [StyledCodeBlock.lines], each line can have colors of its own, and show
/// that a change adds it or takes it away:
///
/// ```dart
/// StyledCodeBlock.lines(
///   const [
///     RawCodeLine('final speed = 3;', change: RawLineChange.removed),
///     RawCodeLine('final speed = 5;', change: RawLineChange.added),
///   ],
///   label: 'train.dart',
///   lineNumbers: true,
/// )
/// ```
///
/// All letters are equally wide, in a font that every computer and every phone
/// has. A browser doesn't, so there, your app has to bring one along:
///
/// ```dart
/// const StyledThemeData(
///   codeBlock: Style(textStyle: TextStyle(fontFamily: 'JetBrains Mono')),
/// )
/// ```
class StyledCodeBlock extends StatefulWidget {
  /// Creates a box with some code.
  const StyledCodeBlock(
    String this.code, {
    super.key,
    this.label,
    this.lineNumbers = false,
    this.wrap = false,
    this.textDirection,
    this.copyable = true,
    this.onCopy,
    this.style,
    this.labelStyle,
    this.lineStyle,
    this.buttonStyle,
  }) : lines = null;

  /// Creates a box with some lines that can have colors, and that can be new or
  /// taken away.
  ///
  /// The colors are in the `span` of a line. A copy has no lines that are taken
  /// away.
  const StyledCodeBlock.lines(
    List<RawCodeLine> this.lines, {
    super.key,
    this.label,
    this.lineNumbers = false,
    this.wrap = false,
    this.textDirection,
    this.copyable = true,
    this.onCopy,
    this.style,
    this.labelStyle,
    this.lineStyle,
    this.buttonStyle,
  }) : code = null;

  /// The code.
  final String? code;

  /// The same as lines.
  final List<RawCodeLine>? lines;

  /// What is above the code, such as the name of a file or a language.
  final String? label;

  /// Whether each line has its number in front of it. Nobody copies that.
  final bool lineNumbers;

  /// Whether a long line goes on in the next one. Otherwise, somebody can scroll
  /// it to the side.
  final bool wrap;

  /// In which direction the lines are read. Without this, it is from left to
  /// right, like code in any language.
  final TextDirection? textDirection;

  /// Whether there is a button that copies all of it.
  final bool copyable;

  /// Called after somebody has copied it.
  final VoidCallback? onCopy;

  /// What the box looks like, on top of [StyledThemeData.codeBlock]. Its
  /// [Style.textStyle] is that of the code.
  final Style? style;

  /// What the [label] looks like, on top of [StyledThemeData.codeLabel].
  final Style? labelStyle;

  /// What each line looks like, on top of [StyledThemeData.codeLine]. This is a
  /// box behind it, from one side to the other.
  ///
  /// A new line has the style for [WidgetState.selected], and one that is taken
  /// away the one for [WidgetState.error].
  final Style? lineStyle;

  /// What the button that copies the code looks like, on top of
  /// [StyledThemeData.innerButton].
  final Style? buttonStyle;

  @override
  State<StyledCodeBlock> createState() => _StyledCodeBlockState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('code', code, defaultValue: null))
      ..add(IntProperty('lines', lines?.length, defaultValue: null))
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(FlagProperty('lineNumbers', value: lineNumbers, ifTrue: 'numbered'))
      ..add(FlagProperty('wrap', value: wrap, ifTrue: 'wraps'))
      ..add(
        EnumProperty<TextDirection>(
          'textDirection',
          textDirection,
          defaultValue: null,
        ),
      )
      ..add(
        FlagProperty('copyable', value: copyable, ifFalse: 'without a button'),
      );
  }
}

/// What the letters of a code look like that aren't like those of the block:
/// the ones in each kind of line, the numbers, and the signs in front of what
/// has changed.
typedef _Letters = ({
  TextStyle? plain,
  TextStyle? added,
  TextStyle? removed,
  Color number,
  Color plus,
  Color minus,
});

class _StyledCodeBlockState extends State<StyledCodeBlock> {
  /// The lines that have a box, or had one. So that can fade out.
  final _boxed = <int>{};

  /// Whether there is a button, also if it is on its way out.
  late bool _hasButton = widget.copyable;

  /// Whether nothing has changed yet.
  bool _isFirst = true;

  @override
  void didUpdateWidget(StyledCodeBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isFirst = false;
    if (widget.copyable) _hasButton = true;
  }

  TextDirection get _direction => widget.textDirection ?? TextDirection.ltr;

  Style _lookOf(
    BuildContext context,
    BaseLook base, {
    bool isFocused = false,
  }) => lookOf(
    context,
    base: base,
    plain: Style(
      padding: const EdgeInsets.all(12),
      color: base.tint(0.05),
      shape: base.corners(1.25),
      clipBehavior: Clip.antiAlias,
      textStyle: const TextStyle(
        // The first one is on a Mac and an iPhone, and then there are Windows,
        // Android and Linux.
        fontFamily: 'Menlo',
        fontFamilyFallback: ['Consolas', 'monospace'],
        fontSize: 13,
        height: 20 / 13,
      ),
      textAlign: TextAlign.start,
      motion: base.motion,
      focused: base.focusLine(),
    ),
    part: (theme) => theme.codeBlock,
    own: widget.style,
    states: {if (isFocused) WidgetState.focused},
  );

  static StyledTone _toneOf(RawLineChange change) => switch (change) {
    RawLineChange.added => StyledTone.success,
    RawLineChange.removed => StyledTone.error,
  };

  static Set<WidgetState> _statesOf(RawLineChange? change) => switch (change) {
    RawLineChange.added => const {WidgetState.selected},
    RawLineChange.removed => const {WidgetState.error},
    null => const {},
  };

  /// What a line looks like with this [change]. The [base] is that in the block.
  Style _lineLookOf(
    BuildContext context,
    BaseLook base,
    RawLineChange? change,
  ) {
    Style tinted(RawLineChange change) =>
        Style(color: base.toneColor(_toneOf(change)).withValues(alpha: 0.12));
    return lookOf(
      context,
      base: base,
      plain: Style(
        motion: base.motion,
        hidden: const Style(opacity: 0),
        selected: tinted(RawLineChange.added),
        error: tinted(RawLineChange.removed),
      ),
      part: (theme) => theme.codeLine,
      own: widget.lineStyle,
      states: _statesOf(change),
    );
  }

  /// Whether there is anything to see of a box with this [look].
  static bool _isSeen(Style look) =>
      look !=
      Style(
        margin: look.margin,
        padding: look.padding,
        shape: look.shape,
        textStyle: look.textStyle,
        textAlign: look.textAlign,
        motion: look.motion,
        hidden: look.hidden,
      );

  _Letters _lettersOf(BaseLook base, Map<RawLineChange?, Style> looks) {
    Color sign(RawLineChange change) {
      final look = looks[change] ?? const Style();
      return look.textStyle?.color ??
          base.inside(look).toneText(_toneOf(change));
    }

    return (
      plain: looks[null]?.textStyle,
      added: looks[RawLineChange.added]?.textStyle,
      removed: looks[RawLineChange.removed]?.textStyle,
      // All of them have the same color, also in a line that has another one
      // behind it. The usual lines are the most important ones.
      number: [
        ?looks[RawLineChange.added],
        ?looks[RawLineChange.removed],
        ?looks[null],
      ].fold(base.tint(0.62), (color, look) => base.on(look, color)),
      plus: sign(RawLineChange.added),
      minus: sign(RawLineChange.removed),
    );
  }

  /// The letters on their way from one look to another. Those of a line that has
  /// no style are [usual].
  static _Letters _between(_Letters a, _Letters b, double t, Color usual) {
    TextStyle? style(TextStyle? a, TextStyle? b) {
      if (a == b) return b;
      final all = TextStyle(color: usual);
      return TextStyle.lerp(all.merge(a), all.merge(b), t);
    }

    Color color(Color a, Color b) => Color.lerp(a, b, t)!;
    return t == 1
        ? b
        : (
            plain: style(a.plain, b.plain),
            added: style(a.added, b.added),
            removed: style(a.removed, b.removed),
            number: color(a.number, b.number),
            plus: color(a.plus, b.plus),
            minus: color(a.minus, b.minus),
          );
  }

  /// The [lines] with those [letters].
  static List<RawCodeLine> _written(
    List<RawCodeLine> lines,
    _Letters letters,
  ) => [
    for (final line in lines)
      switch (switch (line.change) {
        RawLineChange.added => letters.added,
        RawLineChange.removed => letters.removed,
        null => letters.plain,
      }) {
        final style? => RawCodeLine(
          line.text,
          change: line.change,
          number: line.number,
          span: TextSpan(
            style: style,
            children: [line.span ?? TextSpan(text: line.text)],
          ),
        ),
        null => line,
      },
  ];

  /// How wide a letter with this [style] is, and how high a line. This is how
  /// ui_core measures them, too.
  static ({double letter, double line}) _measure(
    BuildContext context,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: '0', style: style),
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final TextPainter(:width, :height) = painter;
    painter.dispose();
    return (letter: width.ceilToDouble(), line: height);
  }

  /// How many digits the longest number of these [lines] has.
  static int _digitsIn(List<RawCodeLine> lines) {
    var last = 0, digits = 1;
    for (final RawCodeLine(:number, :change) in lines) {
      final isRemoved = change == RawLineChange.removed;
      final shown = number ?? (isRemoved ? null : last + 1);
      if (!isRemoved) last = shown!;
      digits = max(digits, '${shown ?? ''}'.length);
    }
    return digits;
  }

  @override
  Widget build(BuildContext context) {
    final StyledCodeBlock(:label, :copyable, :lineNumbers, :wrap) = widget;
    final lines = widget.lines ?? RawCodeLine.of(widget.code!);
    final base = BaseLook.of(context), look = _lookOf(context, base);
    final inside = base.inside(look);
    final looks = {
      for (final change in {null, for (final line in lines) line.change})
        change: _lineLookOf(context, inside, change),
    };
    final hasBoxes = _isSeen(looks[null]!);
    _boxed
      ..removeWhere((line) => line >= lines.length)
      ..addAll([
        for (final (index, line) in lines.indexed)
          if (hasBoxes || line.change != null) index,
      ]);

    final outside = lettersOf(context);
    final (letter: _, :line) = _measure(context, outside.merge(look.textStyle));
    // The button is in the corner where the first line ends, or beside the
    // label, which is read like the page. There has to be enough space for a
    // finger, also if there is only one line.
    final page = Directionality.of(context);
    final isRight = (label == null ? _direction : page) == TextDirection.ltr;
    final padding = paddingOf(context, look);
    final button = InnerButton.extentIn(context);
    final corner = max(
      0.0,
      (isRight ? padding.right : padding.left) - button.space,
    );
    final beside = copyable ? corner + button.width : 0.0;
    final least = copyable
        ? (RawTapTargets.of(context).sizeOn().height - line) / 2
        : 0.0;
    final top = max(padding.top, least);
    final around = label == null
        ? EdgeInsets.fromLTRB(
            copyable && !isRight ? 0 : padding.left,
            top,
            copyable && isRight ? 0 : padding.right,
            max(padding.bottom, least),
          )
        : padding.copyWith(top: 0);
    final isMirrored = page == TextDirection.rtl;

    return LazyContainer(
      style: Style(
        textStyle: look.textStyle,
        textAlign: look.textAlign,
        motion: look.motion,
      ),
      child: Morphing<_Letters>(
        value: _lettersOf(inside, looks),
        between: (a, b, t) => _between(a, b, t, inside.ink),
        motion: look.motion!,
        builder: (context, letters) => Gliding(
          places: [
            lineNumbers ? 1 : 0,
            _digitsIn(lines) + 2,
            looks.length > 1 ? 1 : 0,
            2 * top + line,
            isRight ? 1 : -1,
            corner,
            label == null ? beside : 0,
            isMirrored ? padding.right : padding.left,
            copyable ? beside : (isMirrored ? padding.left : padding.right),
          ],
          padding: around,
          motion: look.motion,
          builder: (context, places) => ListenableBuilder(
            listenable: Listenable.merge([letters, places]),
            builder: (context, _) {
              final [numbers, digits, signs, ...] = places.values;
              final hasNumbers = lineNumbers || numbers > 0.01;
              final (:letter, :line) = _measure(context, lettersOf(context));
              // If there are numbers now, the lines go on from where they were.
              final lead = numbers * digits + signs * 2;
              final goal =
                  (hasNumbers ? places.goal[1] : 0) + places.goal[2] * 2;
              return RawCodeBlock(
                lines: _written(lines, letters.value),
                textStyle: const TextStyle(),
                numberStyle: TextStyle(
                  color: _faded(letters.value.number, numbers),
                ),
                signColor: (change) => _faded(switch (change) {
                  RawLineChange.added => letters.value.plus,
                  RawLineChange.removed => letters.value.minus,
                }, signs),
                lineNumbers: hasNumbers,
                wrap: wrap,
                textDirection: widget.textDirection,
                padding: places.padding,
                onCopy: widget.onCopy,
                builder: (context, details, code) => _box(
                  context,
                  details,
                  look: details.isFocused
                      ? _lookOf(context, base, isFocused: true)
                      : look,
                  base: inside,
                  outside: outside,
                  places: places,
                  lineLooks: looks,
                  lines: lines,
                  line: line,
                  code: _Shifted(
                    by: (lead - goal) * letter,
                    direction: _direction,
                    child: wrap
                        ? code
                        : Measurable.later(
                            sizeOf: () => places.padding.inflateSize(
                              _sizeOf(context, lines) +
                                  Offset(goal * letter, 0),
                            ),
                            child: ScrollConfiguration(
                              behavior: _WithBar(
                                ScrollConfiguration.of(context),
                                // In the middle between the last line and the
                                // edge of the box, where the focus is.
                                EdgeInsets.only(
                                  left: around.left,
                                  right: around.right,
                                  bottom: 2,
                                ),
                              ),
                              child: code,
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static Color _faded(Color color, double share) =>
      color.withValues(alpha: color.a * share.clamp(0, 1));

  /// How large all [lines] are, if none of them has to be scrolled.
  Size _sizeOf(BuildContext context, List<RawCodeLine> lines) {
    final style = lettersOf(context);
    final painter = TextPainter(
      textDirection: _direction,
      textScaler: MediaQuery.textScalerOf(context),
    );
    var width = 0.0;
    for (final RawCodeLine(:text) in lines) {
      painter
        ..text = TextSpan(text: text, style: style)
        ..layout();
      width = max(width, painter.width);
    }
    painter.dispose();
    return Size(width, lines.length * _measure(context, style).line);
  }

  Widget _box(
    BuildContext context,
    RawCodeBlockDetails details, {
    required Style look,
    required BaseLook base,
    required TextStyle outside,
    required Glide places,
    required Map<RawLineChange?, Style> lineLooks,
    required List<RawCodeLine> lines,
    required double line,
    required Widget code,
  }) {
    final StyledCodeBlock(:label, :copyable) = widget;
    final [_, _, _, header, side, corner, beside, start, end] = places.values;
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: Part(
        look: lookInside(
          look,
          isWide: true,
        ).merge(const Style(padding: EdgeInsets.zero)),
        states: {if (details.isFocused) WidgetState.focused},
        ground: base.page,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ComeAndGo(
                  motion: look.motion,
                  children: [
                    if (label != null)
                      ConstrainedBox(
                        key: const PartKey('label'),
                        constraints: BoxConstraints(minHeight: header),
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: start,
                            end: end,
                          ),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            heightFactor: 1,
                            child: DefaultTextStyle(
                              style: outside,
                              child: _label(context, base, label),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Flexible(
                  child: ScrollsIfNeeded(
                    child: Growing(
                      motion: look.motion,
                      line: line,
                      space: places.padding.vertical,
                      child: CodeLines(
                        lines: lines,
                        space: places.padding,
                        motion: look.motion!,
                        boxes: {
                          for (final index in _boxed)
                            index: Directionality(
                              key: PartKey(index),
                              textDirection: _direction,
                              child: Part(
                                look: lineLooks[lines[index].change]!,
                                states: _statesOf(lines[index].change),
                                appears: !_isFirst,
                              ),
                            ),
                        },
                        child: Padding(
                          padding: _direction == TextDirection.ltr
                              ? EdgeInsets.only(right: beside)
                              : EdgeInsets.only(left: beside),
                          child: code,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_hasButton)
              Positioned(
                top: 0,
                left: corner,
                right: corner,
                height: header,
                child: Align(
                  alignment: Alignment(side, 0),
                  child: InnerButton(
                    canGrow: true,
                    isThere: copyable,
                    semanticLabel: RawWidgetsLocalizations.of(context)
                        .copyButtonLabel,
                    onPressed: copyable ? details.copy : null,
                    style: widget.buttonStyle,
                    icon: OneOf(
                      details.copied ? 1 : 0,
                      motion: base.motion,
                      children: const [
                        StyledGlyph(StyledGlyph.copy),
                        StyledGlyph(RawGlyph.check),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, BaseLook base, String label) {
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        textStyle: TextStyle(color: base.paleText, fontSize: 12.5),
        motion: base.motion,
      ),
      part: (theme) => theme.codeLabel,
      own: widget.labelStyle,
    );
    return Part(
      look: look,
      child: Changing(
        value: label,
        alignment: AlignmentDirectional.centerStart,
        motion: look.motion,
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// Something that is still on its way to its place, [by] how much more it will
/// be to the side where a line begins.
class _Shifted extends StatelessWidget {
  const _Shifted({
    required this.by,
    required this.direction,
    required this.child,
  });

  final double by;
  final TextDirection direction;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    clipBehavior: by == 0 ? Clip.none : Clip.hardEdge,
    child: Transform.translate(
      offset: Offset(direction == TextDirection.ltr ? by : -by, 0),
      child: child,
    ),
  );
}

/// Everything scrolls like in the app [_around] it, but it always has soft sides
/// and a scrollbar of ours.
class _WithBar extends ScrollBehavior {
  const _WithBar(this._around, this._space);

  final ScrollBehavior _around;

  /// What is beside the scrollbar.
  final EdgeInsets _space;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => switch (context) {
    StatefulElement(state: ScrollableState(:final position)) => _Bar(
      position: position,
      space: _space,
      child: child,
    ),
    _ => child,
  };

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => _around.buildOverscrollIndicator(context, child, details);

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      OnlyIfNeeded(parent: _around.getScrollPhysics(context));

  @override
  TargetPlatform getPlatform(BuildContext context) =>
      _around.getPlatform(context);

  @override
  Set<PointerDeviceKind> get dragDevices => _around.dragDevices;

  @override
  bool shouldNotify(_WithBar oldDelegate) {
    final _WithBar(_around: before, _space: space) = oldDelegate;
    return space != _space ||
        before.runtimeType != _around.runtimeType ||
        _around.shouldNotify(before);
  }
}

/// A scrollbar for a scroll view that has this [position].
///
/// It can't use the controller of ui_core: as soon as a line is too long, that
/// builds all of them again, and has two positions until the end of the frame.
class _Bar extends StatefulWidget {
  const _Bar({
    required this.position,
    required this.space,
    required this.child,
  });

  final ScrollPosition position;
  final EdgeInsets space;
  final Widget child;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  late final _controller = ScrollController()..attach(widget.position);

  @override
  void didUpdateWidget(_Bar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.position == oldWidget.position) return;
    _controller
      ..detach(oldWidget.position)
      ..attach(widget.position);
  }

  @override
  void dispose() {
    _controller
      ..detach(widget.position)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WithScrollbar(
    controller: _controller,
    axis: Axis.horizontal,
    space: widget.space,
    isFocusable: false,
    child: SoftSides(position: widget.position, child: widget.child),
  );
}
