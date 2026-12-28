import 'dart:math' show max;

import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_ui/src/arrow.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/components/progress_ring.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/in_front.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/popup_content.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/typing.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Lets the list of a [RawCombobox], a [RawTagInput] or some [RawMentions] open
/// and close as smoothly as any other menu.
///
/// ```dart
/// FloatingList(
///   look: (context, side) => optionsLook(context, side: side),
///   builder: (context, list) => RawCombobox<City>(
///     surfaceBuilder: list.buildSurface,
///     ...
///   ),
/// )
/// ```
///
/// Flutter takes the list away as soon as it closes. So this one keeps it for a
/// moment, with everything that is in it. While it is open, its height moves
/// along if there are fewer options, and something else in it fades in.
class FloatingList extends StatefulWidget {
  /// Creates the surroundings of a field with a list.
  const FloatingList({
    super.key,
    required this.look,
    this.isWaiting = false,
    this.onClosed,
    required this.builder,
  });

  /// What the box around the list looks like on this side of the field. This
  /// has to come from `lookOf`. Its [Style.hidden] says how it opens.
  final Style Function(BuildContext context, RawPopoverSide side) look;

  /// Whether nobody knows yet what is in the list. Then it opens later.
  final bool isWaiting;

  /// Called when Flutter has closed the list.
  final VoidCallback? onClosed;

  /// Builds the field.
  final Widget Function(BuildContext context, FloatingListState list) builder;

  @override
  State<FloatingList> createState() => FloatingListState();
}

/// Opens and closes a [FloatingList], and builds the box around it.
class FloatingListState extends State<FloatingList> {
  /// Shows the lists that are about to be gone.
  final _portal = OverlayPortalController(debugLabel: 'FloatingList');
  final _leaving = <_Box>[];

  /// The widget in there that builds them.
  Element? _layer;

  /// The list that is open now, or the next one.
  var _box = GlobalKey<_BoxState>();

  /// Something in the `fieldBuilder`, where the keys for the list work.
  BuildContext? _field;

  /// Whether the list is open, or about to be.
  bool get isOpen =>
      (_flutterAround(_field) ?? _box.currentState?._flutter)?.isShowing ??
      false;

  /// Whether somebody can see the list, for what is not in the `fieldBuilder`.
  ValueListenable<bool> get isShown => _isShown;
  final _isShown = ValueNotifier(false);

  /// What Flutter shows the list with.
  static OverlayPortalController? _flutterAround(BuildContext? context) =>
      context == null || !context.mounted
      ? null
      : context.findAncestorWidgetOfExactType<OverlayPortal>()?.controller;

  /// Whether what is here is in a list that is closing. It is still built then
  /// if something in it changes.
  static bool isClosing(BuildContext context) =>
      context.findAncestorWidgetOfExactType<_Box>()?.isLeaving ?? false;

