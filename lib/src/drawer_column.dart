import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';

/// Some destinations that can scroll, with something above and below them that
/// can come and go.
class DrawerColumn extends StatelessWidget {
  /// Creates a column.
  const DrawerColumn({
    super.key,
    required this.look,
    this.header,
    this.action,
    this.footer,
    required this.child,
  });

  /// The look of the box around all of it. Its [Style.childAlignment] says
  /// where the destinations are if there is more space than they need.
  final Style look;

  /// What stays above and below the destinations.
  final Widget? header, footer;

  /// What stays between the [header] and the destinations.
  final Widget? action;

  /// The destinations.
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    // The footer is at the bottom of a window, but there may be no limit.
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Flexible(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ComeAndGo(
              children: [
                if (header case final header?)
                  Padding(
                    key: const PartKey('header'),
                    padding: const EdgeInsets.only(bottom: 8),
                    // Its middle is that of the app bar of a page beside it.
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [header],
                      ),
                    ),
                  ),
                if (action case final action?)
                  Padding(
                    key: const PartKey('action'),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: action,
                  ),
              ],
            ),
            Flexible(
              child: MovingBox(
                style: Style(
                  childAlignment:
                      look.childAlignment ?? AlignmentDirectional.topStart,
                  motion: look.motion,
                ),
                child: OwnPlaces(
                  child: SingleChildScrollView(primary: false, child: child),
                ),
              ),
            ),
          ],
        ),
      ),
      ComeAndGo(
        children: [
          if (footer case final footer?)
            Padding(
              key: const PartKey('footer'),
              padding: const EdgeInsets.only(top: 8),
              child: footer,
            ),
        ],
      ),
    ],
  );
}

/// One of some things that can scroll. It scrolls into view when somebody
/// chooses it, and when it gets the focus.
class InView extends StatefulWidget {
  /// Creates one of them.
  const InView({
    super.key,
    required this.isChosen,
    required this.motion,
    required this.child,
  });

  /// Whether it is the chosen one.
  final bool isChosen;

  /// How it gets there.
  final StyleMotion? motion;

  /// What it is.
  final Widget child;

  @override
  State<InView> createState() => _InViewState();
}

class _InViewState extends State<InView> {
  @override
  void initState() {
    super.initState();
    if (widget.isChosen) _show(StyleMotion.none);
  }

  @override
  void didUpdateWidget(InView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isChosen && !oldWidget.isChosen) _show();
  }

  /// Scrolls no further than it has to, and nothing that is around the others.
  void _show([StyleMotion? motion]) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final box = context.findRenderObject()!;
        final column = context.findAncestorStateOfType<ScrollableState>()!;
        final way = motion ?? slideIn(context, widget.motion);
        for (final policy in [
          ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ]) {
          column.position
              .ensureVisible(
                box,
                duration: timeOf(way),
                curve: curveOf(way),
                alignmentPolicy: policy,
              )
              .ignore();
        }
      });

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onFocusChange: (hasFocus) {
      if (hasFocus) _show();
    },
    child: widget.child,
  );
}
