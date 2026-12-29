import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// A [StyledContainer] that is only there once it has something to do.
///
/// Many parts of a component are only a text with some space around it, or
/// something that could go away and never does, or an error that isn't there
/// yet. A container is a lot of work for that, and a row of a list or a field
/// has up to eleven of them. So this starts without one, if it looks the same.
/// It gets one as soon as something changes, and moves to the new [style] in
/// that. The [child] keeps its state.
class LazyContainer extends StatefulWidget {
  /// Creates a box with a [style] that has none for any states.
  const LazyContainer({
    super.key,
    required this.style,
    this.states = const {},
    this.hidden = false,
    this.startsHidden = true,
    this.animations = const [],
    this.hasBegun = false,
    this.ground,
    this.onEnd,
    this.empty,
    this.child,
  });

  /// What it looks like.
  final Style style;

  /// The states for a [Style.painter].
  final Set<WidgetState> states;

  /// Whether it goes away, see [StyledContainer.hidden].
  final bool hidden;

  /// Whether it comes from its [Style.hidden].
  final bool startsHidden;

  /// What it does on its way, see [StyledContainer.animations].
  final List<Keyframes> animations;

  /// Whether the [animations] have begun. Until then, it has to look the same
  /// with them as without them, so it needs no container for that.
  final bool hasBegun;

  /// The color of the box, if it has one of its own. See [Ground].
  final Color? ground;

  /// Called when it has come to rest. Without a container, it always is.
  final VoidCallback? onEnd;

  /// What is there without a [child]. It should be nothing that anybody sees.
  final Widget? empty;

  /// What is in the box.
  final Widget? child;

  /// Whether it looks the same without a container.
  bool get _canWait => child == null
      ? hidden
      : !hidden &&
            !hasBegun &&
            style ==
                Style(
                  margin: style.margin,
                  padding: style.padding,
                  textStyle: style.textStyle,
                  textAlign: style.textAlign,
                  motion: style.motion,
                  hidden: style.hidden,
                );

  /// Whether both look the same without a container.
  bool _isLike(LazyContainer other) => child == null || other.child == null
      ? child == other.child
      : style.margin == other.style.margin &&
            style.padding == other.style.padding &&
            style.textStyle == other.style.textStyle &&
            style.textAlign == other.style.textAlign;

  /// Whether the look that it has now says anything about its size, or about a
  /// place in it. A new container can't move there before it knows how large its
  /// content is.
  bool get _isPlaced => switch (hidden ? style.hidden : style) {
    Style(
      width: null,
      height: null,
      minWidth: null,
      maxWidth: null,
      minHeight: null,
      maxHeight: null,
      selfAlignment: null,
      childAlignment: null,
    ) ||
    null => false,
    _ => true,
  };

  @override
  StatefulElement createElement() => _LazyContainerElement(this);

  @override
  State<LazyContainer> createState() => _LazyContainerState();
}

/// Builds a second time in the same frame if there is a new container. That
/// has to start with the look from before, or it couldn't move from there.
class _LazyContainerElement extends StatefulElement {
  _LazyContainerElement(super.widget);

  @override
  void performRebuild() {
    super.performRebuild();
    if ((state as _LazyContainerState)._goesOn) super.performRebuild();
  }
}

class _LazyContainerState extends State<LazyContainer> {
  /// Whether there is a container.
  late bool _hasBox;

  /// Keeps the state of the child when that gets into a container. If it is in
  /// one from the start, nothing has to be kept.
  late final GlobalKey? _place;

  @override
  void initState() {
    super.initState();
    final LazyContainer(:style, :hidden, :startsHidden, :_canWait) = widget;
    _hasBox = !_canWait || !hidden && startsHidden && style.hidden != null;
    _place = _hasBox ? null : GlobalKey();
  }

  Widget? get _content => switch (widget.child) {
    final child? when _place != null => KeyedSubtree(key: _place, child: child),
    final child => child,
  };

  /// What it was before it got a container, until that is there.
  LazyContainer? _before;

