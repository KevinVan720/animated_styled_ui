import 'dart:math' show min;

import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show rawFocusInView;

/// How the tab key goes through an app.
class TabOrder extends StatefulWidget {
  /// Is around the pages of an app.
  const TabOrder({super.key, required this.child});

  /// Everything in the app.
  final Widget child;

  @override
  State<TabOrder> createState() => _TabOrderState();
}

class _TabOrderState extends State<TabOrder> {
  final _policy = _Policy();

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    // An app can have an order of its own.
    policy: switch (FocusTraversalGroup.maybeOf(context)) {
      final policy? when policy.runtimeType != ReadingOrderTraversalPolicy =>
        policy,
      _ => _policy,
    },
    child: widget.child,
  );
}

/// The order in which people read. Whatever scrolls is one thing in there.
///
/// Otherwise, what has gone up would come before the title of the page. After
/// the last thing, the tab key would go there, and scroll back to the top. So
/// it would never get to the buttons beside the title.
class _Policy extends ReadingOrderTraversalPolicy {
  _Policy() : super(requestFocusCallback: _focusInView);

  /// Moves the focus to something, and scrolls to it.
  ///
  /// ui_core can't do that in a menu whose button is in a list in another list,
  /// such as in a table on a page. Flutter can, but then something may end up
  /// right at the edge.
  static void _focusInView(
    FocusNode node, {
    ScrollPositionAlignmentPolicy? alignmentPolicy,
    double? alignment,
    Duration? duration,
    Curve? curve,
  }) {
    final around = {
      for (
        var box = node.context!.findRenderObject();
        box != null;
        box = box.parent
      )
        box,
    };
    final behind = _areasAround(node)
        .where((area) => !around.contains(area.context.findRenderObject()));
    final focus = behind.length > 1
        ? FocusTraversalPolicy.defaultTraversalRequestFocusCallback
        : rawFocusInView;
    focus(
      node,
      alignmentPolicy: alignmentPolicy,
      alignment: alignment,
      duration: duration,
      curve: curve,
    );
  }

  @override
  Iterable<FocusNode> sortDescendants(
    Iterable<FocusNode> descendants,
    FocusNode currentNode,
  ) => _sort([
    for (final node in descendants) (node: node, areas: _areasAround(node)),
  ], depth: 0);

  /// Everything around this that scrolls, from the outside to the inside.
  static List<ScrollableState> _areasAround(FocusNode node) {
    final areas = <ScrollableState>[];
    node.context!.visitAncestorElements((element) {
      if (element case StatefulElement(:final ScrollableState state)) {
        areas.add(state);
      }
      return true;
    });
    return areas.reversed.toList();
  }

  static List<FocusNode> _sort(List<_Entry> entries, {required int depth}) {
    final inAreas = <ScrollableState, List<_Entry>>{};
    final others = <FocusNode>[];
    for (final entry in entries) {
      if (entry.areas.length > depth) {
        inAreas.putIfAbsent(entry.areas[depth], () => []).add(entry);
      } else {
        others.add(entry.node);
      }
    }
    if (inAreas.isEmpty) return [...ReadingOrderTraversalPolicy.sort(others)];
    if (others.isEmpty && inAreas.length == 1) {
      return _sort(entries, depth: depth + 1);
    }
    final areas = [for (final area in inAreas.keys) _Area(area)];
    final sorted = [
      for (final node in ReadingOrderTraversalPolicy.sort([
        ...others,
        ...areas,
      ]))
        if (node is _Area)
          ..._sort(inAreas[node.area]!, depth: depth + 1)
        else
          node,
    ];
    for (final area in areas) {
      area.dispose();
    }
    return sorted;
  }
}

/// Something that can have the focus, and everything around it that scrolls.
typedef _Entry = ({FocusNode node, List<ScrollableState> areas});

/// The place in the order that belongs to all of what is in an [area].
class _Area extends FocusNode {
  _Area(this.area);

  final ScrollableState area;

  @override
  BuildContext get context => area.context;

  /// On some pages, it reaches below the bar at the top, but that is before it.
  @override
  Rect get rect {
    final Rect(:left, :top, :right, :bottom) = super.rect;
    final media = context.getInheritedWidgetOfExactType<MediaQuery>();
    final covered = media?.data.padding.top ?? 0;
    return Rect.fromLTRB(left, min(top + covered, bottom), right, bottom);
  }
}
