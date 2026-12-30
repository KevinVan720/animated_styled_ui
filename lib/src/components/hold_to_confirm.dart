import 'dart:math' show max;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/confirming.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A button that somebody has to hold until it is full. This is for something
/// that should never happen by accident, such as deleting an account.
///
/// ```dart
/// StyledHoldToConfirm(
///   label: 'Hold to delete',
///   doneLabel: 'Deleted',
///   isDestructiveAction: true,
///   onConfirm: () => api.delete(account),
/// )
/// ```
///
/// If somebody lets go too early, it gets empty again, and says to keep holding.
/// When it is full, it calls [onConfirm]. As long as that takes, there is a
/// progress ring beside the words, and then a check mark. If there is an error,
/// it gets empty, and somebody can try it again.
///
/// The enter key and the space bar can also be held. A screen reader has two
/// buttons instead, one after the other.
///
/// After that, it stays as it is. With another [key], it starts again.
class StyledHoldToConfirm extends StatelessWidget {
  /// Creates a button to hold.
  const StyledHoldToConfirm({
    super.key,
    required this.label,
    this.workingLabel,
    this.doneLabel,
    required this.onConfirm,
    this.onError,
    this.duration = const Duration(milliseconds: 1100),
    this.icon,
    this.isDestructiveAction = false,
    this.style,
    this.fillStyle,
    this.focusNode,
    this.autofocus = false,
  });

  /// What it does, such as "Hold to delete".
  final String label;

  /// What it says instead while [onConfirm] goes on, and when it is done.
  /// Without them, that is "Working" and "Done" in the language of the app.
  final String? workingLabel, doneLabel;

  /// Called when it is full. If this returns a [Future], the button shows that
  /// something goes on until that is there. Without this, it is disabled.
  final RawConfirmCallback? onConfirm;

  /// Called with an error from [onConfirm]. Without this, Flutter reports it.
  final RawConfirmErrorCallback? onError;

  /// How long somebody has to hold it.
  final Duration duration;

  /// What is before the [label].
  final Widget? icon;

  /// Whether nobody can undo it. Then it has the color of errors.
  final bool isDestructiveAction;

  /// What the button looks like, on top of [StyledThemeData.holdToConfirm].
  ///
  /// It is in the state [WidgetState.pressed] while somebody holds it, in the
  /// state [WidgetState.selected] after that, and in the state
  /// [WidgetState.error] if it has failed.
  final Style? style;

  /// What fills it, on top of [StyledThemeData.holdToConfirmFill]. Its
  /// [Style.textStyle] is that of the words where it has come.
  final Style? fillStyle;

  /// Lets you give it the focus.
  final FocusNode? focusNode;

  /// Whether it has the focus at the start.
  final bool autofocus;

