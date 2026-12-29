import 'dart:math' show max;

import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/tooltip.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/joined.dart';
import 'package:animated_styled_ui/src/line.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/said_as.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One button of a [StyledButtonGroup].
@immutable
class StyledButtonGroupItem with Diagnosticable {
  /// Creates a button with a [label], an [icon] or both.
  const StyledButtonGroupItem({
    this.label,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
    this.style,
  }) : assert(
         label != null || (icon != null && semanticLabel != null),
         'A button with only an icon needs a semanticLabel.',
       );

  /// Its text.
  final String? label;

  /// Called for a tap, and for the enter key or the space bar. Without it, the
  /// button is disabled.
  final VoidCallback? onPressed;

  /// What is before the text.
  final Widget? icon;

  /// What a screen reader says instead of the [label]. For a button with only
  /// an icon, this is also in a tooltip.
  final String? semanticLabel;

  /// What only this button looks like, on top of
  /// [StyledButtonGroup.itemStyle].
  final Style? style;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(
        FlagProperty('enabled', value: onPressed != null, ifFalse: 'disabled'),
      );
  }
}

/// A few buttons in one box, for actions that belong together.
///
/// ```dart
/// StyledButtonGroup(
///   semanticLabel: 'Zoom',
///   items: [
///     StyledButtonGroupItem(label: 'Out', onPressed: zoomOut),
///     StyledButtonGroupItem(label: 'In', onPressed: zoomIn),
///   ],
/// )
/// ```
///
/// The tab key stops at the group, and the arrow keys go from one button to the
/// next. If there isn't enough space for all of them, the longest texts get
/// several lines.
///
/// For things that stay on or off, there is a `StyledToggleGroup`, and for more
/// than a few buttons a `StyledToolbar`.
class StyledButtonGroup extends StatefulWidget {
  /// Creates a group of buttons.
  const StyledButtonGroup({
    super.key,
    required this.items,
    this.direction = Axis.horizontal,
    this.style,
    this.itemStyle,
    this.separatorStyle,
    this.semanticLabel,
  });

  /// The buttons.
  final List<StyledButtonGroupItem> items;

  /// Whether the buttons are beside or below each other.
  final Axis direction;

  /// What the box around the buttons looks like, on top of
  /// [StyledThemeData.buttonGroup]. If it has a [Style.width], the buttons
  /// share that.
  final Style? style;

  /// What each button looks like, on top of [StyledThemeData.buttonGroupItem].
  final Style? itemStyle;

  /// What the lines between the buttons look like, on top of
  /// [StyledThemeData.separator]. With a [Style.height] of 0, there are none.
  ///
  /// This is for a line between two buttons that are below each other. For one
  /// between two that are beside each other, it is turned.
  final Style? separatorStyle;

  /// What a screen reader calls the whole group.
  final String? semanticLabel;

  @override
  State<StyledButtonGroup> createState() => _StyledButtonGroupState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<StyledButtonGroupItem>('items', items))
      ..add(EnumProperty<Axis>('direction', direction))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

class _StyledButtonGroupState extends State<StyledButtonGroup> {
  /// All buttons, also those that are still on their way out.
  late List<_Seat> _seats = [for (final item in widget.items) _Seat(item)];

  /// What appears after the first time is new.
  bool _isFirst = true;

  /// The button that had the focus last. The tab key comes back to it.
  _Seat? _last;

  /// Has the focus if the button with it can't be used any more. So the tab key
  /// goes on to the one beside it, and not to the start of the page.
  final _group = FocusNode(
    debugLabel: 'StyledButtonGroup',
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    _drawLines();
  }

  @override
  void didUpdateWidget(StyledButtonGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isFirst = false;
    final focused = _seats.where((seat) => seat.hasFocus).firstOrNull;
    _seats = _findSeats();
    _drawLines();
    if (focused == null || focused.isUsable) return;
    _group.requestFocus();
    final place = _seats.indexOf(focused);
    _last = [
      ..._seats.skip(place),
      ..._seats.take(place).toList().reversed,
    ].where((seat) => seat.isUsable).firstOrNull;
  }