  /// Opens the list, if there is anything in it. The field needs the focus.
  ///
  /// The list also opens when the focus comes, but not if ui_core thinks that it
  /// only comes back from something else. So this waits for that.
  void open() => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      if (mounted && !isOpen) _invoke(const AutocompleteNextOptionIntent());
    })
    ..ensureVisualUpdate();

  /// Closes the list.
  void close() {
    if (!isOpen) return;
    if (_box.currentState?._atWord case final atWord?) {
      // Like the escape key, this is about the word that is there now.
      atWord.closeFor(RawOpenChangeReason.back);
    } else {
      // Without a list, this would close the dialog that the field is in.
      _invoke(const DismissIntent());
    }
  }

  /// Closes the list, or opens it. For that, the field gets the focus.
  void toggle(FocusNode focusNode) {
    if (isOpen) return close();
    if (!focusNode.hasFocus) focusNode.requestFocus();
    open();
  }

  /// Goes on with the list after somebody has chosen something in it, if there
  /// can be more than that. ui_core has closed it, but if it is open again
  /// before the next frame, nobody sees that. The keys start again at the first
  /// option then, and [skip] as many as this to be where they were.
  void goOn({required int skip}) {
    if (!isOpen) return;
    for (var steps = 0; steps <= skip; steps++) {
      _invoke(const AutocompleteNextOptionIntent());
    }
  }

  /// Takes the cursor of a screen reader back to the field, from an option that
  /// is gone.
  void bringCursorBack() {
    if (_field case final field? when field.mounted) bringCursorTo(field);
  }

  void _invoke(Intent intent) {
    if (_field case final field? when field.mounted) {
      Actions.maybeInvoke<Intent>(field, intent);
    }
  }

  /// The `surfaceBuilder` of ui_core's widget.
  Widget buildSurface(BuildContext context, Widget child) => PopupContent(
    child: _Box(key: _box, list: this, child: child),
  );

  /// Ends that this hears of the presses in a popup around the field.
  VoidCallback? _stopListening;

  @override
  void initState() {
    super.initState();
    _stopListening = InPopup.listen(context, _onPressInPopup);
  }

  /// With a press beside it in there, ui_core closes the list of mentions, but
  /// it would come back with the next build.
  void _onPressInPopup(PointerDownEvent press) {
    if (_box.currentState?._atWord == null) return;
    final hits = HitTestResult();
    WidgetsBinding.instance.hitTestInView(hits, press.position, press.viewId);
    final isOnField = hits.path.any(
      (hit) => switch (hit.target) {
        RenderTapRegion(:final groupId) => groupId == EditableText,
        _ => false,
      },
    );
    if (!isOnField) close();
  }

  void _onOpened() {
    if (!mounted) return;
    if (!_portal.isShowing) _portal.show();
    _isShown.value = isOpen;
  }

  void _onClosed() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || isOpen) return;
    _isShown.value = false;
    widget.onClosed?.call();
  });

  /// Flutter has just taken a list away. Until the end of this frame, it can
  /// still move to another place with everything that is in it. The new layout
  /// of the [_layer] comes before that.
  void _onTaken() => _layer?.markNeedsBuild();

  void _onGone(_Box box) {
    _leaving.remove(box);
    if (_leaving.isEmpty && !isOpen) {
      _layer = null;
      _portal.hide();
    } else {
      _layer?.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _stopListening?.call();
    _isShown.dispose();
    super.dispose();
  }

  Widget _buildLayer(BuildContext context, OverlayChildLayoutInfo field) {
    _layer = context as Element;
    if (_box.currentState case final box? when box.isTaken) {
      box._keepPlace(field.childPaintTransform);
      _leaving.add(
        _Box(key: _box, list: this, isLeaving: true, child: box.widget.child),
      );
      _box = GlobalKey();
    }
    final direction = Directionality.of(context);
    // They stay where Flutter had them, also if the field moves.
    return Transform(
      transform: field.childPaintTransform,
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final box in _leaving)
            if ((box.key! as GlobalKey<_BoxState>).currentState case final now?)
              CustomSingleChildLayout(
                key: ObjectKey(box),
                delegate: _BesideField(
                  field.childSize,
                  now.space,
                  now.side,
                  direction,
                  now.place,
                ),
                child: PopupContent(child: box),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      widget.builder(context, this),
      Positioned.fill(
        // A screen reader finds what is in an overlay from its field. With
        // another overlay in the same place, it wouldn't find the options.
        child: ExcludeSemantics(
          child: OverlayPortal.overlayChildLayoutBuilder(
            controller: _portal,
            overlayChildBuilder: _buildLayer,
            child: null,
          ),
        ),
      ),
    ],
  );
}

/// The input of a field with a [FloatingList]. This has to be in the
/// `fieldBuilder`.
///
/// A tap on something else closes the list, also on a phone, where the field
/// keeps the focus. For a screen reader, all of this is one text field that can
/// open a list. So its [ListButtons] are only for fingers and a mouse.
class ListField extends StatelessWidget {
  /// Creates the surroundings of an input.
  const ListField({
    super.key,
    required this.list,
    required this.controller,
    required this.focusNode,
    required this.isOpen,
    this.canOpen = true,
    this.canTake = true,
    this.onClear,
    required this.child,
  });

  /// The list.
  final FloatingListState list;

  /// The text of the input.
  final TextEditingController controller;

  /// The focus of the input.
  final FocusNode focusNode;

  /// Whether somebody can see the list.
  final bool isOpen;

  /// Whether there is anything in it.
  final bool canOpen;

  /// Whether the enter key takes an option. If not, it does nothing.
  final bool canTake;

  /// Clears the field. Without it, there is nothing to clear.
  final VoidCallback? onClear;

  /// The input, with its box.
  final Widget child;

  /// An input method needs the enter key to end a word.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) =>
      !canTake &&
          controller.value.composing.isCollapsed &&
          enterKeys.contains(event.logicalKey)
      ? KeyEventResult.handled
      : KeyEventResult.ignored;