  Style _lookIn(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      withErrorText(
        base,
        states,
        isDestructive: isDestructiveAction,
        own: style,
        (own) => lookOf(
          context,
          base: base,
          plain: ButtonKind.secondary
              .builtIn(base, isOn: false)
              .merge(Style(color: base.tint(0.09))),
          formOf: (theme) => theme.button,
          // It is a button that isn't filled yet.
          part: (theme) =>
              theme.secondaryButton?.merge(theme.holdToConfirm) ??
              theme.holdToConfirm,
          own: own,
          states: states,
          answersTo: const {WidgetState.hovered},
        ),
      );

  Style _fillIn(BuildContext context, BaseLook box, Set<WidgetState> states) =>
      lookOf(
        context,
        base: box,
        plain: Style(
          color: isDestructiveAction ? box.error : box.accent,
          textStyle: TextStyle(
            color: isDestructiveAction
                ? box.textOn(box.error, BaseLook.white)
                : box.onAccent,
          ),
          motion: box.slowMotion,
        ),
        kind: (theme) => paintOf(
          isDestructiveAction ? theme.destructiveButton : theme.button,
          hasSide: false,
        ),
        part: partFor(
          (theme) => theme.holdToConfirmFill,
          isDestructive: isDestructiveAction,
        ),
        own: fillStyle,
        states: states,
      );

  /// What is in the button, in the colors around it.
  Widget _content(BuildContext context, RawConfirmDetails details) {
    final base = BaseLook.of(context);
    Widget words(String text) => Text(text, textAlign: TextAlign.center);
    final isBusy =
        details.state == RawWorkState.working ||
        details.state == RawWorkState.done;
    return IconsLikeText(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // It isn't smaller than at the start, so nothing around it moves when
          // it says something shorter.
          Visibility.maintain(
            visible: false,
            child: IconAndText(icon: icon, child: words(label)),
          ),
          IconAndText(
            icon: icon == null && !isBusy
                ? null
                : WorkSign(state: details.state, icon: icon),
            child: Changing(
              value: details.label,
              motion: base.slowMotion,
              child: words(details.label),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final atRest = _lookIn(context, base, {
      if (onConfirm == null) WidgetState.disabled,
    });
    final Size(:width, :height) = RawTapTargets.of(context).sizeOn();
    return Place(
      look: atRest,
      child: _GetsEmpty(
        focusNode: focusNode,
        builder: (context, node, onDetails) => RawHoldToConfirm(
          label: label,
          workingLabel: workingLabel,
          doneLabel: doneLabel,
          onConfirm: onConfirm,
          onError: onError,
          duration: duration,
          focusNode: node,
          autofocus: autofocus,
          // Nothing is emptier than empty, so it can't go back any further.
          motion: rawMotionOf(switch (atRest.motion) {
            SpringMotion(:final duration) => SpringMotion(duration: duration),
            final motion => motion,
          }),
          builder: (context, details) {
            onDetails(details);
            final states = confirmingStates(details);
            final look = _lookIn(context, base, states);
            final fill = _fillIn(context, base.inside(look), states);
            final share = details.progress;
            // A finger can also touch it a little beside a small one.
            return ConstrainedBox(
              constraints: BoxConstraints(minWidth: width, minHeight: height),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Part(
                  look: lookInside(look, isAligned: false).merge(
                    const Style(
                      padding: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                    ),
                  ),
                  states: states,
                  child: Gliding(
                    places: const [],
                    padding: paddingOf(context, look),
                    motion: look.motion,
                    builder: (context, places) => _Filling(
                      share: share,
                      space: places,
                      alignment: (look.childAlignment ?? Alignment.center)
                          .resolve(Directionality.of(context)),
                      fillShape: fill.shape ?? const RoundedRectangleBorder(),
                      textDirection: Directionality.of(context),
                      content: _content(context, details),
                      fill: Part(look: lookInside(fill), states: states),
                      contentOnFill: share == 0
                          ? null
                          : MovingBox(
                              style: Style(
                                textStyle: fill.textStyle,
                                motion: fill.motion,
                              ),
                              child: Builder(
                                builder: (context) =>
                                    _content(context, details),
                              ),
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

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(StringProperty('workingLabel', workingLabel, defaultValue: null))
      ..add(StringProperty('doneLabel', doneLabel, defaultValue: null))
      ..add(DiagnosticsProperty<Duration>('duration', duration))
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

/// Takes care that a button to hold gets empty when somebody lets go of it.
///
/// After a very short click, nothing has come yet. Then ui_core goes on to fill
/// the button, although nobody holds it, and the next click would already
/// confirm it. But it gets empty if somebody holds a key and lets go of that, so
/// this does the same.
class _GetsEmpty extends StatefulWidget {
  const _GetsEmpty({required this.focusNode, required this.builder});

  final FocusNode? focusNode;

  /// Builds the button with this node. The function has to get everything that
  /// the button says about itself.
  final Widget Function(
    BuildContext context,
    FocusNode node,
    ValueChanged<RawConfirmDetails> onDetails,
  )
  builder;

  @override
  State<_GetsEmpty> createState() => _GetsEmptyState();
}

class _GetsEmptyState extends State<_GetsEmpty> {
  FocusNode? _ownNode;
  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  bool _isEmpty = true;

  void _onDetails(RawConfirmDetails details) {
    final wasEmpty = _isEmpty;
    _isEmpty = details.progress == 0;
    if (!wasEmpty || _isEmpty || details.states.contains(WidgetState.pressed)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      const key = LogicalKeyboardKey.space, place = PhysicalKeyboardKey.space;
      for (final event in const [
        KeyDownEvent(
          physicalKey: place,
          logicalKey: key,
          timeStamp: Duration.zero,
        ),
        KeyUpEvent(
          physicalKey: place,
          logicalKey: key,
          timeStamp: Duration.zero,
        ),
      ]) {
        _node.onKeyEvent?.call(_node, event);
      }
    });
  }

  @override
  void dispose() {
    _ownNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _node, _onDetails);
}

enum _Slot { content, fill, contentOnFill }

/// Lays out what is in the button: its content, and what fills it from the
/// start, with the same content on top of that.
class _Filling extends SlottedMultiChildRenderObjectWidget<_Slot, RenderBox> {
  const _Filling({
    required this.share,
    required this.space,
    required this.alignment,
    required this.fillShape,
    required this.textDirection,
    required this.content,
    required this.fill,
    required this.contentOnFill,
  });

  /// How full it is, from 0 to 1.
  final double share;

  /// How much space is around the content. If that changes, it moves there.
  final Glide space;

  final Alignment alignment;
  final ShapeBorder fillShape;
  final TextDirection textDirection;
  final Widget content, fill;
  final Widget? contentOnFill;

  @override
  Iterable<_Slot> get slots => _Slot.values;

  @override
  Widget? childForSlot(_Slot slot) => switch (slot) {
    _Slot.content => content,
    _Slot.fill => fill,
    _Slot.contentOnFill => contentOnFill,
  };

  @override
  _RenderFilling createRenderObject(BuildContext context) =>
      _RenderFilling(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFilling).filling = this;
}

class _RenderFilling extends RenderBox
    with SlottedContainerRenderObjectMixin<_Slot, RenderBox> {
  _RenderFilling(this._filling);

  _Filling _filling;
  set filling(_Filling value) {
    _filling = value;
    markNeedsLayout();
  }

  EdgeInsets get _padding => _filling.space.padding;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    // It stays the same one.
    _filling.space.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _filling.space.removeListener(markNeedsLayout);
    super.detach();
  }

  final _empty = LayerHandle<ClipPathLayer>();
  final _full = LayerHandle<ClipPathLayer>();

  RenderBox get _content => childForSlot(_Slot.content)!;

  BoxConstraints _inside(BoxConstraints limits) =>
      limits.loosen().deflate(_padding);

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    _padding.inflateSize(_content.getDryLayout(_inside(constraints))),
  );

  Offset _placeIn(Size size, Size content) {
    final EdgeInsets(:deflateSize, :topLeft) = _padding;
    return topLeft +
        _filling.alignment.alongOffset(deflateSize(size) - content as Offset);
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final limits = _inside(constraints);
    final line = _content.getDryBaseline(limits, baseline);
    if (line == null) return null;
    final size = getDryLayout(constraints);
    return _placeIn(size, _content.getDryLayout(limits)).dy + line;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final line = _content.getDistanceToActualBaseline(baseline);
    return line == null ? null : _placeOf(_content).dy + line;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _content.getMinIntrinsicWidth(double.infinity) + _padding.horizontal;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _content.getMaxIntrinsicWidth(double.infinity) + _padding.horizontal;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _content.getMinIntrinsicHeight(max(0, width - _padding.horizontal)) +
      _padding.vertical;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  Offset _placeOf(RenderBox child) =>
      (child.parentData! as BoxParentData).offset;

  /// Where the fill is.
  Rect get _filled {
    final width = size.width * _filling.share;
    return switch (_filling.textDirection) {
      TextDirection.ltr => Rect.fromLTWH(0, 0, width, size.height),
      TextDirection.rtl => Rect.fromLTWH(
        size.width - width,
        0,
        width,
        size.height,
      ),
    };
  }

  @override
  void performLayout() {
    final limits = _inside(constraints);
    final contents = [_content, ?childForSlot(_Slot.contentOnFill)];
    for (final content in contents) {
      content.layout(limits, parentUsesSize: true);
    }
    size = constraints.constrain(_padding.inflateSize(_content.size));
    for (final content in contents) {
      (content.parentData! as BoxParentData).offset = _placeIn(
        size,
        content.size,
      );
    }
    final fill = childForSlot(_Slot.fill)!;
    fill.layout(BoxConstraints.tight(_filled.size));
    (fill.parentData! as BoxParentData).offset = _filled.topLeft;
  }

  @override
  bool paintsChild(RenderBox child) => child == childForSlot(_Slot.content)
      ? _filling.share < 1
      : _filling.share > 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    void paint(PaintingContext context, Offset offset, _Slot slot) {
      final child = childForSlot(slot)!;
      context.paintChild(child, offset + _placeOf(child));
    }

    final _Filling(:share, :fillShape, :textDirection) = _filling;
    if (share == 0) {
      _empty.layer = _full.layer = null;
      return paint(context, offset, _Slot.content);
    }
    if (share == 1) {
      _empty.layer = _full.layer = null;
      paint(context, offset, _Slot.fill);
      return paint(context, offset, _Slot.contentOnFill);
    }
    // The same words, in one color up to the edge of the fill, and in the other
    // one after it.
    final all = Offset.zero & size;
    final full = fillShape.getOuterPath(_filled, textDirection: textDirection);
    void cut(LayerHandle<ClipPathLayer> handle, Path path, _Slot slot) =>
        handle.layer = context.pushClipPath(
          needsCompositing,
          offset,
          all,
          path,
          (context, offset) => paint(context, offset, slot),
          oldLayer: handle.layer,
        );
    cut(
      _empty,
      Path.combine(PathOperation.difference, Path()..addRect(all), full),
      _Slot.content,
    );
    paint(context, offset, _Slot.fill);
    cut(_full, full, _Slot.contentOnFill);
  }

  @override
  void dispose() {
    _empty.layer = _full.layer = null;
    super.dispose();
  }
}
