import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart' show FlexParentData, RenderFlex;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A dot for each page, such as below some pictures that somebody swipes
/// through.
///
/// ```dart
/// StyledPageDots(
///   page: page,
///   pageCount: pictures.length,
///   onPageChanged: (page) => controller.animateToPage(
///     page,
///     duration: const Duration(milliseconds: 300),
///     curve: Curves.easeOut,
///   ),
/// )
/// ```
///
/// A click goes to the page of that dot. For a finger, the dots are too close
/// to each other, so a tap goes to the next page on that side. The arrow keys
/// do the same.
///
/// If there are many pages, there are only some dots around the current one.
/// The others come in from the sides.
class StyledPageDots extends StatefulWidget {
  /// Creates the dots.
  const StyledPageDots({
    super.key,
    required this.page,
    required this.pageCount,
    this.onPageChanged,
    this.dotStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(
         page >= 0 && (page < pageCount || page == 0),
         'The first page is 0, and the last one is pageCount - 1.',
       );

  /// The current page. The first one is 0.
  final int page;

  /// How many pages there are.
  final int pageCount;

  /// Called with the page that somebody wants to see. Without this, the dots
  /// only show where somebody is.
  final ValueChanged<int>? onPageChanged;

  /// What each dot looks like, on top of [StyledThemeData.pageDot]. That of the
  /// current page is in the state [WidgetState.selected].
  final Style? dotStyle;

  /// What a screen reader calls the dots, for example "Pictures". It also says
  /// which page it is.
  final String? semanticLabel;

  /// Knows whether the dots have the focus.
  final FocusNode? focusNode;

  /// Whether they have the focus from the start.
  final bool autofocus;

  /// How many dots there are at most.
  static const _most = 7;

  @override
  State<StyledPageDots> createState() => _StyledPageDotsState();
}

class _StyledPageDotsState extends State<StyledPageDots> {
  late final RawFocusShown _focus;
  bool _isFocused = false;

  /// The pages of the dots that a mouse is on, and that somebody holds down.
  int? _hovered, _pressed;

  final _row = GlobalKey();

  /// The pages of all dots that are in the row now.
  List<int> _pages = const [];

  @override
  void initState() {
    super.initState();
    // This has to hear the key that brings the first focus.
    _focus = RawFocusShown((isShown) => setState(() => _isFocused = isShown));
  }

  @override
  void didUpdateWidget(StyledPageDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPageChanged != null || oldWidget.onPageChanged == null) return;
    // Then nothing notices a finger, a mouse or the keyboard any more.
    _hovered = _pressed = null;
    _focus.onFocusChange(false);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  int get _last => max(0, widget.pageCount - 1);

  void _goTo(int page) {
    final next = page.clamp(0, _last);
    if (next != widget.page) widget.onPageChanged?.call(next);
  }

  /// The page of the dot that is the closest one to this [place] on the screen.
  int _pageAt(Offset place) {
    final row = _row.currentContext!.findRenderObject()! as RenderFlex;
    final x = row.globalToLocal(place).dx;
    var closest = widget.page, least = double.infinity, index = 0;
    row.visitChildren((child) {
      final start = (child.parentData! as FlexParentData).offset.dx;
      final far = (x - start - (child as RenderBox).size.width / 2).abs();
      if (far < least) (closest, least) = (_pages[index], far);
      index++;
    });
    return closest;
  }

  void _onTapUp(TapUpDetails details) {
    final closest = _pageAt(details.globalPosition), page = widget.page;
    _goTo(
      details.kind == PointerDeviceKind.touch
          ? page + (closest - page).sign
          : closest,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || isWithCommand) return KeyEventResult.ignored;
    final forward = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final target = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => widget.page + forward,
      LogicalKeyboardKey.arrowLeft => widget.page - forward,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => _last,
      _ => null,
    };
    if (target == null) return KeyEventResult.ignored;
    _goTo(target);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final StyledPageDots(:page, :pageCount, :onPageChanged) = widget;
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    String? nameOf(int page) => page < 0 || page >= pageCount
        ? null
        : words.positionLabel(page + 1, pageCount);

    const most = StyledPageDots._most;
    final first = max(0, min(page - most ~/ 2, pageCount - most));
    final end = min(pageCount, first + most);
    final dots = FittedBox(
      fit: BoxFit.scaleDown,
      child: ComeAndGo(
        direction: Axis.horizontal,
        builder: (context, children) {
          _pages = [
            for (final dot in children) ComeAndGo.numberOf(dot)!.toInt(),
          ];
          return Row(
            key: _row,
            mainAxisSize: MainAxisSize.min,
            children: children,
          );
        },
        children: [
          for (var dot = first; dot < end; dot++)
            KeyedSubtree(
              key: PartKey(dot),
              child: _dot(base, dot, first: first, end: end),
            ),
        ],
      ),
    );
    if (onPageChanged == null) {
      return Semantics(
        container: true,
        label: widget.semanticLabel,
        value: nameOf(page),
        child: dots,
      );
    }
    void hover(int? page) {
      if (page != _hovered) setState(() => _hovered = page);
    }

    void press(int? page) {
      if (page != _pressed) setState(() => _pressed = page);
    }

    final previous = nameOf(page - 1), next = nameOf(page + 1);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: nameOf(page),
      decreasedValue: previous,
      onDecrease: previous == null ? null : () => _goTo(page - 1),
      increasedValue: next,
      onIncrease: next == null ? null : () => _goTo(page + 1),
      child: Focus(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onFocusChange: _focus.onFocusChange,
        onKeyEvent: _onKey,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onHover: (event) => hover(_pageAt(event.position)),
          onExit: (_) => hover(null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapDown: (details) => press(_pageAt(details.globalPosition)),
            onTapUp: (details) {
              press(null);
              _onTapUp(details);
            },
            onTapCancel: () => press(null),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: base.target,
                minHeight: base.target,
              ),
              child: Hug(child: dots),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dot(BaseLook base, int dot, {required int first, required int end}) {
    final isCurrent = dot == widget.page;
    final states = {
      if (isCurrent) WidgetState.selected,
      if (isCurrent && _isFocused) WidgetState.focused,
      if (dot == _hovered) WidgetState.hovered,
      if (dot == _pressed) WidgetState.pressed,
    };
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        width: 8,
        height: 8,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: base.on(const Style(), base.tint(0.3), contrast: 3),
        shape: const StadiumBorder(),
        motion: base.slowMotion,
        hovered: Style(color: base.tint(0.8)),
        focused: base.focusRing,
        selected: Style(width: 20, color: base.accentLine),
      ),
      part: (theme) => theme.pageDot,
      own: widget.dotStyle,
      states: states,
      answersTo: answersToPress,
    );
    // The dots get smaller towards an end that isn't the end of the pages.
    double after(int others, {required bool hasMore}) =>
        hasMore && others < 2 ? 0.5 + 0.25 * others : 1;
    return Place(
      look: look,
      child: MovingBox(
        style: Style(
          scale: min(
            after(dot - first, hasMore: first > 0),
            after(end - 1 - dot, hasMore: end < widget.pageCount),
          ),
          motion: look.motion,
        ),
        child: Part(look: lookInside(look), states: states),
      ),
    );
  }
}