  @override
  Widget build(BuildContext context) {
    list._field = context;
    final words = RawWidgetsLocalizations.of(context);
    return TextFieldTapRegion(
      onTapOutside: (_) => list.close(),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _onKey,
        child: Semantics(
          expanded: isOpen,
          onExpand: canOpen && !isOpen ? () => list.toggle(focusNode) : null,
          onCollapse: isOpen ? list.close : null,
          customSemanticsActions: switch (onClear) {
            null => null,
            final clear => {
              CustomSemanticsAction(label: words.clearButtonTooltip): clear,
            },
          },
          child: child,
        ),
      ),
    );
  }
}

/// The buttons at the end of a field with a [FloatingList]: a cross that clears
/// it, and an arrow that opens the list. While the field waits for its options,
/// a spinner replaces the arrow.
class ListButtons extends InnerButtons {
  /// Creates the buttons. If nobody can ever clear the field, it has no space
  /// for a cross.
  ListButtons({
    super.key,
    bool hasCross = true,
    VoidCallback? onClear,
    required VoidCallback? onToggle,
    required bool isOpen,
    bool canOpen = true,
    bool isSearching = false,
    Style? style,
  }) : super([
         // For a screen reader and for the keys, the field does the same.
         if (hasCross)
           ExcludeSemantics(
             child: InnerButton(
               canGrow: true,
               icon: const StyledGlyph(RawGlyph.clear),
               semanticLabel: '',
               isFocusable: false,
               isThere: onClear != null,
               onPressed: onClear ?? () {},
               style: style,
             ),
           ),
         ExcludeSemantics(
           child: InnerButton(
             canGrow: true,
             icon: _Arrow(isOpen: isOpen, isSearching: isSearching),
             semanticLabel: '',
             isFocusable: false,
             isThere: canOpen || isSearching,
             onPressed: onToggle,
             style: style,
           ),
         ),
       ]);
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.isOpen, required this.isSearching});

  final bool isOpen, isSearching;

  @override
  Widget build(BuildContext context) => Changing(
    value: isSearching,
    motion: BaseLook.of(context).motion,
    child: isSearching
        ? const StyledProgressRing(
            style: Style(width: 14, height: 14, side: BorderSide(width: 2)),
            fillStyle: Style(side: BorderSide(width: 2)),
          )
        : TurningArrow(isOpen: isOpen),
  );
}

/// Lets a screen reader say that a field waits for its options. This has to be
/// around the whole field.
class ListStatus extends StatelessWidget {
  /// Creates the surroundings of a field.
  const ListStatus({super.key, required this.isSearching, required this.child});

  /// Whether the field waits.
  final bool isSearching;

  /// The field.
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      child,
      if (isSearching)
        PositionedDirectional(
          start: 0,
          top: 0,
          child: Semantics(
            container: true,
            liveRegion: true,
            label: RawWidgetsLocalizations.of(context).loadingLabel,
            child: const SizedBox.square(dimension: 1),
          ),
        ),
    ],
  );
}

/// Puts a list where it was when it was open.
class _BesideField extends SingleChildLayoutDelegate {
  const _BesideField(
    this.field,
    this.space,
    this.side,
    this.direction,
    this.place,
  );

  final Size field;
  final BoxConstraints space;
  final RawPopoverSide side;
  final TextDirection direction;
  final Offset? place;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => space;

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      place ??
      Offset(
        direction == TextDirection.ltr ? 0 : field.width - childSize.width,
        side == RawPopoverSide.below ? field.height : -childSize.height,
      );

  @override
  bool shouldRelayout(_BesideField oldDelegate) =>
      field != oldDelegate.field ||
      space != oldDelegate.space ||
      side != oldDelegate.side ||
      direction != oldDelegate.direction ||
      place != oldDelegate.place;
}

/// The box around the list.
class _Box extends StatefulWidget {
  const _Box({
    super.key,
    required this.list,
    this.isLeaving = false,
    required this.child,
  });

  final FloatingListState list;

  /// Whether it is about to be gone.
  final bool isLeaving;

  /// The options, or what there is to say instead.
  final Widget child;

  @override
  State<_Box> createState() => _BoxState();
}

class _BoxState extends State<_Box> {
  /// What Flutter shows it with.
  OverlayPortalController? _flutter;

  /// Whether it has just lost its place, because the list closes.
  bool isTaken = false;

  /// Where it is, and how much space there is.
  RawPopoverSide side = RawPopoverSide.below;
  BoxConstraints space = const BoxConstraints();

  /// Where it is if it isn't at the edge of the field, but at a word in there.
  RawPopoverInfo? _atWord;

  /// The same, as seen from the field. The list stays there while it closes.
  Offset? place;

  void _keepPlace(Matrix4 fieldInOverlay) {
    final toField = Matrix4.tryInvert(fieldInOverlay);
    if (_atWord?.surfaceRect.value case final now? when toField != null) {
      place = MatrixUtils.transformPoint(toField, now.topLeft);
    }
  }

