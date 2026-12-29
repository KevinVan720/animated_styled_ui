import 'dart:math' show max;

import 'package:animated_styled_ui/src/about_as_large.dart';
import 'package:animated_styled_ui/src/components/card.dart';
import 'package:animated_styled_ui/src/components/counter.dart';
import 'package:animated_styled_ui/src/components/section_header.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/press_once.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/turned.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Columns of cards that somebody can move from one to another, such as the
/// tasks of a team.
///
/// ```dart
/// StyledBoard<Task>(
///   columns: [
///     for (final step in Step.values)
///       RawBoardColumn(id: step, label: step.name, items: tasks[step]!),
///   ],
///   labelOf: (task) => task.name,
///   itemBuilder: (context, task) => Text(task.name),
///   onMove: (move) => setState(() {
///     tasks[move.from.column]!.removeAt(move.from.index);
///     tasks[move.to.column]!.insert(move.to.index, move.item);
///   }),
/// )
/// ```
///
/// A mouse takes a card at once, and a finger after a short moment. With the
/// keyboard, the arrow keys go from card to card. The space bar takes one, the
/// arrow keys move it, and the space bar puts it down again. A screen reader
/// also has an action for each column that the card can go to.
///
/// All columns are next to each other if there is enough space, and scroll to
/// the side otherwise. On a phone, one column takes most of the screen. The
/// board is as large as it can be, so it needs a height, for example in an
/// [Expanded] or in a [SizedBox].
class StyledBoard<T extends Object> extends StatelessWidget {
  /// Creates a board.
  const StyledBoard({
    super.key,
    required this.columns,
    required this.labelOf,
    required this.itemBuilder,
    this.onMove,
    this.canMove,
    this.keyOf,
    this.onActivate,
    this.columnWidth = 256,
    this.padding = EdgeInsets.zero,
    this.controller,
    this.columnStyle,
    this.headerStyle,
    this.itemStyle,
    this.slotStyle,
    this.semanticLabel,
  });

  /// The columns, with a name and their cards. There can also be a widget at
  /// the end of the name, such as a button for a new card, and one above the
  /// first card.
  final List<RawBoardColumn<T>> columns;

  /// What a screen reader calls a card.
  final String Function(T item) labelOf;

  /// Builds what is on a card.
  ///
  /// While somebody moves a card, there are two of it: the one that moves, and
  /// one in its place. So whatever can change on it should come from the app.
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Called when somebody has put a card into another place. If the app doesn't
  /// change its [columns] then, the card goes back. If this is null, nobody can
  /// move any.
  final ValueChanged<RawBoardMove<T>>? onMove;

  /// Whether a card can go to a place. Without this, it can go everywhere.
  final bool Function(RawBoardMove<T> move)? canMove;

  /// What a card is known by, if the app has another object for it after a
  /// change. No two cards of a board can have the same.
  final Object Function(T item)? keyOf;

  /// Called when somebody presses a card.
  final ValueChanged<T>? onActivate;

  /// How wide a column is if there isn't enough space for all of them.
  /// Otherwise, they share the space, but none is wider than one and a half
  /// times this.
  final double columnWidth;

  /// The space around the columns. It scrolls along with them.
  final EdgeInsetsGeometry padding;

  /// Lets you scroll the board to the side.
  final ScrollController? controller;

  /// What each column looks like, on top of [StyledThemeData.boardColumn].
  /// While somebody holds a card over it, it is in the state
  /// [WidgetState.dragged].
  ///
  /// Its [Style.padding] is the space around the cards, and scrolls with them.
  /// Its [Style.margin] is the space between the columns.
  final Style? columnStyle;

  /// What the name of a column looks like, on top of
  /// [StyledThemeData.boardHeader].
  final Style? headerStyle;

  /// What each card looks like, on top of [StyledThemeData.boardItem]. While
  /// somebody moves it, it is in the state [WidgetState.dragged].
  ///
  /// Its [Style.margin] is the space between the cards.
  final Style? itemStyle;

