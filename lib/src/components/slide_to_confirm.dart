import 'dart:async';
import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/confirming.dart';
import 'package:animated_styled_ui/src/dashed_border.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A thumb that somebody slides to the end of a track. This is for something
/// that should never happen by accident, such as a payment.
///
/// ```dart
/// StyledSlideToConfirm(
///   label: r'Slide to pay $48',
///   doneLabel: r'Paid $48',
///   onConfirm: () => shop.pay(order),
/// )
/// ```
///
/// If somebody lets go of the thumb too early, it goes back. At the end, it
/// calls [onConfirm]. As long as that takes, a part of a line runs around in the
/// thumb, and then there is a check mark. If there is an error, the thumb goes
/// back, and somebody can try it again.
///
/// Nobody has to slide it. A tap on the thumb shows a place at the end, and a
/// tap on that confirms it. A screen reader also has two buttons. With a
/// keyboard, the arrow keys move the thumb, and the enter key works at the end.
///
/// After that, it stays as it is. With another [key], it starts again.
///
/// The track, its fill and the thumb are in the state [WidgetState.pressed]
/// while somebody holds the thumb, in the state [WidgetState.selected] after
/// that, and in the state [WidgetState.error] if it has failed. So the track can
/// close around the thumb, for example. It never gets narrower than that:
///
/// ```dart
/// style: const Style(selected: Style(width: 0)),
/// ```
class StyledSlideToConfirm extends StatefulWidget {
  /// Creates a track with a thumb.
  const StyledSlideToConfirm({
    super.key,
    required this.label,
    this.workingLabel,
    this.doneLabel,
    required this.onConfirm,
    this.onError,
    this.icon,
    this.isDestructiveAction = false,
    this.style,
    this.fillStyle,
    this.thumbStyle,
    this.focusNode,
    this.autofocus = false,
  });

  /// What it does, such as "Slide to pay".
  final String label;

  /// What it says instead while [onConfirm] goes on, and when it is done.
  /// Without them, that is "Working" and "Done" in the language of the app.
  final String? workingLabel, doneLabel;

  /// Called at the end of the track. If this returns a [Future], the thumb shows
  /// that something goes on until that is there. Without this, it is disabled.
  final RawConfirmCallback? onConfirm;

  /// Called with an error from [onConfirm]. Without this, Flutter reports it.
  final RawConfirmErrorCallback? onError;

  /// What is on the thumb. Without this, it is an arrow.
  final Widget? icon;

  /// Whether nobody can undo it. Then it has the color of errors.
  final bool isDestructiveAction;

  /// What the track looks like, on top of [StyledThemeData.slideToConfirm].
  ///
  /// Its [Style.motion] is also how the thumb goes back.
  final Style? style;

  /// What the track looks like up to the thumb, on top of
  /// [StyledThemeData.slideToConfirmFill].
  final Style? fillStyle;

  /// What the thumb looks like, on top of
  /// [StyledThemeData.slideToConfirmThumb]. Without a [Style.height], it is as
  /// high as the track inside of its padding.
  final Style? thumbStyle;

  /// Lets you give it the focus.
  final FocusNode? focusNode;

  /// Whether it has the focus at the start.
  final bool autofocus;

  /// How wide it is where nothing limits it.
  static const _usualWidth = 320.0;

  @override
  State<StyledSlideToConfirm> createState() => _StyledSlideToConfirmState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(StringProperty('workingLabel', workingLabel, defaultValue: null))
      ..add(StringProperty('doneLabel', doneLabel, defaultValue: null))
      ..add(
        FlagProperty('enabled', value: onConfirm != null, ifFalse: 'disabled'),
      )
      ..add(
        FlagProperty(
          'isDestructiveAction',
          value: isDestructiveAction,
          ifTrue: 'destructive',
        ),
      );
  }
}

class _StyledSlideToConfirmState extends State<StyledSlideToConfirm> {
  /// Whether the system is just taking the finger away, such as for a call. For
  /// `ui_core`, that is the same as if somebody lets go. But at the end of the
  /// track, nobody has confirmed anything with that.
  bool _isTaken = false;

