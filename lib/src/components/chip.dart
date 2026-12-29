import 'dart:math' show max;

import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/tag.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/in_lines.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// A small label that somebody can turn on, or remove.
///
/// ```dart
/// StyledChip(
///   label: 'Open now',
///   selected: isOpenNow,
///   onSelected: (selected) => setState(() => isOpenNow = selected),
/// )
/// ```
///
/// Put several of them into a [StyledChipGroup]. For something that nobody can
/// tap, there is a [StyledTag].
class StyledChip extends StatelessWidget {
  /// Creates a chip. Without [onSelected] and [onDeleted], it is disabled.
  const StyledChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onSelected,
    this.onDeleted,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Its text.
  final String label;

  /// What is before the text.
  final Widget? icon;

  /// Whether it is on.
  final bool selected;

  /// Is called with the new value when somebody taps on it.
  final ValueChanged<bool>? onSelected;

  /// Removes it. This adds a button with a cross at the end. The delete and the
  /// backspace key do the same while the chip has the focus.
  final VoidCallback? onDeleted;

  /// What it looks like, on top of [StyledThemeData.chip]. While it is on, it is
  /// in the state [WidgetState.selected].
  final Style? style;

  /// What a screen reader says in place of the [label].
  final String? semanticLabel;

  /// Controls the focus. If there is only [onDeleted], this is that of the
  /// button with the cross.
  final FocusNode? focusNode;

  /// Whether it has the focus from the start.
  final bool autofocus;

  @override
  Widget build(BuildContext context) => ChipBox(
    label: label,
    icon: icon,
    selected: selected,
    onSelected: onSelected,
    onDeleted: onDeleted,
    style: style,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    autofocus: autofocus,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(FlagProperty('selected', value: selected, ifTrue: 'selected'))
      ..add(ObjectFlagProperty.has('onSelected', onSelected))
      ..add(ObjectFlagProperty.has('onDeleted', onDeleted));
  }
}

/// Some chips beside each other, in as many lines as they need.
///
/// ```dart
/// StyledChipGroup(
///   children: [
///     for (final name in names)
///       StyledChip(label: name, onDeleted: () => remove(name)),
///   ],
/// )
/// ```
///
/// A new chip appears, one that is gone fades away, and all others glide to
/// their new places. If one that is gone had the focus, the next one gets it.
/// With another label or in another place, a chip is only still the same one if
/// it has a key.
class StyledChipGroup extends StatelessWidget {
  /// Creates a group of chips.
  const StyledChipGroup({super.key, this.spacing = 8, required this.children});

  /// How much space is between two chips, and between two lines.
  final double spacing;

  /// The chips. There can be something else between them, such as a [StyledTag]
  /// or a small button.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final counts = <Object, int>{};
    Key keyOf(Widget child) {
      final id =
          child.key ??
          switch (child) {
            StyledChip(:final label) || StyledTag(:final label) => label,
            _ => child.runtimeType,
          };
      return PartKey((id, counts[id] = (counts[id] ?? 0) + 1));
    }

    return InLines(
      spacing: spacing,
      children: [
        for (final child in children)
          KeyedSubtree(key: keyOf(child), child: child),
      ],
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('spacing', spacing, defaultValue: 8.0));
  }
}