  /// How large it was then, without its margin.
  Size? _size;

  /// Whether a new container comes from its [Style.hidden].
  late bool _startsHidden = widget.startsHidden;

  /// Whether the new container is there, and can go on to the new look.
  ///
  /// If it gets a certain width, for example, it first has to know how large
  /// its content is. Then it goes on in the next frame.
  bool get _goesOn {
    if (_before == null) return false;
    if (widget.style.motion == StyleMotion.none || !widget._isPlaced) {
      _before = null;
      return true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _before = null);
    });
    return false;
  }

  @override
  void didUpdateWidget(LazyContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hasBox || widget._canWait && widget._isLike(oldWidget)) return;
    _hasBox = true;
    _startsHidden = oldWidget.child == null;
    if (_startsHidden) return;
    _before = oldWidget;
    if (context.findRenderObject() case RenderBox(hasSize: true, :final size)) {
      _size = (oldWidget.style.margin ?? EdgeInsets.zero)
          .resolve(Directionality.maybeOf(context))
          .deflateSize(size);
    }
  }

  /// The look of a new container that closes, for this frame. Null if it can't
  /// start to close yet.
  ///
  /// It can only come from its [Style.hidden]. So that is the look of the one
  /// [before], and the closed look is its own.
  Style? _closingFrom(LazyContainer before) {
    final size = _size, closed = widget.style.hidden;
    if (size == null || !widget.hidden || closed == null) return null;
    final Style(:width, :height, :opacity, :offset) = closed;
    // These are the ones that have to be something else at the start.
    if (closed !=
        Style(width: width, height: height, opacity: opacity, offset: offset)) {
      return null;
    }
    final open = Style(
      width: width == null ? null : size.width,
      height: height == null ? null : size.height,
      opacity: 1,
      offset: Offset.zero,
    );
    return before.style.merge(closed).merge(Style(hidden: open));
  }

  @override
  Widget build(BuildContext context) {
    if (_hasBox) {
      final before = _before;
      final closing = before == null ? null : _closingFrom(before);
      return StyledContainer.controlled(
        style: closing ?? (before ?? widget).style,
        states: widget.states,
        hidden: before == null && widget.hidden,
        startsHidden: closing != null || _startsHidden,
        animations: widget.animations,
        onEnd: widget.onEnd,
        child: switch (_content) {
          final content? => _inBox(content),
          null => widget.empty,
        },
      );
    }
    var content = _content;
    // Without a child, a container is as wide as it can be.
    if (content == null) return widget.empty ?? const Align(heightFactor: 1);
    final Style(:textStyle, :textAlign, :margin, :padding) = widget.style;
    if (widget.ground != null || textStyle != null || textAlign != null) {
      content = _inBox(content);
    }
    if (textStyle?.color case final color?) {
      content = IconTheme(
        data: IconTheme.of(context).copyWith(color: color),
        child: content,
      );
    }
    if (textStyle != null || textAlign != null) {
      final texts = DefaultTextStyle.of(context);
      content = DefaultTextStyle(
        style: texts.style.merge(textStyle),
        textAlign: textAlign ?? texts.textAlign,
        softWrap: texts.softWrap,
        overflow: texts.overflow,
        maxLines: texts.maxLines,
        textWidthBasis: texts.textWidthBasis,
        textHeightBehavior: texts.textHeightBehavior,
        child: RestingTextStyle(
          style: RestingTextStyle.of(context).merge(textStyle),
          child: content,
        ),
      );
    }
    final space = margin == null || padding == null
        ? margin ?? padding
        : margin.add(padding);
    return space == null ? content : Padding(padding: space, child: content);
  }

  /// The [content], which knows what is around it. A single text doesn't have to.
  Widget _inBox(Widget content) => switch (widget.child) {
    Text() || ButtonContent(child: Text()) => content,
    _ => Ground.inBox(
      context,
      look: widget.style,
      color: widget.ground,
      child: content,
    ),
  };
}