  /// Finds out what is still there after a change, what has another text, and
  /// what comes and goes.
  List<_Seat> _findSeats() {
    final items = widget.items, before = _seats;
    // What has the same name is still the same button.
    final same = <int, int>{};
    var from = 0;
    for (final (index, item) in items.indexed) {
      final place = before.indexWhere((seat) => seat.isFor(item), from);
      if (place < 0) continue;
      same[index] = place;
      from = place + 1;
    }

    final seats = <_Seat>[];
    var next = 0;
    for (final (index, item) in items.indexed) {
      if (same[index] case final place?) {
        for (; next < place; next++) {
          seats.add(before[next]..isGoing = true);
        }
        seats.add(
          before[next++]
            ..item = item
            ..isGoing = false,
        );
        continue;
      }
      // Something else between the same neighbors has only got another name.
      final end =
          [for (var other = index; other < items.length; other++) ?same[other]]
              .firstOrNull ??
          before.length;
      while (next < end && before[next].isGoing) {
        seats.add(before[next++]);
      }
      seats.add(next < end ? (before[next++]..item = item) : _Seat(item));
    }
    for (; next < before.length; next++) {
      seats.add(before[next]..isGoing = true);
    }
    return seats;
  }

  /// There is a line before each button that stays, but not before the first.
  void _drawLines() {
    final staying = _seats.where((seat) => !seat.isGoing);
    for (final seat in staying.skip(1)) {
      seat.hasLine = true;
    }
  }

  void _focusMoved(_Seat seat) {
    if (seat.hasFocus && _last != seat) setState(() => _last = seat);
  }