  /// What the place looks like where a card would go, on top of
  /// [StyledThemeData.boardSlot].
  final Style? slotStyle;

  /// What a screen reader calls the board.
  final String? semanticLabel;

  Style _columnLook(
    BuildContext context, [
    Set<WidgetState> states = const {},
  ]) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: Style(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
        color: base.tint(0.05),
        shape: base.corners(1.5),
        clipBehavior: Clip.antiAlias,
        motion: base.motion,
        dragged: Style(color: base.tint(0.09)),
      ),
      part: (theme) => theme.boardColumn,
      own: columnStyle,
      states: states,
    );
  }

  Style _itemLook(
    BuildContext context,
    BaseLook base, [
    Set<WidgetState> states = const {},
  ]) => lookOf(
    context,
    base: base,
    plain: plainCard(base).merge(
      Style(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        color: base.raised,
        shape: base.corners(),
        motion: base.slowMotion,
        dragged: Style(shadows: BaseLook.shadows, scale: 1.02),
      ),
    ),
    kind: (theme) => theme.boxes,
    part: (theme) => theme.boardItem,
    own: itemStyle,
    states: states,
    answersTo: answersToPress,
  );

  @override
  Widget build(BuildContext context) {
    final column = _columnLook(context);
    final inColumn = BaseLook.of(context).inside(column);
    final item = _itemLook(context, inColumn);
    final around = padding.resolve(Directionality.of(context));
    final remembers = remembersPlace(context);
    final board = Morphing(
      value: _Spaces(
        columns: marginOf(context, column).horizontal,
        items: marginOf(context, item).vertical,
        inColumn: paddingOf(context, column),
        around: around,
      ),
      between: _Spaces.lerp,
      motion: slideIn(context, column.motion),
      builder: (context, now) => ListenableBuilder(
        listenable: now,
        builder: (context, _) => RawBoard<T>(
          columns: columns,
          labelOf: labelOf,
          onMove: onMove,
          canMove: canMove,
          keyOf: keyOf,
          onActivate: switch (onActivate) {
            final onActivate? =>
              (item) => context
                  .findAncestorStateOfType<_CardsState>()!
                  .openerOf(_cardKeyOf(item))
                  .press(() => onActivate(item)),
            null => null,
          },
          columnWidth: columnWidth,
          columnSpacing: max(0, now.value.columns),
          itemSpacing: max(0, now.value.items),
          itemsPadding: now.value.inColumn,
          padding: now.value.around,
          controller: controller,
          semanticLabel: semanticLabel,
          motion: rawMotionOf(item.motion),
          columnBuilder: (context, details, cards) => _buildColumn(
            context,
            details,
            // Each of them has its own place, not that of the board.
            remembers
                ? KeyedSubtree(
                    key: PageStorageKey<Object>(details.column.id),
                    child: cards,
                  )
                : cards,
          ),
          slotBuilder: (context) => _Slot(style: slotStyle),
          itemBuilder: _buildItem,
        ),
      ),
    );
    return AboutAsLarge(
      about: Size(columns.length * columnWidth + around.horizontal, 320),
      child: _Cards(
        child: PressOnce(child: remembers ? board : OwnPlaces(child: board)),
      ),
    );
  }

  Widget _buildColumn(
    BuildContext context,
    RawBoardColumnDetails<T> details,
    Widget cards,
  ) {
    final RawBoardColumnDetails(:column, :count, :isTarget) = details;
    final states = {if (isTarget) WidgetState.dragged};
    final look = _columnLook(context, states);
    final base = BaseLook.of(context), inside = base.inside(look);
    final header = lookOf(
      context,
      base: inside,
      plain: plainSectionHeader(inside).merge(
        const Style(padding: EdgeInsetsDirectional.fromSTEB(12, 10, 8, 6)),
      ),
      kind: (theme) => theme.titles,
      part: (theme) => theme.boardHeader,
      own: headerStyle,
      states: states,
    );
    return MovingBox(
      style: lookInside(look).copyWith(padding: EdgeInsets.zero),
      states: states,
      ground: inside.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Part(
            look: header,
            states: states,
            child: ConstrainedBox(
              // A small button at its end fits, too.
              constraints: const BoxConstraints(minHeight: 28),
              child: Row(
                children: [
                  Expanded(
                    child: _Title(column: column, count: count),
                  ),
                  ?column.trailing,
                ],
              ),
            ),
          ),
          Expanded(child: _InColumn(child: cards)),
        ],
      ),
    );
  }

  ValueKey<Object> _cardKeyOf(T item) =>
      ValueKey<Object>(keyOf?.call(item) ?? item);

  Widget _buildItem(
    BuildContext context,
    T item,
    RawBoardItemDetails details,
  ) => _Card(
    key: _cardKeyOf(item),
    details: details,
    canPress: onMove != null || onActivate != null,
    lookOf: (base, states) =>
        lookInside(_itemLook(context, base, states), isWide: true),
    column: _columnLook(context),
    child: itemBuilder(context, item),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        IterableProperty<String>('columns', [
          for (final column in columns) column.label,
        ]),
      )
      ..add(FlagProperty('canMove', value: onMove != null, ifFalse: 'fixed'));
  }
}

