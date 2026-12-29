import 'dart:async';
import 'dart:math' show max;

import 'package:animated_styled_ui/src/cancelable_drag.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/fader.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/row_actions.dart';
import 'package:animated_styled_ui/src/scaled.dart';
import 'package:animated_styled_ui/src/swiped.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One of the buttons behind a row with [StyledSwipeActions].
@immutable
class StyledSwipeAction {
  /// Creates a button.
  const StyledSwipeAction({
    required this.label,
    this.icon,
    this.isDestructiveAction = false,
    this.style,
    required this.onPressed,
  });

  /// What it does, in one or two words.
  final String label;

  /// What is above the [label], usually an [Icon].
  final Widget? icon;

  /// Whether nobody can undo it, such as "Delete". Then it has the color of an
  /// error, and a full swipe takes the row away.
  final bool isDestructiveAction;

  /// What it looks like, on top of [StyledThemeData.swipeAction]. It is also in
  /// the state [WidgetState.pressed] while somebody only has to let go of the
  /// row for it.
  final Style? style;

  /// Called for a tap or a full swipe.
  final VoidCallback onPressed;
}

/// A row with buttons behind it, which a finger swipes to the side to get there.
///
/// ```dart
/// StyledSwipeActions(
///   endActions: [
///     StyledSwipeAction(
///       label: 'Delete',
///       icon: const Icon(deleteIcon),
///       isDestructiveAction: true,
///       onPressed: delete,
///     ),
///   ],
///   child: const Text('Call Ada'),
/// )
/// ```
///
/// After half of the way, the row stays open until somebody taps on one of the
/// buttons, or anywhere else. An arrow key opens it as well while something in
/// the row has the focus, and the escape key closes it. A screen reader finds
/// the actions at the row itself.
///
/// Many people don't try to swipe. So there should also be another way to do the
/// same, such as a menu.
class StyledSwipeActions extends StatefulWidget {
  /// Creates a row.
  const StyledSwipeActions({
    super.key,
    this.startActions = const [],
    this.endActions = const [],
    this.fullSwipe = true,
    required this.child,
  });

  /// What somebody finds by swiping towards the end. The first one is at the
  /// edge.
  final List<StyledSwipeAction> startActions;

  /// What somebody finds by swiping towards the start. The first one is at the
  /// edge.
  final List<StyledSwipeAction> endActions;

  /// Whether a long swipe does what the first of the actions does.
  final bool fullSwipe;

  /// The row.
  final Widget child;

  @override
  State<StyledSwipeActions> createState() => _StyledSwipeActionsState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        IterableProperty<String>('startActions', [
          for (final action in startActions) action.label,
        ], defaultValue: const <String>[]),
      )
      ..add(
        IterableProperty<String>('endActions', [
          for (final action in endActions) action.label,
        ], defaultValue: const <String>[]),
      )
      ..add(
        FlagProperty('fullSwipe', value: fullSwipe, ifFalse: 'no full swipe'),
      );
  }
}