  @override
  void dispose() {
    _group.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledButtonGroup(
      :items,
      :direction,
      :style,
      :itemStyle,
      :separatorStyle,
      :semanticLabel,
    ) = widget;
    final base = BaseLook.of(context);
    final states = {
      if (items.every((item) => item.onPressed == null)) WidgetState.disabled,
    };
    final box = lookOf(
      context,
      base: base,
      plain: Style(
        color: base.tint(0.09),
        shape: base.corners(),
        motion: base.motion,
      ),
      formOf: (theme) => switch (theme.button) {
        final button? => Style(shape: button.shape, motion: button.motion),
        null => null,
      },
      part: (theme) => theme.buttonGroup,
      own: style,
      states: states,
    );
    final staying = [
      for (final seat in _seats)
        if (!seat.isGoing) seat,
    ];
    final children = <Widget>[];
    int? onTop;
    for (final seat in _seats) {
      if (seat.hasLine) {
        children.add(
          Joint(
            key: PartKey((#line, seat)),
            isLine: true,
            isNew: !_isFirst,
            isOpen: !seat.isGoing && seat != staying.firstOrNull,
            onClosed: () => setState(() => seat.hasLine = false),
            child: Line(
              direction: flipAxis(direction),
              style: Line.styleFor(flipAxis(direction), separatorStyle),
            ),
          ),
        );
      }
      if (seat == _last) onTop = children.length;
      children.add(
        Joint(
          key: PartKey(seat),
          isNew: !_isFirst,
          isOpen: !seat.isGoing,
          onClosed: () => setState(() => _seats.remove(seat)),
          child: _Button(
            group: this,
            seat: seat,
            style: itemStyle?.merge(seat.item.style) ?? seat.item.style,
            ring: base.focusRing,
            shape: pieceOf(
              box.shape,
              direction: direction,
              textDirection: Directionality.of(context),
              isFirst: seat == _seats.first || seat == staying.firstOrNull,
              isLast: seat == _seats.last || seat == staying.lastOrNull,
            ),
          ),
        ),
      );
    }
    return Place(
      look: box,
      child: Part(
        look: lookInside(box),
        states: states,
        ground: base.inside(box).page,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: semanticLabel,
          child: Focus(
            focusNode: _group,
            includeSemantics: false,
            child: RawRovingFocusGroup(
              orientation: direction,
              child: Joined(
                direction: direction,
                onTop: onTop,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The place of one button.
class _Seat {
  _Seat(this.item);

  StyledButtonGroupItem item;

  /// Whether it is on its way out.
  bool isGoing = false;

  /// Whether there is a line before it, or still something of that.
  bool hasLine = false;

  bool get isUsable => !isGoing && item.onPressed != null;

  FocusNode? _focusNode;

  bool get hasFocus => _focusNode?.hasPrimaryFocus ?? false;

  /// Whether this [other] item is still the same button.
  bool isFor(StyledButtonGroupItem other) =>
      (item.label ?? item.semanticLabel) ==
      (other.label ?? other.semanticLabel);
}

class _Button extends StatefulWidget {
  const _Button({
    required this.group,
    required this.seat,
    required this.style,
    required this.ring,
    required this.shape,
  });

  final _StyledButtonGroupState group;
  final _Seat seat;
  final Style? style;

  /// What shows the focus. Most of it is on the page around the group.
  final Style ring;

  /// Its part of the shape of the group.
  final ShapeBorder shape;

  @override
  State<_Button> createState() => _ButtonState();
}

class _ButtonState extends State<_Button> {
  final _focusNode = FocusNode(debugLabel: 'StyledButtonGroupItem');
  final _opener = Opener();

  bool get _hasOnlyIcon => widget.seat.item.label == null;

  @override
  void initState() {
    super.initState();
    widget.seat._focusNode = _focusNode;
    _focusNode.addListener(() => widget.group._focusMoved(widget.seat));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  /// A button with only an icon doesn't have to be wider than it is high.
  EdgeInsetsGeometry? _around(EdgeInsetsGeometry? padding) {
    if (!_hasOnlyIcon || padding == null) return padding;
    final EdgeInsets(:top, :bottom) = padding.resolve(TextDirection.ltr);
    final beside = (top + bottom) / 2;
    return EdgeInsets.fromLTRB(beside, top, beside, bottom);
  }

  /// All buttons of an app have the same height and the same font.
  Style? _formOf(StyledThemeData theme) => switch (theme.button) {
    null => null,
    final button => Style(
      height: button.height,
      minWidth: _hasOnlyIcon ? button.height ?? button.minHeight : null,
      minHeight: button.minHeight,
      maxHeight: button.maxHeight,
      padding: _around(button.padding),
      textStyle: button.textStyle,
      textAlign: button.textAlign,
      motion: button.motion,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final _Button(:group, :seat) = widget;
    final item = seat.item;
    final base = BaseLook.of(context);
    final least = max(40.0, base.target);
    Style look(Set<WidgetState> states) => lookOf(
      context,
      base: base,
      plain: Style(
        // Nothing around it can be tapped, so it is as large as a finger needs.
        minWidth: _hasOnlyIcon ? least : base.target,
        minHeight: least,
        padding: _around(
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        color: base.tint(0),
        shape: widget.shape,
        textStyle: TextStyle(color: base.ink, fontWeight: FontWeight.w600),
        textAlign: TextAlign.center,
        motion: base.motion,
        focused: widget.ring,
        disabled: BaseLook.disabled,
      ),
      formOf: _formOf,
      part: (theme) => theme.buttonGroupItem,
      own: widget.style,
      states: states,
      answersTo: answersToPress,
    );
    final button = ButtonReach(
      opener: _opener,
      child: RawButton(
        onPressed: _opener.around(item.onPressed),
        focusNode: _focusNode,
        builder: (context, states, child) => Part(
          look: lookInside(look(states)),
          states: states,
          opener: _opener,
          child: Hug(
            child: SaidAs(
              item.semanticLabel,
              child: IconsLikeText(child: child!),
            ),
          ),
        ),
        child: IconAndText(
          icon: item.icon,
          child: switch (item.label) {
            final label? => Text(label),
            null => null,
          },
        ),
      ),
    );
    return Place(
      look: look({if (item.onPressed == null) WidgetState.disabled}),
      child: RawRovingFocusItem(
        focusNode: _focusNode,
        enabled: item.onPressed != null,
        selected: group._last == seat,
        child: switch (item.semanticLabel) {
          final name? when _hasOnlyIcon => OptionalTooltip(
            message: name,
            child: button,
          ),
          _ => button,
        },
      ),
    );
  }
}