/// Everything that a [StyledChip] is made of. A field can also use it for each
/// thing that somebody has chosen.
class ChipBox extends StatefulWidget {
  /// Creates a chip.
  const ChipBox({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onSelected,
    this.onDeleted,
    this.isFocused,
    this.look,
    this.style,
    this.crossScale = 1,
    this.crossStyle,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Its text.
  final String label;

  /// What is before the text.
  final Widget? icon;

  /// Whether it is on.
  final bool selected;

  /// Is called with the new value when somebody taps on it.
  final ValueChanged<bool>? onSelected;

  /// Removes it.
  final VoidCallback? onDeleted;

  /// Whether it has the focus, if something around it takes care of that and of
  /// all keys, such as a field. Then nothing in it can take the focus.
  final bool? isFocused;

  /// What it looks like in these states, if that is not a chip. This has to come
  /// from `lookOf`.
  final Style Function(BuildContext context, Set<WidgetState> states)? look;

  /// What it looks like, on top of [StyledThemeData.chip].
  final Style? style;

  /// How large the cross is without any style, compared with that of a chip.
  final double crossScale;

  /// What the cross looks like, on top of [StyledThemeData.innerButton].
  final Style? crossStyle;

  /// What a screen reader says in place of the [label].
  final String? semanticLabel;

  /// Controls the focus.
  final FocusNode? focusNode;

  /// Whether it has the focus from the start.
  final bool autofocus;

  /// If somebody can only remove it, the rest of it is just a text.
  bool get _isButton =>
      onSelected != null || onDeleted == null && isFocused == null;

  @override
  State<ChipBox> createState() => _ChipBoxState();
}

class _ChipBoxState extends State<ChipBox> {
  final _opener = Opener();

  /// What a finger, a mouse and the keys do with it.
  late final _touches = WidgetStatesController()
    ..addListener(() => setState(() {}));

  /// Whether there is a cross, also while that goes away.
  late bool _hasCross = widget.onDeleted != null;

  /// Whether the cross has only come later. Then everybody can see how.
  bool _isCrossNew = false;

  @override
  void didUpdateWidget(ChipBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onDeleted != null && !_hasCross) _hasCross = _isCrossNew = true;
    // Nobody touches a text anymore.
    if (!widget._isButton) _touches.value.clear();
  }

  @override
  void dispose() {
    _touches.dispose();
    super.dispose();
  }

  Style _lookFor(BaseLook base, Set<WidgetState> states) {
    final ChipBox(:onSelected, :onDeleted) = widget;
    if (widget.look case final look?) return look(context, states);
    return lookOf(
      context,
      base: base,
      plain: Style(
        minHeight: 32,
        // If there are two things to tap on, both need some space.
        minWidth: onSelected != null && onDeleted != null
            ? base.target + max(base.target, 30)
            : null,
        padding: onDeleted == null
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 5)
            : const EdgeInsetsDirectional.fromSTEB(12, 5, 8, 5),
        color: base.tint(0.08),
        shape: base.corners(),
        textStyle: TextStyle(
          color: base.ink,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        motion: base.motion,
        focused: base.focusRing,
        pressed: const Style(scale: 0.97),
        selected: Style(
          color: base.accent,
          textStyle: TextStyle(color: base.onAccent),
        ),
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.chip,
      own: widget.style,
      states: states,
      answersTo: answersToPress,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final onDeleted = widget.onDeleted;
    final isDelete =
        event.logicalKey == LogicalKeyboardKey.delete ||
        event.logicalKey == LogicalKeyboardKey.backspace;
    if (onDeleted == null || widget.isFocused != null || !isDelete) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) onDeleted();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final ChipBox(
      :label,
      :icon,
      :selected,
      :onSelected,
      :onDeleted,
      :isFocused,
      :focusNode,
      :autofocus,
    ) = widget;
    final base = BaseLook.of(context), isButton = widget._isButton;
    final facts = {
      if (selected) WidgetState.selected,
      if (onSelected == null && onDeleted == null) WidgetState.disabled,
    };
    final states = {
      ..._touches.value.intersection(answersToAll),
      if (isFocused ?? false) WidgetState.focused,
      ...facts,
    };
    final look = _lookFor(base, states);
    final name = widget.semanticLabel ?? label;

    final sizes = _crossSizes, padding = paddingOf(context, look);
    final direction = Directionality.of(context);

    final crossLength = onDeleted == null
        ? 0.0
        : _CrossPlace([1, ...sizes], padding, direction).length;

    Widget build(BuildContext context, Glide cross) => _ChipParts(
      minSize: RawTapTargets.of(context).sizeOn(),
      crossLength: crossLength,
      crossSpace: onDeleted == null ? 0 : max(base.target, crossLength),
      box: ExcludeSemantics(
        child: Part(
          look: lookInside(look),
          states: states,
          opener: _opener,
          child: Hug(
            child: IconsLikeText(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: _buildLabel(look)),
                  _After(
                    cross,
                    builder: (place) => SizedBox.fromSize(size: place.room),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      button: isButton
          ? ButtonReach(
              opener: _opener,
              child: RawButton(
                onPressed: onSelected == null
                    ? null
                    : _opener.around(() => onSelected(!selected)),
                selected: selected,
                semanticSelected: selected,
                semanticLabel: name,
                statesController: _touches,
                focusNode: focusNode,
                autofocus: autofocus,
                mouseCursor: look.mouseCursor,
                builder: (_, _, _) => const SizedBox.expand(),
              ),
            )
          : Semantics(container: isFocused == null, label: name),
      cross: _hasCross
          ? _buildCross(base, look, cross, name, isFocusable: !isButton)
          : null,
    );

    return Place(
      look: _lookFor(base, facts),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        descendantsAreFocusable: isFocused == null,
        onKeyEvent: _onKey,
        child: Gliding(
          places: [onDeleted == null ? 0 : 1, ...sizes],
          padding: padding,
          motion: look.motion,
          builder: build,
        ),
      ),
    );
  }

  Widget _buildLabel(Style look) {
    final ChipBox(:label, :icon) = widget;
    return IconAndText(
      icon: icon,
      spacing: 6,
      motion: look.motion,
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }

  /// How wide and high the button with the cross is, how wide only the cross in
  /// it is, and how far away that is from the text.
  List<double> get _crossSizes {
    final look = InnerButton.lookIn(
      context,
      scale: widget.crossScale,
      style: widget.crossStyle,
    );
    final space = paddingOf(context, look);
    final icon = IconsLikeText.sizeIn(context, look.textStyle?.fontSize ?? 14);
    final width = max(
      icon + space.horizontal,
      look.width ?? look.minWidth ?? 0,
    );
    final height = max(
      icon + space.vertical,
      look.height ?? look.minHeight ?? 0,
    );
    return [width, height, width - space.horizontal, 6 * widget.crossScale];
  }

  /// The button that removes the chip. It moves along with the chip.
  Widget _buildCross(
    BaseLook base,
    Style look,
    Glide cross,
    String name, {
    required bool isFocusable,
  }) {
    final ChipBox(:onDeleted, :focusNode, :autofocus) = widget;
    final remove = RawWidgetsLocalizations.of(context).tagInputDeleteLabel;
    final button = RawTapTargetScope(
      // The space for a finger is around this.
      targets: const RawTapTargets(touch: Size.zero, pointer: Size.zero),
      child: InnerButton(
        canGrow: true,
        icon: const StyledGlyph(RawGlyph.close),
        semanticLabel: '$remove $name',
        onPressed: onDeleted ?? () {},
        isFocusable: isFocusable,
        focusNode: isFocusable ? focusNode : null,
        autofocus: isFocusable && autofocus,
        scale: widget.crossScale,
        style: widget.crossStyle,
      ),
    );
    return MovingBox(
      style: Style(
        opacity: look.opacity,
        offset: look.offset,
        offsetFraction: look.offsetFraction,
        scale: look.scale,
        turns: look.turns,
        transformAlignment: look.transformAlignment,
        textStyle: look.textStyle,
        motion: motionIn(context, look.motion ?? const .spring()),
        hidden: const Style(opacity: 0),
      ),
      startsHidden: _isCrossNew,
      hidden: onDeleted == null,
      onEnd: onDeleted == null ? () => setState(() => _hasCross = false) : null,
      ground: base.inside(look).page,
      child: _After(
        cross,
        builder: (place) {
          final _CrossPlace(:share, width: size, :middle) = place;
          final space = max(base.target, place.length);
          final free = (space - size) / 2;
          return Align(
            alignment: AlignmentDirectional.centerEnd,
            child: RawTapTargetPadding(
              minSize: Size(space, base.target),
              alignment: AlignmentDirectional(
                free <= 0 ? 0 : (space / 2 - middle) / free,
                0,
              ),
              child: Transform.scale(scale: 0.6 + 0.4 * share, child: button),
            ),
          );
        },
      ),
    );
  }
}

/// Where the cross is at the end of a chip, from the share of its place that is
/// open, the width and the height of its button, the width of the cross, and how
/// far away that is from the text.
class _CrossPlace {
  _CrossPlace(List<double> places, this._padding, this._direction)
    : share = max(0, places[0]),
      width = places[1],
      _height = places[2],
      _cross = places[3],
      _gap = places[4];

  final double share, width, _height, _cross, _gap;

  /// The padding of the chip.
  final EdgeInsets _padding;
  final TextDirection _direction;

  double get _end => switch (_direction) {
    TextDirection.ltr => _padding.right,
    TextDirection.rtl => _padding.left,
  };

  /// How far away its middle is from the end of the chip. The padding is around
  /// the cross, but none of its button is outside of the chip.
  double get _goal => max(width / 2, _end + _cross / 2);

  /// The same for now. On its way, it stays between the text and the edge.
  double get middle => _end / 2 + share * (_goal - _end / 2);

  /// How much of the end of the chip belongs to the button.
  double get length => _goal + width / 2;

  /// How much space it needs beside the text, inside of the padding. The button
  /// is never on top of the text.
  Size get room => Size(
    share * max(_gap + _cross, length - _end),
    share * max(0, _height - _padding.vertical),
  );
}

/// Follows the place of the cross while that moves.
class _After extends StatelessWidget {
  const _After(this.cross, {required this.builder});

  final Glide cross;
  final Widget Function(_CrossPlace place) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: cross,
    builder: (context, _) => builder(
      _CrossPlace(cross.values, cross.padding, Directionality.of(context)),
    ),
  );
}

/// What can be seen of a chip, and on top of that the two things that can be
/// tapped.
enum _Slot { box, button, cross }

class _ChipParts extends SlottedMultiChildRenderObjectWidget<_Slot, RenderBox> {
  const _ChipParts({
    required this.minSize,
    required this.crossLength,
    required this.crossSpace,
    required this.box,
    required this.button,
    required this.cross,
  });

  final Size minSize;
  final double crossLength, crossSpace;
  final Widget box, button;
  final Widget? cross;

  @override
  Iterable<_Slot> get slots => _Slot.values;

  @override
  Widget? childForSlot(_Slot slot) => switch (slot) {
    _Slot.box => box,
    _Slot.button => button,
    _Slot.cross => cross,
  };

  @override
  _RenderChipParts createRenderObject(BuildContext context) =>
      _RenderChipParts(minSize).._update(this, context);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderChipParts renderObject,
  ) => renderObject._update(this, context);
}

/// It has the size and the place of a [RawTapTargetPadding] with the box in it.
/// So a [RawChipGroup] also knows how large that is.
class _RenderChipParts extends RenderTapTargetPadding
    with SlottedContainerRenderObjectMixin<_Slot, RenderBox> {
  _RenderChipParts(super.minSize);

  /// How much of the end is the button with the cross, and how much belongs to
  /// it for a finger.
  double _crossLength = 0, _crossSpace = 0;

  void _update(_ChipParts widget, BuildContext context) {
    minSize = widget.minSize;
    textDirection = Directionality.of(context);
    devicePixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    _crossLength = widget.crossLength;
    if (widget.crossSpace == _crossSpace) return;
    _crossSpace = widget.crossSpace;
    markNeedsLayout();
  }

  @override
  RenderBox? get child => childForSlot(_Slot.box);
  RenderBox get _button => childForSlot(_Slot.button)!;
  RenderBox? get _cross => childForSlot(_Slot.cross);

  // The two buttons each say themselves what they are.
  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {}

  @override
  void performLayout() {
    super.performLayout();
    final width = max(0.0, size.width - _crossSpace);
    _button.layout(BoxConstraints.tightFor(width: width, height: size.height));
    (_button.parentData! as BoxParentData).offset = Offset(
      textDirection == TextDirection.rtl ? size.width - width : 0,
      0,
    );
    _cross?.layout(BoxConstraints.tight(size));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    bool isHit(RenderBox box) => result.addWithPaintOffset(
      offset: (box.parentData! as BoxParentData).offset,
      position: position,
      hitTest: (result, position) => box.hitTest(result, position: position),
    );
    final toEnd = switch (textDirection) {
      TextDirection.rtl => position.dx,
      _ => size.width - position.dx,
    };
    // Whoever taps on the name of a small chip doesn't want to lose it.
    final isAtCross = toEnd <= max(size.width / 2, _crossLength);
    if (_cross case final cross? when isAtCross && isHit(cross)) return true;
    final isButton = isHit(_button);
    // Whoever writes a test for an app wants to tap on the label.
    return isHit(child!) || isButton;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    for (final box in [_button, ?_cross]) {
      context.paintChild(
        box,
        offset + (box.parentData! as BoxParentData).offset,
      );
    }
  }
}