/// How much space there is on a board. If the theme changes, that gets larger
/// or smaller along with the boxes.
@immutable
class _Spaces {
  const _Spaces({
    required this.columns,
    required this.items,
    required this.inColumn,
    required this.around,
  });

  /// Between the columns, and between the cards.
  final double columns, items;

  /// Around the cards of a column, and around all columns.
  final EdgeInsets inColumn, around;

  static _Spaces lerp(_Spaces a, _Spaces b, double t) => _Spaces(
    columns: a.columns + (b.columns - a.columns) * t,
    items: a.items + (b.items - a.items) * t,
    inColumn: EdgeInsets.lerp(a.inColumn, b.inColumn, t)!,
    around: EdgeInsets.lerp(a.around, b.around, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is _Spaces &&
      other.columns == columns &&
      other.items == items &&
      other.inColumn == inColumn &&
      other.around == around;

  @override
  int get hashCode => Object.hash(columns, items, inColumn, around);
}

/// The name of a column, and how many cards are in there.
class _Title extends StatelessWidget {
  const _Title({required this.column, required this.count});

  final RawBoardColumn<Object> column;
  final int count;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      headingLevel: usualHeadingLevel,
      child: column.labelWidget ?? Text(column.label),
    );
    // An app that shows something else there also has to count itself.
    if (column.labelWidget != null) return title;
    return Row(
      spacing: 8,
      children: [
        Flexible(child: title),
        StyledCounter(
          count,
          style: Style(
            textStyle: TextStyle(color: BaseLook.of(context).paleText),
          ),
        ),
      ],
    );
  }
}

/// Knows which cards are there. One that goes to another column, or into a hand,
/// is built a second time. It doesn't come from its [Style.hidden] again then.
class _Cards extends StatefulWidget {
  const _Cards({required this.child});

  final Widget child;

  @override
  State<_Cards> createState() => _CardsState();
}

class _CardsState extends State<_Cards> {
  /// How many there are with each key.
  final _count = <Key, int>{};

  /// What something finds each card with that has grown out of it. That also
  /// goes back to a card which is in another column by then.
  final _openers = <Key, Opener>{};
  Opener openerOf(Key key) => _openers[key] ??= Opener();

  /// Returns whether there was none with this [key].
  bool add(Key key) {
    final before = _count[key] ?? 0;
    _count[key] = before + 1;
    return before == 0;
  }

