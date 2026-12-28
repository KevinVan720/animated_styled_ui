import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/tooltip.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/scaled.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A list that stays at its end while new rows come in there, such as a chat or
/// a log.
///
/// ```dart
/// StyledFollowEnd(
///   controller: controller,
///   newCount: unread,
///   onFollowingChanged: (isFollowing) => setState(() {
///     this.isFollowing = isFollowing;
///     unread = 0;
///   }),
///   child: ListView(controller: controller, children: messages),
/// )
/// ```
///
/// As soon as somebody scrolls up, it stays where they are, whatever comes in.
/// Then there is a round button in front of it that goes back to the end. With
/// a [newCount], it gets wider and says how many rows are new.
///
/// The button is never outside of the list, so it doesn't cover a field for
/// text below that. It also stays above the keyboard and the system's own bar.
class StyledFollowEnd extends StatelessWidget {
  /// Is around a list.
  const StyledFollowEnd({
    super.key,
    required this.controller,
    this.keepInView,
    this.alignment = Alignment.bottomCenter,
    this.newCount = 0,
    this.newLabel,
    this.onFollowingChanged,
    this.semanticLabel,
    this.style,
    required this.child,
  }) : assert(newCount >= 0);

  /// The controller of the list.
  final ScrollController controller;

  /// The key of a row that has to stay on the screen, such as the last question
  /// of a chat. As soon as that is at the top, the list stands still. So
  /// somebody can read a long answer from its start.
  ///
  /// If this is a new one, the list goes there from wherever it is. So they
  /// always see what they have just sent.
  final GlobalKey? keepInView;

  /// Where the button is in front of the list.
  final AlignmentGeometry alignment;

  /// How many rows have come since somebody has scrolled up. The app has to
  /// count them.
  final int newCount;

  /// The text for a [newCount], such as "3 new messages". Without this, it is
  /// "3 new" in the language of the app.
  final String Function(int count)? newLabel;

  /// Called with false when somebody leaves the end of the list, and with true
  /// when they are back there.
  final ValueChanged<bool>? onFollowingChanged;

  /// What the button does, for its tooltip and for a screen reader. Without
  /// this, it is "Go to the newest" in the language of the app.
  final String? semanticLabel;

  /// What the button looks like, on top of [StyledThemeData.followEnd]. Its
  /// [Style.margin] is how far it is from the edges, and its [Style.hidden] is
  /// how it comes and goes. Its [Style.motion] is also how the list gets to its
  /// end.
  final Style? style;

  /// The list, or anything else that scrolls up and down. The newest row has to
  /// be the last one.
  final Widget child;

  @override
  Widget build(BuildContext context) => RawFollowEnd(
    controller: controller,
    keepInView: keepInView,
    alignment: alignment,
    onFollowingChanged: onFollowingChanged,
    motion: rawMotionOf(_lookIn(context, style).motion),
    builder: (context, details, child) => _InFront(
      controller: controller,
      goesToEnd: keepInView == null,
      children: [
        child,
        Positioned.fill(
          child: _WayBack(
            controller: controller,
            details: details,
            count: newCount,
            newLabel: newLabel,
            semanticLabel: semanticLabel,
            style: style,
          ),
        ),
      ],
    ),
    child: child,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'alignment',
          alignment,
          defaultValue: Alignment.bottomCenter,
        ),
      )
      ..add(IntProperty('newCount', newCount, defaultValue: 0))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

/// What the button looks like in some [states]: a circle, or something longer
/// if it [hasText].
Style _lookIn(
  BuildContext context,
  Style? own, {
  bool hasText = false,
  Set<WidgetState> states = const {},
}) {
  final base = BaseLook.of(context);
  final plain = ButtonKind.secondary.builtIn(base, isOn: false);
  return lookOf(
    context,
    base: base,
    plain: _floating(plain, base).merge(
      Style(
        minWidth: 36,
        minHeight: 36,
        margin: const EdgeInsets.all(12),
        padding: hasText
            ? const EdgeInsetsDirectional.fromSTEB(10, 8, 14, 8)
            : const EdgeInsetsDirectional.all(8),
        // It is round, unless a theme wants sharper corners than usual.
        shape: base.radius < 8 ? base.corners(2.25) : const StadiumBorder(),
        shadows: BaseLook.shadows,
        textStyle: const TextStyle(fontSize: 14),
        motion: base.slowMotion,
        hidden: const Style(opacity: 0, scale: 0.8),
      ),
    ),
    kind: (theme) => switch ((theme.button, theme.secondaryButton)) {
      (null, null) => null,
      (final form, final button) => _floating(
        withoutColors(form ?? const Style()).merge(button),
        base,
      ),
    },
    part: (theme) => theme.followEnd,
    own: own,
    // Otherwise, it wouldn't be a circle.
    followsDensity: false,
    states: states,
    answersTo: answersToPress,
  );
}

