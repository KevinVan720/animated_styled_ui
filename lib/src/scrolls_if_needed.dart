import 'package:animated_styled_ui/src/own_places.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something on a page that is usually completely there, and only scrolls if
/// its box is too low for it.
class ScrollsIfNeeded extends StatelessWidget {
  /// Creates something that can scroll.
  const ScrollsIfNeeded({super.key, this.footer, required this.child});

  /// What stays below everything that scrolls.
  final Widget? footer;

  /// What is in the box.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The page has a scroll controller of its own.
    final content = OwnPlaces(
      child: SingleChildScrollView(primary: false, child: child),
    );
    return _WithoutLine(
      child: switch (footer) {
        final footer? => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Flexible(child: content),
            footer,
          ],
        ),
        null => content,
      },
    );
  }
}

/// In a row, a text beside it can't be on the same line as one that scrolls.
/// Flutter's scroll views only know that after they have their place.
class _WithoutLine extends SingleChildRenderObjectWidget {
  const _WithoutLine({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWithoutLine();
}

class _RenderWithoutLine extends RenderProxyBox {
  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => null;
}