  /// Whether the thumb goes back because of that, and not because of an error.
  bool _onlyGoesBack = false;

  void _onTakenAway() {
    _isTaken = true;
    scheduleMicrotask(() => _isTaken = false);
  }

  FutureOr<void> _onConfirm() {
    _onlyGoesBack = _isTaken;
    if (_isTaken) throw const _TakenAway();
    return widget.onConfirm?.call();
  }

  void _onError(Object error, StackTrace stack) {
    if (error is _TakenAway) return;
    if (widget.onError case final onError?) return onError(error, stack);
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'animated_styled_ui',
        context: ErrorDescription('while confirming "${widget.label}"'),
      ),
    );
  }

  /// What somebody should see of these [details].
  RawConfirmDetails _seen(RawConfirmDetails details) =>
      _onlyGoesBack && details.state == RawWorkState.failed
      ? RawConfirmDetails(
          state: RawWorkState.waiting,
          label: widget.label,
          progress: details.progress,
          isArmed: details.isArmed,
          states: details.states,
        )
      : details;

  static Style _track(BaseLook base) => Style(color: base.tint(0.09));

  Style _railIn(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      withErrorText(
        base,
        states,
        own: widget.style,
        (own) => lookOf(
          context,
          base: base,
          plain: Style(
            minHeight: 52 + extraHeightIn(context),
            padding: const EdgeInsets.all(4),
            shape: base.corners(1.5),
            textStyle: TextStyle(color: base.ink, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
            motion: base.slowMotion,
            focused: base.focusRing,
            error: Style(side: BorderSide(color: base.error, width: 1.5)),
            disabled: BaseLook.disabled,
          ).merge(_track(base)),
          kind: (theme) => paintOf(theme.secondaryButton, hasText: false),
          formOf: likeButtons,
          part: (theme) => theme.slideToConfirm,
          own: own,
          states: states,
        ),
      );

  Color _colorIn(BaseLook base) =>
      widget.isDestructiveAction ? base.error : base.accent;

  Style _fillIn(BuildContext context, BaseLook rail, Set<WidgetState> states) =>
      lookOf(
        context,
        base: rail,
        plain: Style(
          color: _colorIn(rail).withValues(alpha: 0.2),
          shape: rail.corners(),
          motion: rail.slowMotion,
        ),
        formOf: likeButtons,
        part: _partFor((theme) => theme.slideToConfirmFill),
        own: widget.fillStyle,
        states: states,
      );

  Style _thumbIn(
    BuildContext context,
    BaseLook rail,
    Set<WidgetState> states,
  ) => lookOf(
    context,
    base: rail,
    plain: Style(
      width: 44 + extraHeightIn(context),
      color: _colorIn(rail),
      shape: rail.corners(),
      textStyle: TextStyle(
        color: widget.isDestructiveAction
            ? rail.textOn(rail.error, BaseLook.white)
            : rail.onAccent,
        fontSize: 16,
      ),
      motion: rail.slowMotion,
      pressed: const Style(scale: 0.94),
    ),
    kind: (theme) => paintOf(
      widget.isDestructiveAction ? theme.destructiveButton : theme.button,
    ),
    formOf: likeButtons,
    part: _partFor((theme) => theme.slideToConfirmThumb),
    own: widget.thumbStyle,
    states: states,
    answersTo: answersToPress,
  );

  PartOfTheme _partFor(PartOfTheme part) =>
      partFor(part, isDestructive: widget.isDestructiveAction);

  /// How wide a thumb with this [look] is.
  static double _widthOf(Style look) => switch (look.width) {
    final width? when width.isFinite => width,
    _ => 44,
  };

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final atRest = _railIn(context, base, {
      if (widget.onConfirm == null) WidgetState.disabled,
    });
    final thumbWidth = _widthOf(
      _thumbIn(context, base.inside(atRest), const {}),
    );
    // The thumb, with the space around it.
    final thumbExtent = thumbWidth + paddingOf(context, atRest).horizontal;
    final least = RawTapTargets.of(context).sizeOn().height;
    return Place(
      look: atRest,
      usualWidth: StyledSlideToConfirm._usualWidth,
      child: Listener(
        onPointerCancel: (_) => _onTakenAway(),
        child: RawSlideToConfirm(
          label: widget.label,
          workingLabel: widget.workingLabel,
          doneLabel: widget.doneLabel,
          onConfirm: widget.onConfirm == null ? null : _onConfirm,
          onError: _onError,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          thumbExtent: thumbExtent,
          motion: rawMotionOf(atRest.motion),
          builder: (context, details) {
            details = _seen(details);
            final states = confirmingStates(details);
            final rail = _railIn(context, base, states);
            final onRail = base.inside(rail);
            final fill = _fillIn(context, onRail, states);
            final thumb = _thumbIn(context, onRail, states);
            Widget words() => Changing(
              value: details.label,
              motion: rail.motion,
              child: Text(details.label, textAlign: TextAlign.center),
            );
            // A finger can also touch it above and below a low track.
            return ConstrainedBox(
              constraints: BoxConstraints(minHeight: least),
              child: Align(
                heightFactor: 1,
                child: Part(
                  look: lookInside(
                    rail,
                    isWide: rail.width == atRest.width,
                  ).copyWith(minWidth: max(rail.minWidth ?? 0, thumbExtent)),
                  states: states,
                  child: Gliding(
                    places: [thumbWidth],
                    motion: thumb.motion,
                    builder: (context, places) => _Slide(
                      progress: details.progress,
                      thumbWidth: places,
                      hasThumbHeight: thumb.height != null,
                      isConfirmed: states.contains(WidgetState.selected),
                      textDirection: Directionality.of(context),
                      label: Opacity(
                        opacity: 0,
                        child: Text(widget.label, textAlign: TextAlign.center),
                      ),
                      ahead: words(),
                      fill: Part(look: lookInside(fill), states: states),
                      behind: MovingBox(
                        style: Style(
                          textStyle: fill.textStyle,
                          motion: fill.motion,
                        ),
                        child: words(),
                      ),
                      end: _End(
                        look: thumb,
                        color: onRail.on(
                          const Style(),
                          _colorIn(onRail),
                          contrast: 3,
                        ),
                        isThere: details.isArmed,
                      ),
                      thumb: WorkBox(
                        state: details.state,
                        look: lookInside(thumb)
                            .copyWith(height: thumb.height ?? double.infinity),
                        states: states,
                        lineInset: 6,
                        icon:
                            widget.icon ??
                            const StyledGlyph(RawGlyph.chevronEnd),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Why the thumb goes back if somebody hasn't let go of it.
class _TakenAway implements Exception {
  const _TakenAway();
}

/// The place at the end of the track for somebody who doesn't slide the thumb.
class _End extends StatelessWidget {
  const _End({required this.look, required this.color, required this.isThere});

  /// The look of the thumb, whose form it has.
  final Style look;

  final Color color;
  final bool isThere;

  @override
  Widget build(BuildContext context) => MovingBox(
    style: withoutColors(lookInside(look, hasWidth: false)).merge(
      Style(
        side: BorderSide(color: color, width: 1.5),
        painter: const DashedBorder(),
        textStyle: TextStyle(color: color),
        hidden: closedLookIn(context, const Style(opacity: 0, scale: 0.6)),
      ),
    ),
    hidden: !isThere,
    child: const Center(
      child: IconsLikeText(child: StyledGlyph(RawGlyph.check)),
    ),
  );
}

enum _Slot { label, fill, ahead, behind, end, thumb }

/// Lays out what is on the track.
///
/// The words are in the middle, as far as they can be there. The thumb pushes
/// them to the end. When there is too little space for them, they fade out
/// there, and fade in behind the thumb.
class _Slide extends SlottedMultiChildRenderObjectWidget<_Slot, RenderBox> {
  const _Slide({
    required this.progress,
    required this.thumbWidth,
    required this.hasThumbHeight,
    required this.isConfirmed,
    required this.textDirection,
    required this.label,
    required this.fill,
    required this.ahead,
    required this.behind,
    required this.end,
    required this.thumb,
  });

  final double progress;

  /// How wide the thumb is. If that changes, it moves there.
  final Glide thumbWidth;

  final bool hasThumbHeight, isConfirmed;
  final TextDirection textDirection;

  /// What it says at the start. Nobody sees this one, but the track is always
  /// large enough for it. So nothing around it moves when it says something
  /// shorter.
  final Widget label;

  final Widget fill, ahead, behind, end, thumb;

  @override
  Iterable<_Slot> get slots => _Slot.values;

  @override
  Widget childForSlot(_Slot slot) => switch (slot) {
    _Slot.label => label,
    _Slot.fill => fill,
    _Slot.ahead => ahead,
    _Slot.behind => behind,
    _Slot.end => end,
    _Slot.thumb => thumb,
  };

  @override
  _RenderSlide createRenderObject(BuildContext context) => _RenderSlide(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSlide).slide = this;
}

class _RenderSlide extends RenderBox
    with SlottedContainerRenderObjectMixin<_Slot, RenderBox> {
  _RenderSlide(this._slide);

  /// How much space there is at least beside the words, and above and below.
  static const _gap = 12.0, _above = 4.0;

  _Slide _slide;
  set slide(_Slide value) {
    _slide = value;
    markNeedsLayout();
  }

  double get _thumbWidth => _slide.thumbWidth.values.single;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    // It stays the same one.
    _slide.thumbWidth.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _slide.thumbWidth.removeListener(markNeedsLayout);
    super.detach();
  }

  /// How wide it is as long as nobody has confirmed anything. If the track gets
  /// shorter after that, and longer again, the words don't get other lines. They
  /// only fade out and in.
  double _fullWidth = 0;

  /// How visible the words are.
  double _ahead = 1, _behind = 0;
  final _layers = {
    for (final slot in const [_Slot.ahead, _Slot.behind])
      slot: LayerHandle<OpacityLayer>(),
  };

  @override
  Iterable<RenderBox> get children => [
    for (final slot in _Slot.values) ?childForSlot(slot),
  ];

  @override
  bool get alwaysNeedsCompositing =>
      _ahead > 0 && _ahead < 1 || _behind > 0 && _behind < 1;

  double _widthIn(BoxConstraints limits) => limits.hasBoundedWidth
      ? limits.maxWidth
      : limits.constrainWidth(StyledSlideToConfirm._usualWidth);

  BoxConstraints _limitsOfWords(double width) =>
      BoxConstraints(maxWidth: max(0, width - _thumbWidth - 2 * _gap));

  Size _sizeIn(BoxConstraints limits, double wordHeight) =>
      Size(_widthIn(limits), limits.constrainHeight(wordHeight + 2 * _above));

  /// The largest of what this finds for what it says now, and at the start.
  double _largest(double Function(RenderBox words) sizeOf) => max(
    sizeOf(childForSlot(_Slot.label)!),
    sizeOf(childForSlot(_Slot.ahead)!),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final limits = _limitsOfWords(_widthIn(constraints));
    return _sizeIn(
      constraints,
      _largest((words) => words.getDryLayout(limits).height),
    );
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final words = childForSlot(_Slot.ahead)!;
    final limits = _limitsOfWords(_widthIn(constraints));
    final line = words.getDryBaseline(limits, baseline);
    if (line == null) return null;
    final height = words.getDryLayout(limits).height;
    return (getDryLayout(constraints).height - height) / 2 + line;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final words = childForSlot(_Slot.ahead)!;
    final line = words.getDistanceToActualBaseline(baseline);
    return line == null ? null : line + _placeOf(words).dy;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _largest((words) => words.getMinIntrinsicWidth(double.infinity)) +
      _thumbWidth +
      2 * _gap;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _largest((words) => words.getMaxIntrinsicWidth(double.infinity)) +
      2 * (_thumbWidth + _gap);

  @override
  double computeMinIntrinsicHeight(double width) {
    final space = _limitsOfWords(width).maxWidth;
    return _largest((words) => words.getMinIntrinsicHeight(space)) + 2 * _above;
  }

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  Offset _placeOf(RenderBox child) =>
      (child.parentData! as BoxParentData).offset;

  void _put(RenderBox child, double start) =>
      (child.parentData! as BoxParentData).offset = Offset(
        switch (_slide.textDirection) {
          TextDirection.ltr => start,
          TextDirection.rtl => size.width - start - child.size.width,
        },
        (size.height - child.size.height) / 2,
      );

  /// Puts some [words] between two places, as close to the middle as they can
  /// be. Returns how much of them fits there.
  double _putWords(
    RenderBox words, {
    required double from,
    required double to,
    required bool isAtEnd,
  }) {
    final width = words.size.width, last = to - width;
    final start = from > last
        ? (isAtEnd ? last : from)
        : ((size.width - width) / 2).clamp(from, last);
    _put(words, start);
    return width == 0 ? 1 : ((to - from) / width).clamp(0, 1);
  }

  @override
  void performLayout() {
    final _Slide(:progress, :hasThumbHeight, :isConfirmed) = _slide;
    final thumbWidth = _thumbWidth;
    final width = _widthIn(constraints);
    // Along with the thumb, the track is back.
    if (!isConfirmed && progress == 0 || width > _fullWidth) _fullWidth = width;
    final [label, fill, ahead, behind, end, thumb] = [
      for (final slot in _Slot.values) childForSlot(slot)!,
    ];
    final limits = _limitsOfWords(_fullWidth);
    for (final words in [label, ahead, behind]) {
      words.layout(limits, parentUsesSize: true);
    }
    // What is ahead and behind says the same.
    size = _sizeIn(constraints, _largest((words) => words.size.height));
    final height = size.height;
    final way = max(0.0, width - thumbWidth), at = way * progress;

    void fix(RenderBox child, double start, double width) {
      child.layout(
        BoxConstraints.tight(Size(width, height)),
        parentUsesSize: true,
      );
      _put(child, start);
    }

    fix(fill, 0, min(width, at + thumbWidth));
    fix(end, way, thumbWidth);
    thumb.layout(
      BoxConstraints(
        maxWidth: max(width, thumbWidth),
        maxHeight: hasThumbHeight ? double.infinity : height,
      ),
      parentUsesSize: true,
    );
    _put(thumb, at + (thumbWidth - thumb.size.width) / 2);

    // As soon as a part of the words is missing, they are on their way out. So
    // nobody sees two halves of them.
    double visible(double share) => ((share - 0.75) / 0.25).clamp(0, 1);
    final before = alwaysNeedsCompositing;
    _ahead = visible(
      _putWords(
        ahead,
        from: at + thumbWidth + _gap,
        to: width - _gap,
        isAtEnd: true,
      ),
    );
    _behind =
        (1 - _ahead) *
        visible(_putWords(behind, from: _gap, to: at - _gap, isAtEnd: false));
    if (alwaysNeedsCompositing != before) markNeedsCompositingBitsUpdate();
  }

  /// How visible something is.
  double _opacityOf(_Slot slot) => switch (slot) {
    _Slot.label => 0,
    // At the start, there is only the thumb.
    _Slot.fill => _slide.progress > 0 ? 1 : 0,
    _Slot.ahead => _ahead,
    _Slot.behind => _behind,
    _Slot.end || _Slot.thumb => 1,
  };

  @override
  bool paintsChild(RenderBox child) =>
      _opacityOf(_Slot.values.firstWhere((it) => childForSlot(it) == child)) >
      0;

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final slot in _Slot.values) {
      final child = childForSlot(slot)!, layer = _layers[slot];
      final place = offset + _placeOf(child), opacity = _opacityOf(slot);
      if (opacity == 0 || opacity == 1) layer?.layer = null;
      if (opacity == 0) continue;
      if (opacity == 1) {
        context.paintChild(child, place);
        continue;
      }
      layer!.layer = context.pushOpacity(
        place,
        (opacity * 255).round(),
        (context, offset) => context.paintChild(child, offset),
        oldLayer: layer.layer,
      );
    }
  }

  @override
  void dispose() {
    for (final layer in _layers.values) {
      layer.layer = null;
    }
    super.dispose();
  }
}