// This isn't RawSwipeActions: nothing can measure that, such as an
// IntrinsicHeight, because it has a LayoutBuilder in it. And all of its actions
// are equally wide, also if a name needs more.
class _StyledSwipeActionsState extends State<StyledSwipeActions>
    with TickerProviderStateMixin {
  late final _swipe = Swipe(vsync: this);

  late final _fader = Fader(vsync: this);

  /// Which actions somebody sees, if any, and what they were at last.
  SwipeSide? _side;
  List<StyledSwipeAction> _shown = const [];

  /// How far a finger has moved the row, or null if there is none. It is less
  /// than nothing if the row goes to the start.
  double? _finger;

  /// Whether the finger only has to let go now for the first action.
  bool _isArmed = false;

  /// While the app may still take the row away.
  Timer? _waiting;

  final _all = FocusNode(skipTraversal: true, canRequestFocus: false),
      _buttons = FocusNode(skipTraversal: true, canRequestFocus: false);

  /// What had the focus before the actions got it.
  FocusNode? _before;

  /// Whether somebody scrolls the page with the row.
  ValueListenable<bool>? _isScrolling;

  bool get _isOpen => _swipe.goal == SwipeGoal.open;

  @override
  void initState() {
    super.initState();
    _buttons.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isScrolling?.removeListener(_onScroll);
    _isScrolling = Scrollable.maybeOf(
      context,
      axis: Axis.vertical,
    )?.position.isScrollingNotifier?..addListener(_onScroll);
  }

  @override
  void didUpdateWidget(StyledSwipeActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The app has built the row again, so it isn't gone.
    if (_waiting != null) return _close();
    final side = _side;
    if (side == null || _finger == null && !_isOpen) return;
    final actions = _actionsAt(side);
    if (actions.isEmpty) return _close();
    _shown = actions;
  }

  @override
  void dispose() {
    _waiting?.cancel();
    _isScrolling?.removeListener(_onScroll);
    _buttons.dispose();
    _all.dispose();
    _fader.dispose();
    _swipe.dispose();
    super.dispose();
  }

  List<StyledSwipeAction> _actionsAt(SwipeSide side) => switch (side) {
    SwipeSide.start => widget.startActions,
    SwipeSide.end => widget.endActions,
  };

  StyleMotion get _motion =>
      _lookOf(context, BaseLook.of(context), const {}).motion!;

  void _onScroll() {
    if (_isScrolling!.value && _isOpen) _close();
  }

  /// The arrow keys only open the row for the focus.
  void _onFocus() {
    if (!_buttons.hasFocus && _before != null && _isOpen) _close();
  }

  void _show(SwipeSide side, VoidCallback onReady) {
    setState(() {
      _side = side;
      _shown = _actionsAt(side);
    });
    _swipe.prepare(onReady);
  }

  /// Lets the row go somewhere, with the [speed] of a finger.
  void _go(SwipeGoal goal, {double speed = 0, VoidCallback? onThere}) {
    _waiting?.cancel();
    _waiting = null;
    void arrive() {
      if (!mounted) return;
      if (goal == SwipeGoal.closed) {
        setState(() => _side = _before = null);
        _swipe.spread(isWide: false, StyleMotion.none);
      }
      onThere?.call();
    }

    final motion = motionIn(context, _motion);
    if (canSlide(context) || motion == StyleMotion.none) {
      _swipe.go(goal, motion, speed: speed, onThere: arrive);
      setState(() {});
    } else {
      _fader.hideFor(() {
        setState(() => _swipe.go(goal, StyleMotion.none, onThere: arrive));
      }, motion);
    }
  }

  void _close() {
    if (_buttons.hasFocus) _before?.requestFocus();
    _go(SwipeGoal.closed);
  }

  /// The app may take the row away after a destructive [action]. If it doesn't,
  /// the row comes back.
  void _run(StyledSwipeAction action) {
    // Somebody can tap twice.
    if (_waiting != null || _swipe.goal == SwipeGoal.closed) return;
    if (!action.isDestructiveAction) {
      _close();
    } else {
      if (_buttons.hasFocus) _before?.requestFocus();
      _waiting = Timer(const Duration(seconds: 1), _close);
    }
    action.onPressed();
  }

  // The finger.

  double get _direction =>
      Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  void _onStart(DragStartDetails details) {
    _waiting?.cancel();
    _waiting = null;
    _fader.show();
    _finger = _swipe.shift * (_side == SwipeSide.end ? -1 : 1);
    _swipe.hold();
  }

  void _onUpdate(DragUpdateDetails details) {
    var place = _finger! + details.primaryDelta! * _direction;
    if (place > 0 && widget.startActions.isEmpty ||
        place < 0 && widget.endActions.isEmpty) {
      place = 0;
    }
    _finger = place;
    if (place != 0) {
      final side = place > 0 ? SwipeSide.start : SwipeSide.end;
      if (side != _side) _show(side, _follow);
    }
    _follow();
  }

  void _follow() {
    final finger = _finger;
    if (finger == null) return;
    _swipe.follow(finger.abs(), canGoFurther: widget.fullSwipe);
    final isArmed = widget.fullSwipe && _swipe.isFar;
    if (isArmed && !_isArmed) RawHaptics.of(context).thresholdCrossed?.call();
    _arm(isArmed);
  }

  void _arm(bool isArmed) {
    if (isArmed != _isArmed) setState(() => _isArmed = isArmed);
    _swipe.spread(isWide: isArmed, slideIn(context, _motion));
  }

  void _onEnd(double velocity, {bool isCanceled = false, bool isLate = false}) {
    if (_finger == null) return;
    // The actions are only there in the next frame after the first move.
    if (_side != null && !_swipe.isReady && !isLate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onEnd(velocity, isCanceled: isCanceled, isLate: true);
      });
      return;
    }
    final speed = velocity * _direction * (_side == SwipeSide.end ? -1 : 1);
    _finger = null;
    if (_isArmed && !isCanceled) {
      setState(() => _isArmed = false);
      final action = _shown.first;
      if (action.isDestructiveAction) {
        _go(SwipeGoal.away, speed: speed, onThere: () => _run(action));
      } else {
        _go(SwipeGoal.closed, speed: speed);
        action.onPressed();
      }
      return;
    }
    _arm(false);
    final stays =
        !isCanceled && speed > -300 && (speed > 300 || _swipe.openness >= 0.5);
    _go(stays ? SwipeGoal.open : SwipeGoal.closed, speed: speed);
  }

  // The keyboard.

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    bool isFor(LogicalKeyboardKey key) =>
        SingleActivator(key).accepts(event, HardwareKeyboard.instance);
    if (_isOpen && isFor(LogicalKeyboardKey.escape)) {
      _close();
      return KeyEventResult.handled;
    }
    if (needsKeys(context)) return KeyEventResult.ignored;
    final (toStart, toEnd) = _direction > 0
        ? (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight)
        : (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft);
    // The row goes where the arrow points to.
    final side = isFor(toStart)
        ? SwipeSide.end
        : isFor(toEnd)
        ? SwipeSide.start
        : null;
    if (side == null) return KeyEventResult.ignored;
    final first = _buttons.traversalDescendants.firstOrNull;
    if (_side == null) {
      if (_actionsAt(side).isEmpty) return KeyEventResult.ignored;
      _openFor(side);
    } else if (event is KeyRepeatEvent) {
      // Somebody holds the key that has opened it.
    } else if (!_buttons.hasFocus && side == _side) {
      _before = FocusManager.instance.primaryFocus;
      first?.requestFocus();
    } else if (!_buttons.hasFocus || side != _side && first!.hasFocus) {
      // It closes in the direction that it came from.
      _close();
    } else {
      // In a browser, Flutter would scroll the page with this key.
      FocusManager.instance.primaryFocus!.focusInDirection(
        isFor(LogicalKeyboardKey.arrowLeft)
            ? TraversalDirection.left
            : TraversalDirection.right,
      );
    }
    return KeyEventResult.handled;
  }

  void _openFor(SwipeSide side) {
    _before = FocusManager.instance.primaryFocus;
    void open() => _show(side, () {
      if (!_isOpen) _go(SwipeGoal.open);
      _buttons.traversalDescendants.firstOrNull?.requestFocus();
    });
    if (canSlide(context)) {
      open();
    } else {
      _fader.hideFor(() {
        open();
        _swipe.go(SwipeGoal.open, StyleMotion.none, onThere: null);
      }, motionIn(context, _motion));
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = {
      for (final action in [...widget.startActions, ...widget.endActions])
        CustomSemanticsAction(label: action.label): action.onPressed,
    };
    return TapRegion(
      // It isn't only enabled while the row is open, because Flutter doesn't
      // notice a change of that in a box of a fixed size.
      onTapOutside: _isOpen ? (_) => _close() : null,
      child: Focus(
        focusNode: _all,
        includeSemantics: false,
        onKeyEvent: _onKey,
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          gestures: {
            if (actions.isNotEmpty || _side != null)
              _Sideways: GestureRecognizerFactoryWithHandlers<_Sideways>(
                _Sideways.new,
                (drag) => drag
                  ..canGo = _canGo
                  ..onStart = _onStart
                  ..onUpdate = _onUpdate
                  ..onEnd = ((details) => _onEnd(
                    details.primaryVelocity ?? 0,
                    isCanceled: drag.wasCanceled,
                  )),
              ),
            if (_isOpen)
              TapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                    TapGestureRecognizer.new,
                    (tap) => tap.onTap = _close,
                  ),
          },
          child: MouseRegion(
            cursor: _isOpen ? SystemMouseCursors.click : MouseCursor.defer,
            child: FadeTransition(
              opacity: _fader.opacity,
              child: Swiped(
                swipe: _swipe,
                side: _side,
                actions: switch (_side) {
                  final side? => _strip(context, side),
                  null => null,
                },
                child: RawWebSemanticsActions(
                  actions: _side == null ? actions : const {},
                  child: RowActions(actions: actions, child: widget.child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Nobody can swipe to a side where nothing is, so that something around the
  /// row can use that, for example to go to another page.
  bool _canGo({required bool isRight}) =>
      _side != null ||
      _actionsAt(isRight == (_direction > 0) ? SwipeSide.start : SwipeSide.end)
          .isNotEmpty;

  Widget _strip(BuildContext context, SwipeSide side) => Focus(
    key: PartKey(side),
    focusNode: _buttons,
    includeSemantics: false,
    child: ComeAndGo(
      direction: Axis.horizontal,
      motion: _motion,
      builder: (context, children) =>
          SwipeStrip(swipe: _swipe, side: side, children: children),
      children: [
        for (final (index, action) in _shown.indexed)
          _Button(
            key: PartKey(index),
            action: action,
            opening: _swipe.opening,
            isArmed: _isArmed && index == 0,
            onPressed: () => _run(action),
          ),
      ],
    ),
  );
}

/// The look of an action, on top of what the theme and the app say.
Style _lookOf(
  BuildContext context,
  BaseLook base,
  Set<WidgetState> states, {
  bool isDestructive = false,
  Style? own,
}) => lookOf(
  context,
  base: base,
  plain: Style(
    minWidth: 72,
    margin: const EdgeInsets.all(4),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    childAlignment: Alignment.center,
    color: isDestructive ? base.error : base.tint(0.08),
    shape: base.corners(),
    textStyle: const TextStyle(
      fontSize: 12,
      height: 1.2,
      fontWeight: FontWeight.w500,
    ),
    textAlign: TextAlign.center,
    motion: base.slowMotion,
    focused: base.focusRing,
    // The padding also lets the box follow a finger at once, while its colors
    // still change.
    hidden: const Style(opacity: 0, padding: EdgeInsets.zero),
  ),
  part: (theme) => theme.swipeAction,
  own: own,
  states: states,
  answersTo: answersToPress,
);

class _Button extends StatelessWidget {
  const _Button({
    required super.key,
    required this.action,
    required this.opening,
    required this.isArmed,
    required this.onPressed,
  });

  final StyledSwipeAction action;
  final Animation<double> opening;
  final bool isArmed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => CanOpen(
    builder: (context, opener) => RawButton(
      onPressed: opener.around(onPressed),
      semanticLabel: action.label,
      excludeSemantics: true,
      builder: (context, states, _) {
        final base = BaseLook.of(context);
        final all = {...states, if (isArmed) WidgetState.pressed};
        final look = _lookOf(
          context,
          base,
          all,
          isDestructive: action.isDestructiveAction,
          own: action.style,
        );
        return Part.opening(
          look: look,
          open: opening,
          states: all,
          ground: base.inside(look).page,
          opener: opener,
          // It gets as large as the space for it.
          child: Scaled(
            child: Changing(
              value: action.label,
              motion: look.motion,
              child: _Face(action: action),
            ),
          ),
        );
      },
    ),
  );
}

class _Face extends StatelessWidget {
  const _Face({required this.action});

  final StyledSwipeAction action;

  @override
  Widget build(BuildContext context) {
    final StyledSwipeAction(:label, :icon) = action;
    final letters = lettersOf(context);
    final fontSize = letters.fontSize ?? 14;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: max(fontSize * 9, widestWordOf(context, label, letters)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 1,
        children: [
          if (icon != null)
            IconTheme.merge(
              data: IconThemeData(size: (fontSize * 1.7).roundToDouble()),
              child: icon,
            ),
          Text(
            label,
            maxLines: 2,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// A finger that swipes to one of the sides.
class _Sideways extends HorizontalDragGestureRecognizer with CancelableDrag {
  _Sideways() {
    onlyAcceptDragOnThreshold = true;
  }

  bool Function({required bool isRight}) canGo = _always;
  static bool _always({required bool isRight}) => true;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      ) &&
      canGo(isRight: globalDistanceMoved > 0);
}