  void remove(Key key) {
    final left = _count[key]! - 1;
    if (left > 0) {
      _count[key] = left;
    } else {
      _count.remove(key);
      _openers.remove(key);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Is around all cards of a column. The one that follows a finger isn't in
/// there.
class _InColumn extends InheritedWidget {
  const _InColumn({required super.child});

  @override
  bool updateShouldNotify(_InColumn oldWidget) => false;
}

/// A card. While somebody moves it, there is a second one, and that one follows
/// the finger. Both know from ui_core how far the card is off the board.
class _Card extends StatefulWidget {
  const _Card({
    required ValueKey<Object> super.key,
    required this.details,
    required this.canPress,
    required this.lookOf,
    required this.column,
    required this.child,
  });

  final RawBoardItemDetails details;

  /// Whether something happens if somebody presses it.
  final bool canPress;

  final Style Function(BaseLook base, Set<WidgetState> states) lookOf;

  /// The look of the column that the card is in.
  final Style column;

  final Widget child;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  late final _cards = context.findAncestorStateOfType<_CardsState>()!;
  late final bool _isNew;

  /// Whether it is in a column, and doesn't follow a finger.
  late final bool _isInColumn;

  /// The states of the card in the column, if this is the one that has just
  /// left it for the finger. Then it starts to look like that.
  Set<WidgetState> _before = const {};

  @override
  void initState() {
    super.initState();
    _isNew = _cards.add(widget.key!);
    _isInColumn = context.getInheritedWidgetOfExactType<_InColumn>() != null;
    if (_isInColumn) return;
    final hasMouse = RendererBinding.instance.mouseTracker.mouseIsConnected;
    _before = {if (hasMouse) WidgetState.hovered, WidgetState.pressed};
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _before = const {});
    });
  }

  @override
  void didUpdateWidget(_Card oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.details.place == oldWidget.details.place) return;
    if (!SemanticsBinding.instance.semanticsEnabled) return;
    _place = null;
    _tellPlace(3);
  }

  @override
  void dispose() {
    _cards.remove(widget.key!);
    super.dispose();
  }

  /// How far the card is from its place in the list.
  double? _place;

  /// ui_core only paints a card on its way to a new place. So this tells a
  /// screen reader where it is, until it hasn't moved for this many [frames].
  void _tellPlace(int frames) => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      if (!mounted) return;
      final card = context.findRenderObject()!;
      // Whatever moves it is somewhere between the card and the list.
      RenderObject below = card;
      while (below.parent?.parentData is! SliverMultiBoxAdaptorParentData) {
        if (below.parent case final parent?) {
          below = parent;
        } else {
          return;
        }
      }
      final place = card.getTransformTo(below.parent).getTranslation().y;
      if (place != _place) {
        _place = place;
        below.markNeedsSemanticsUpdate();
        _tellPlace(3);
      } else if (frames > 1) {
        _tellPlace(frames - 1);
      }
    })
    ..ensureVisualUpdate();

  @override
  Widget build(BuildContext context) {
    final _Card(:details, :canPress, :lookOf, :column, :child) = widget;
    final base = BaseLook.of(context).inside(column);
    final states = {
      ...details.states.difference({
        WidgetState.dragged,
        if (!canPress) ...const {WidgetState.hovered, WidgetState.pressed},
      }),
      ..._before,
    };
    final look = lookOf(base, states);
    Widget box(Widget child) => MovingBox(
      style: look,
      states: states,
      startsHidden: _isNew,
      ground: base.inside(look).page,
      animations: [
        Keyframes([
          const Style(),
          lookOf(base, {WidgetState.dragged}),
        ], timeline: StyleTimeline.animation(details.lift)),
      ],
      child: child,
    );
    if (!_isInColumn) return box(child);
    final opener = _cards.openerOf(widget.key!);
    return ButtonFrame(
      opener: opener,
      look: look,
      states: states,
      child: box(ButtonContent(opener: opener, child: child)),
    );
  }
}

/// The place where a card would go.
class _Slot extends StatelessWidget {
  const _Slot({required this.style});

  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return Part(
      look: lookOf(
        context,
        base: base,
        plain: Style(
          color: base.tint(0.04),
          shape: base.corners(),
          motion: base.motion,
          hidden: const Style(opacity: 0),
        ),
        part: (theme) => theme.boardSlot,
        own: style,
      ),
      child: const SizedBox.expand(),
    );
  }
}