  bool _isThere = false;
  bool _isGoing = false;
  final _content = GlobalKey();

  /// Whether it has just got to another place.
  bool _hasMoved = false;

  /// What waits for a frame in which the box stays where it is.
  final _changes = <VoidCallback>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.list._onOpened(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!isHidden(context)) return;
    final canMove = TickerMode.valuesOf(context).enabled;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!widget.isLeaving) return widget.list.close();
      // Usually, nothing moves any more that is hidden.
      if (!canMove) widget.list._onGone(widget);
    });
  }

  @override
  void didUpdateWidget(_Box oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLeaving && !oldWidget.isLeaving) {
      _afterMoving(() => _isGoing = true);
    }
  }

  /// Changes something after this frame, and not in one in which the box moves
  /// to another place. Then Flutter can't hide anything in it from a screen
  /// reader: "childRenderObject … is not true".
  void _afterMoving(VoidCallback change) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) setState(() => _changes.add(change));
      })
      ..ensureVisualUpdate();
  }

  @override
  void deactivate() {
    super.deactivate();
    // If Flutter still shows it, it is only moving to another place, or the
    // whole field is going away.
    if (widget.isLeaving || (_flutter?.isShowing ?? true)) return;
    widget.list._onClosed();
    if (!_isThere) return;
    isTaken = true;
    widget.list._onTaken();
  }

  @override
  void activate() {
    super.activate();
    isTaken = false;
    _hasMoved = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _hasMoved = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final _Box(:list, :isLeaving) = widget;
    if (!isLeaving) {
      _flutter = FloatingListState._flutterAround(context);
      if (RawMentions.placeOf(context) case final atWord?) {
        _atWord = atWord;
        side = atWord.side;
      } else {
        // It is at that end of the space above or below the field.
        final end = context.findAncestorWidgetOfExactType<Align>()?.alignment;
        side = end == AlignmentDirectional.bottomStart
            ? RawPopoverSide.above
            : RawPopoverSide.below;
      }
      _isThere = !list.widget.isWaiting;
    }
    // Flutter may be about to take it away, or has already done that.
    final isMoving = _hasMoved || !(isLeaving || (_flutter?.isShowing ?? true));
    if (!isMoving) {
      for (final change in _changes) {
        change();
      }
      _changes.clear();
    }
    final look = list.widget.look(context, side);
    final isAbove = side == RawPopoverSide.above;
    final space = _Space(
      box: this,
      isAbove: isAbove,
      child: Padding(
        // The same gap as that of a popover.
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: MovingBox(
          // If it gets to the other side, it opens again there.
          key: PartKey(side),
          style: look.copyWith(hidden: closedLookIn(context, look.hidden)),
          hidden: _isGoing || !_isThere,
          ground: BaseLook.of(context).inside(look).page,
          onEnd: _isGoing ? () => list._onGone(widget) : null,
          child: _Content(
            key: _content,
            box: this,
            isAbove: isAbove,
            motion: look.motion,
            child: widget.child,
          ),
        ),
      ),
    );
    if (_atWord == null) return space;
    // A [ListField] would know when somebody taps on something else.
    return TextFieldTapRegion(
      enabled: !isLeaving,
      onTapOutside: (_) => list.close(),
      child: space,
    );
  }

  /// How much larger the box will be when its content has stopped moving.
  double _more = 0;
}

/// Is as high as the list has ever been, also while it is lower now. So the
/// list stays on its side of the field while somebody types.
class _Space extends SingleChildRenderObjectWidget {
  const _Space({
    required this.box,
    required this.isAbove,
    required super.child,
  });

  final _BoxState box;
  final bool isAbove;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSpace(box, isAbove);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSpace).isAbove = isAbove;
  }
}

class _RenderSpace extends RenderShiftedBox {
  _RenderSpace(this._box, this._isAbove) : super(null);

  final _BoxState _box;

  bool _isAbove;
  set isAbove(bool value) {
    if (value == _isAbove) return;
    _isAbove = value;
    markNeedsLayout();
  }

  double _highest = 0;

  @override
  void performLayout() {
    _box.space = constraints;
    final child = this.child!..layout(constraints, parentUsesSize: true);
    _highest = max(_highest, child.size.height + _box._more);
    size = constraints.constrain(Size(child.size.width, _highest));
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      _isAbove ? size.height - child.size.height : 0,
    );
  }

  // Nothing is ever on one line with a list.
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;
}

