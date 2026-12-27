import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Shows one of several pages, such as a month.
///
/// If another one comes, the old one leaves on one side, while the new one
/// comes from the other side.
class Turning extends StatefulWidget {
  /// Creates a place for pages.
  const Turning({
    super.key,
    required this.page,
    required this.motion,
    this.gap = 0,
    required this.child,
  });

  /// The number of the page. Later ones have a higher number.
  final int page;

  /// How the pages move.
  final StyleMotion motion;

  /// How much space there is between two pages.
  final double gap;

  /// The page.
  final Widget child;

  @override
  State<Turning> createState() => _TurningState();
}

class _TurningState extends State<Turning> {
  /// The pages that are still on their way out.
  final _leaving = <int, Widget>{};

  /// Where the page has come from: 1 is the end, and -1 the start. The first
  /// one has always been there.
  int _side = 0;

  @override
  void didUpdateWidget(Turning oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.page == oldWidget.page) return;
    _side = widget.page.compareTo(oldWidget.page);
    _leaving[oldWidget.page] = oldWidget.child;
    _leaving.remove(widget.page);
  }

  Widget _place(int page, Widget child, int side) {
    final isHere = page == widget.page;
    final direction = Directionality.of(context) == TextDirection.rtl
        ? -side
        : side;
    return MovingBox(
      key: PartKey(page),
      style: Style(
        motion: motionIn(context, widget.motion),
        hidden: closedLookIn(
          context,
          Style(
            opacity: 0,
            offsetFraction: Offset(direction.toDouble(), 0),
            offset: Offset(direction * widget.gap, 0),
          ),
        ),
      ),
      startsHidden: _side != 0,
      hidden: !isHere,
      onEnd: isHere ? null : () => setState(() => _leaving.remove(page)),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      for (final MapEntry(key: page, value: child) in _leaving.entries)
        _place(page, child, page.compareTo(widget.page)),
      _place(widget.page, widget.child, _side),
    ],
  );
}
