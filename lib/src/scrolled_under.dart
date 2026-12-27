import 'package:flutter/widgets.dart';

/// Finds out whether something has scrolled below a bar.
///
/// It listens to everything that scrolls in the closest
/// [ScrollNotificationObserver], such as that of a `StyledScaffold`. A scroll
/// view only counts if its upper edge is that of the bar: from a list with
/// something above it, nothing gets below the bar.
class ScrolledUnder extends StatefulWidget {
  /// Creates a bar that knows about it.
  const ScrolledUnder({super.key, required this.builder});

  /// Builds the bar.
  final Widget Function(BuildContext context, bool isUnder) builder;

  @override
  State<ScrolledUnder> createState() => _ScrolledUnderState();
}

class _ScrolledUnderState extends State<ScrolledUnder> {
  ScrollNotificationObserverState? _observer;

  /// Whether each scroll view has something above its upper edge.
  final _views = <BuildContext, bool>{};

  bool _isUnder = false, _isLooking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final observer = ScrollNotificationObserver.maybeOf(context);
    if (observer == _observer) return;
    _observer?.removeListener(_onScroll);
    _observer = observer?..addListener(_onScroll);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification notification) {
    final ScrollNotification(context: view, :metrics) = notification;
    if (view == null || _isIn(view)) return;
    if (metrics.axis == Axis.vertical) {
      final above = metrics.axisDirection == AxisDirection.down
          ? metrics.extentBefore
          : metrics.extentAfter;
      _views[view] = above > 0;
      // The first layout of a page tells this after its frame.
      if (above > 0 && !_isUnder) WidgetsBinding.instance.ensureVisualUpdate();
    }
    _lookSoon();
  }

  /// Whether the bar itself is in this scroll [view].
  bool _isIn(BuildContext view) {
    var isIn = false;
    context.visitAncestorElements((element) {
      isIn = identical(element, view);
      return !isIn;
    });
    return isIn;
  }

  /// Everything has its place after the frame.
  void _lookSoon() {
    if (_isLooking) return;
    _isLooking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isLooking = false;
      if (!mounted) return;
      _views.removeWhere((view, _) => !view.mounted);
      final scrolled = [
        for (final MapEntry(key: view, value: hasScrolled) in _views.entries)
          if (hasScrolled) view,
      ];
      final isUnder = scrolled.any(_isBelow);
      if (isUnder != _isUnder) setState(() => _isUnder = isUnder);
      // A list can go away without telling, or be on a page of some tabs that
      // isn't open any more. This doesn't ask for more frames.
      if (scrolled.isNotEmpty) _lookSoon();
    });
  }

  /// Whether the upper edge of this [view] is that of the bar.
  bool _isBelow(BuildContext view) {
    final bar = context.findRenderObject(), box = view.findRenderObject();
    if (bar is! RenderBox || !bar.hasSize) return false;
    if (box is! RenderBox || !box.hasSize || !Visibility.of(view)) return false;
    final area = MatrixUtils.transformRect(
      box.getTransformTo(bar),
      Offset.zero & box.size,
    );
    return area.top < bar.size.height + 1 &&
        area.bottom > bar.size.height &&
        area.left < bar.size.width &&
        area.right > 0;
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _isUnder);
}