/// The look of a [button] for one in front of a list. That has a size of its
/// own, and nobody can see the list through it.
Style _floating(Style button, BaseLook base) {
  Style? inState(Style? style) => style == null ? null : _floating(style, base);
  final Style(:color, :backdropBlur) = button;
  return Style(
    color: color == null || backdropBlur != null
        ? color
        : BaseLook.blend(color, base.page),
    gradient: button.gradient,
    image: button.image,
    overlayColor: button.overlayColor,
    shape: button.shape,
    side: button.side,
    shadows: button.shadows,
    insetShadows: button.insetShadows,
    outline: button.outline,
    clipBehavior: button.clipBehavior,
    opacity: button.opacity,
    backdropBlur: backdropBlur,
    offset: button.offset,
    offsetFraction: button.offsetFraction,
    scale: button.scale,
    turns: button.turns,
    transformAlignment: button.transformAlignment,
    textStyle: button.textStyle,
    mouseCursor: button.mouseCursor,
    motion: button.motion,
    painter: button.painter,
    hovered: inState(button.hovered),
    focused: inState(button.focused),
    pressed: inState(button.pressed),
  );
}

/// Where the list is, as soon as it has been laid out.
ScrollPosition? _positionOf(ScrollController controller) =>
    controller.hasClients && controller.position.hasContentDimensions
    ? controller.position
    : null;

/// The button that goes back to the end of the list.
class _WayBack extends StatefulWidget {
  const _WayBack({
    required this.controller,
    required this.details,
    required this.count,
    required this.newLabel,
    required this.semanticLabel,
    required this.style,
  });

  final ScrollController controller;
  final RawFollowEndDetails details;
  final int count;
  final String Function(int count)? newLabel;
  final String? semanticLabel;
  final Style? style;

  @override
  State<_WayBack> createState() => _WayBackState();
}

class _WayBackState extends State<_WayBack> {
  /// Whether it is there, or still on its way out.
  bool _isThere = false;

  /// How many rows are new. On its way out, it still has the last number.
  late int _count;

