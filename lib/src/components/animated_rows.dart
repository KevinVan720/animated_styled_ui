import 'dart:math' show max;

import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Some rows below each other that show what has changed about them. A new one
/// opens its place and comes, one that is gone closes it again, and all others
/// move over.
///
/// ```dart
/// StyledAnimatedRows<Task>(
///   items: tasks,
///   keyOf: (task) => task.id,
///   spacing: 8,
///   itemBuilder: (context, task) => StyledListTile(title: Text(task.name)),
/// )
/// ```
///
/// It only needs the new list. If somebody changes that while the rows still
/// move, all of them go on from where they are.
///
/// A row can have anything in it. What somebody has typed into a field there
/// stays in it, wherever the row goes. If a row with the focus goes away, the
/// one after it gets the focus.
///
/// All rows are built, also those that nobody can see. So this is for some
/// hundred of them, and not for thousands.
class StyledAnimatedRows<T> extends StatelessWidget {
  /// Creates a row for each of the [items], from the top to the bottom.
  const StyledAnimatedRows({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.keyOf,
    this.spacing = 0,
    this.style,
  }) : assert(spacing >= 0);

  /// What there is a row for. All of them have to be different.
  final List<T> items;

  /// Builds what is in the row of an item. While a row goes away, this is
  /// called with the last item that it had.
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// What stays the same if there is another object for an item, such as its
  /// number. Without this, it is the item itself.
  final Object? Function(T item)? keyOf;

  /// The space between two rows.
  final double spacing;

  /// What the box around each row looks like, on top of
  /// [StyledThemeData.animatedRow]. Its [Style.hidden] is where a new row comes
  /// from, and where one goes that is gone. Its [Style.motion] is also how the
  /// rows get to their places.
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(motion: base.calmMotion, hidden: const Style(opacity: 0)),
      part: (theme) => theme.animatedRow,
      own: style,
    );
    final ground = base.inside(look).page;
    // Each time that a row comes or goes, all of them are built. So one that
    // stays the same is also the same widget.
    final rows = Map<T, Widget>.identity();
    Widget rowOf(T item, [int? index]) => rows[item] ??= _Row(
      look: look,
      ground: ground,
      index: index,
      builder: (context) => itemBuilder(context, item),
    );
    for (final (index, item) in items.indexed) {
      rowOf(item, index);
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Gliding(
        places: [spacing],
        motion: slideIn(context, look.motion),
        builder: (context, places) => ListenableBuilder(
          listenable: places,
          builder: (context, _) => _HasBaseline(
            spacing: max(0, places.values.single),
            child: RawAnimatedRows<T>(
              items: items,
              keyOf: keyOf,
              spacing: max(0, places.values.single),
              motion: rawMotionOf(look.motion),
              extentCurve: const Interval(
                0,
                _roomFor,
                curve: Curves.easeInOutSine,
              ),
              itemBuilder: (context, item) => rowOf(item),
              transitionBuilder: (context, details, row) =>
                  _OnItsWay(presence: details.presence, child: row),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<T>('items', items))
      ..add(DoubleProperty('spacing', spacing, defaultValue: 0.0));
  }
}

/// The part of the way of a new row in which only its place opens.
const _roomFor = 0.7;

/// Tells a row how much of it is there, while that changes.
class _OnItsWay extends InheritedWidget {
  const _OnItsWay({required this.presence, required super.child});

  final Animation<double> presence;

  @override
  bool updateShouldNotify(_OnItsWay oldWidget) =>
      presence != oldWidget.presence;
}

/// The box of a row.
class _Row extends StatefulWidget {
  const _Row({
    required this.look,
    required this.ground,
    required this.index,
    required this.builder,
  });

  final Style look;

  /// The color of the box, for all components in it.
  final Color ground;

  /// Which one of the rows it is, from 0. Null if it is on its way out.
  final int? index;

  /// Builds what is in it.
  final WidgetBuilder builder;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  /// How much of the row is there. It is the same object all the time: with
  /// another one, the box would first have to move over to that.
  final _presence = ProxyAnimation(kAlwaysCompleteAnimation);
  late final _open = _presence.drive(const _AfterItsPlace());

  /// Whether the row has ever been on its way. Most of them never are, so they
  /// only get a box if they look like one.
  bool _hasMoved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final way = context.dependOnInheritedWidgetOfExactType<_OnItsWay>();
    _presence.parent = way?.presence ?? kAlwaysCompleteAnimation;
    if (way != null) _hasMoved = true;
  }

  @override
  Widget build(BuildContext context) {
    final _Row(:look, :ground, :index, :builder) = widget;
    // Flutter only looks where the rows are when one is new, or when they are in
    // another order. They are still at their old places then, so it gets their
    // numbers instead.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      sortKey: index == null ? null : OrdinalSortKey(index.toDouble()),
      child: LazyContainer(
        style: look,
        startsHidden: false,
        animations: [
          Keyframes([
            look.hidden!,
            const Style(),
          ], timeline: StyleTimeline.animation(_open)),
        ],
        hasBegun: _hasMoved,
        ground: ground,
        child: Builder(builder: builder),
      ),
    );
  }
}

/// What is left of the way of a row after its place has opened.
class _AfterItsPlace extends Animatable<double> {
  const _AfterItsPlace();

  /// It can also go a little too far.
  @override
  double transform(double t) => max(0, (t - _roomFor) / (1 - _roomFor));
}

/// Knows where the first line of text in some rows is, also before they have
/// been laid out. The rows of ui_core don't.
class _HasBaseline extends SingleChildRenderObjectWidget {
  const _HasBaseline({required this.spacing, required super.child});

  final double spacing;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHasBaseline(spacing);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderHasBaseline).spacing = spacing;
}

class _RenderHasBaseline extends RenderProxyBox {
  _RenderHasBaseline(this.spacing);

  /// If this changes, the rows are laid out anyway.
  double spacing;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final BoxConstraints(:hasBoundedWidth, :minWidth, :maxWidth) = constraints;
    final inner = hasBoundedWidth
        ? BoxConstraints.tightFor(width: maxWidth)
        : BoxConstraints(minWidth: minWidth);
    var top = 0.0;
    double? line;
    child!.visitChildren((row) {
      if (line != null) return;
      row as RenderBox;
      final own = row.getDryBaseline(inner, baseline);
      line = own == null ? null : top + own;
      top += row.getDryLayout(inner).height + spacing;
    });
    return line;
  }
}