/// What is in the box. Something else fades in, and the height moves along.
class _Content extends StatefulWidget {
  const _Content({
    super.key,
    required this.box,
    required this.isAbove,
    required this.motion,
    required this.child,
  });

  final _BoxState box;
  final bool isAbove;
  final StyleMotion? motion;
  final Widget child;

  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState extends State<_Content>
    with SingleTickerProviderStateMixin {
  late final _height = Glide(
    vsync: this,
    places: const [0],
    padding: EdgeInsets.zero,
  );

  /// What is still fading away, and how high it was, by its number.
  final _old = <int, (Widget, double)>{};
  final _going = <int>{};
  int _number = 0;
  int _last = 0;

  @override
  void didUpdateWidget(_Content oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Fewer options are still the same list.
    if (Widget.canUpdate(oldWidget.child, widget.child)) return;
    _old[_number] = (oldWidget.child, _height.goal.single);
    // A list that isn't gone yet comes back. There can't be two of them, as
    // ui_core only has one scroll controller.
    _number = _old.keys.firstWhere(
      (number) => Widget.canUpdate(_old[number]!.$1, widget.child),
      orElse: () => ++_last,
    );
    _old.remove(_number);
    _going.remove(_number);
    widget.box._afterMoving(() => _going.addAll(_old.keys));
  }

  void _remove(int number) => setState(() {
    _old.remove(number);
    _going.remove(number);
  });

  @override
  void dispose() {
    _height.dispose();
    super.dispose();
  }

  Widget _layer(int number, Widget child, {double? oldHeight}) {
    final _Content(:isAbove, :motion) = widget;
    final isOld = oldHeight != null, isGoing = _going.contains(number);
    return Positioned(
      key: PartKey(number),
      left: isOld ? 0 : null,
      right: isOld ? 0 : null,
      top: isOld && !isAbove ? 0 : null,
      bottom: isOld && isAbove ? 0 : null,
      height: oldHeight,
      child: MovingBox(
        style: Style(
          motion: motionIn(context, motion ?? const .spring()),
          hidden: const Style(opacity: 0),
        ),
        startsHidden: number > 0,
        hidden: isGoing,
        onEnd: isGoing ? () => _remove(number) : null,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _SmoothHeight(
    box: widget.box,
    height: _height,
    isAbove: widget.isAbove,
    isChanging: _old.isNotEmpty,
    // No option is cut off on the way.
    motion: steady(slideIn(context, widget.motion)),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        for (final MapEntry(:key, value: (child, height)) in _old.entries)
          _layer(key, child, oldHeight: height),
        _layer(_number, widget.child),
      ],
    ),
  );
}

/// Moves to the height of its child. The end of it that is at the field stays
/// there.
class _SmoothHeight extends SingleChildRenderObjectWidget {
  const _SmoothHeight({
    required this.box,
    required this.height,
    required this.isAbove,
    required this.isChanging,
    required this.motion,
    required super.child,
  });

  final _BoxState box;
  final Glide height;
  final bool isAbove, isChanging;
  final StyleMotion motion;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSmoothHeight(box, height, this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderSmoothHeight).look = this;
  }
}

class _RenderSmoothHeight extends RenderShiftedBox {
  _RenderSmoothHeight(this._box, this._height, this._look) : super(null);

  final _BoxState _box;
  final Glide _height;

  _SmoothHeight _look;
  set look(_SmoothHeight value) {
    // On the other side, it is as high as it should be at once.
    if (value.isAbove != _look.isAbove) _isNew = true;
    _look = value;
    markNeedsLayout();
  }

  /// Whether nobody has seen it yet.
  bool _isNew = true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _height.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _height.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void performLayout() {
    // The box around it is still on its way, too. It wants this to be as high as
    // it is itself, but that says nothing about the options.
    final child = this.child!
      ..layout(constraints.copyWith(minHeight: 0), parentUsesSize: true);
    final Size(:width, :height) = child.size;
    final jumps = _isNew || _look.motion == StyleMotion.none;
    final now = jumps ? height : _height.values.single;
    _box._more = height - now;
    size = constraints.constrain(Size(width, now));
    (child.parentData! as BoxParentData).offset = Offset(
      0,
      _look.isAbove ? size.height - height : 0,
    );
  }

  final _clip = LayerHandle<ClipRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    // ui_core can lay it out more than once to find the right side. Only the
    // last time counts.
    _height.moveTo(
      [child!.size.height],
      EdgeInsets.zero,
      _isNew ? StyleMotion.none : _look.motion,
    );
    _isNew = false;
    if (!_look.isChanging && !_height.isMoving) {
      _clip.layer = null;
      return super.paint(context, offset);
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