  @override
  void didUpdateWidget(_WayBack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.details.isFollowing) return;
    _count = widget.count;
    if (_isThere) return;
    _isThere = true;
    _covered = _coveredNow();
    _watch();
  }

  /// How much is covered of the list, such as by the system's own bar.
  late EdgeInsets _covered;
  bool _isWatching = false;

  /// Something around the list can change at any time. This only looks after
  /// each frame that there is anyway, and only while there is a button.
  void _watch() {
    if (_isWatching) return;
    _isWatching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isWatching = false;
      if (!mounted || !_isThere) return;
      final covered = _coveredNow();
      if (covered != _covered) setState(() => _covered = covered);
      if (!widget.details.isFollowing) _noticeTheEnd();
      _watch();
    });
  }

  /// The end can also come to somebody who doesn't scroll, if the list gets
  /// higher or loses its last rows. ui_core only looks at that if somebody
  /// scrolls. So this tells it the same as if they did.
  void _noticeTheEnd() {
    final list = _positionOf(widget.controller);
    if (list == null || list.extentAfter > 1) return;
    final context = list.context.storageContext;
    ScrollUpdateNotification(
      metrics: list.copyWith(),
      context: context,
      scrollDelta: 0,
    ).dispatch(context);
  }

  /// The [MediaQuery] only knows how much is covered at the edges of a page. The
  /// list can also be somewhere else, for example above a field.
  EdgeInsets _coveredNow() {
    final MediaQueryData(:padding, :viewInsets) = MediaQuery.of(context);
    final edges = padding + viewInsets;
    final page = context
        .getElementForInheritedWidgetOfExactType<MediaQuery>()
        ?.findRenderObject();
    final list = context.findRenderObject();
    if (edges == EdgeInsets.zero ||
        page is! RenderBox ||
        list is! RenderBox ||
        !page.hasSize ||
        !list.hasSize ||
        // Then it moves along with something else.
        Scrollable.maybeOf(context, axis: Axis.vertical) != null) {
      return EdgeInsets.zero;
    }
    final Rect(:left, :top, :right, :bottom) = MatrixUtils.transformRect(
      list.getTransformTo(page),
      Offset.zero & list.size,
    );
    final Size(:width, :height) = page.size;
    return EdgeInsets.fromLTRB(
      (edges.left - left).clamp(0, edges.left),
      (edges.top - top).clamp(0, edges.top),
      (right - width + edges.right).clamp(0, edges.right),
      (bottom - height + edges.bottom).clamp(0, edges.bottom),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isThere) return const SizedBox.shrink();
    final _WayBack(:details, :newLabel, :semanticLabel, :style) = widget;
    final RawFollowEndDetails(:isFollowing, :alignment, :toEnd) = details;
    final words = RawWidgetsLocalizations.of(context);
    final whatItDoes = semanticLabel ?? words.followEndLabel;
    final text = _count == 0 ? null : (newLabel ?? words.newCountLabel)(_count);
    Style lookIn(Set<WidgetState> states) =>
        _lookIn(context, style, hasText: text != null, states: states);
    final look = lookIn(const {});
    return Gliding(
      places: [alignment.x, alignment.y],
      padding: _covered,
      motion: look.motion,
      builder: (context, place) => ListenableBuilder(
        listenable: place,
        builder: (context, button) => Padding(
          padding: place.padding,
          child: Align(
            alignment: Alignment(place.values[0], place.values[1]),
            // In a list that is hardly higher than the button, all of it is
            // smaller.
            child: Scaled(child: button!),
          ),
        ),
        child: IgnorePointer(
          ignoring: isFollowing,
          child: ExcludeFocus(
            excluding: isFollowing,
            child: ExcludeSemantics(
              excluding: isFollowing,
              child: Place(
                look: look,
                child: OptionalTooltip(
                  message: text == null ? whatItDoes : null,
                  child: RawTapTargetPadding(
                    alignment: alignment,
                    child: RawButton(
                      onPressed: toEnd,
                      builder: (context, states, content) => LazyContainer(
                        style: lookInside(lookIn(states)),
                        states: states,
                        hidden: isFollowing,
                        onEnd: isFollowing
                            ? () => setState(() => _isThere = false)
                            : null,
                        child: Hug(child: content!),
                      ),
                      child: Semantics(
                        label: text ?? whatItDoes,
                        hint: text == null ? null : whatItDoes,
                        excludeSemantics: true,
                        child: IconsLikeText(
                          child: IconAndText(
                            icon: const StyledGlyph(RawGlyph.sortDescending),
                            spacing: 4,
                            motion: look.motion,
                            child: text == null
                                ? null
                                : Changing(
                                    value: text,
                                    order: _count,
                                    motion: look.motion,
                                    child: Text(text),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A list with a button in front of it. A wheel or a finger that moves on the
/// button scrolls the list, as if it was in there. Otherwise, a wheel would stop
/// as soon as the button appears below the mouse.
class _InFront extends Stack {
  const _InFront({
    required this.controller,
    required this.goesToEnd,
    required super.children,
  }) : super(fit: StackFit.passthrough);

  /// That of the list.
  final ScrollController controller;

  /// Whether the list never stands still before its end, unless somebody has
  /// scrolled up.
  final bool goesToEnd;

  @override
  RenderStack createRenderObject(BuildContext context) => _RenderInFront(
    controller,
    goesToEnd: goesToEnd,
    alignment: alignment,
    textDirection: Directionality.maybeOf(context),
    fit: fit,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderInFront renderObject,
  ) {
    super.updateRenderObject(context, renderObject);
    renderObject
      ..controller = controller
      ..goesToEnd = goesToEnd;
    // Its rows can also be drawn without what is around them.
    if (renderObject._extent == 0) renderObject.markNeedsPaint();
  }
}

class _RenderInFront extends RenderStack {
  _RenderInFront(
    this.controller, {
    required this.goesToEnd,
    super.alignment,
    super.textDirection,
    super.fit,
  });

  ScrollController controller;
  bool goesToEnd;

  /// How far the list could scroll when it was drawn the last time.
  double? _extent;

  /// Where a list ends is only known after it has been laid out. So ui_core gets
  /// there one frame later. If all of its rows are new, nobody should see the
  /// first ones before that.
  @override
  void paintStack(PaintingContext context, Offset offset) {
    if (_isStillAtItsStart()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) markNeedsPaint();
      });
    } else {
      super.paintStack(context, offset);
    }
  }

  bool _isStillAtItsStart() {
    final position = _positionOf(controller);
    if (position == null) return false;
    final before = _extent;
    _extent = position.maxScrollExtent - position.minScrollExtent;
    if (before == null) return position.extentAfter > 0;
    // It could not scroll. If it only gets a little longer, it glides.
    return goesToEnd &&
        before == 0 &&
        position.extentBefore == 0 &&
        position.extentAfter > position.viewportDimension;
  }

  /// Nothing beside a list can be on a line with one of its texts, and not with
  /// the button either, which isn't always there.
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final list = firstChild!, button = lastChild!;
    if (!button.hitTest(result, position: position)) {
      return list.hitTest(result, position: position);
    }
    // What scrolls the list is around its rows. They don't get anything.
    final behind = BoxHitTestResult();
    list.hitTest(behind, position: position);
    final path = [...behind.path];
    final context = _positionOf(controller)?.context.notificationContext;
    final scrolls = context?.findRenderObject();
    final around = path.indexWhere((entry) => entry.target == scrolls);
    if (around < 0) return true;
    final rows = path.lastIndexWhere(
      (entry) => entry.target is RenderAbstractViewport,
      around,
    );
    for (final entry in path.skip(rows + 1)) {
      if (entry case BoxHitTestEntry(:final target, :final transform)) {
        result.addWithRawTransform(
          transform: transform,
          position: position,
          hitTest: (result, position) {
            result.add(BoxHitTestEntry(target, position));
            return true;
          },
        );
      }
    }
    return true;
  }
}
