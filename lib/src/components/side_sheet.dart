import 'dart:math' show max;

import 'package:animated_styled_ui/src/components/icon_button.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/sheet_way.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/surface_header.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Opens a sheet that comes from the side of the screen, for example with all
/// filters of a list.
///
/// ```dart
/// final filter = await showStyledSideSheet<Filter>(
///   context: context,
///   title: 'Filters',
///   builder: (context) => FilterForm(
///     onDone: (filter) => Navigator.pop(context, filter),
///   ),
/// );
/// ```
///
/// As with a dialog, [Navigator.pop] closes it, and the future completes with
/// what you pass to that. It also closes with a finger, a tap beside it, the
/// escape key and the back button. It is in front of the whole app.
///
/// It is on the side where the lines of a text end, or on the other one if it
/// isn't [isAtEnd]. On a phone, some of the page can still be seen beside it.
///
/// Above the content, there is the [title] with a button that closes the sheet.
/// Without a title, all of the sheet is yours, and the [semanticLabel] is what
/// a screen reader calls it.
///
/// If there is too little space, the content scrolls. With an [isScrollable] of
/// false, it is as high as the sheet, and it has to scroll by itself. So it can
/// be a [Column] with a list and some buttons below it.
///
/// The [style] goes on top of [StyledThemeData.sideSheet]. Its [Style.width]
/// says how wide the sheet is. The [titleStyle] goes on top of
/// [StyledThemeData.dialogTitle].
///
/// If it [morphs], it doesn't slide onto the screen. It grows out of what
/// somebody has just pressed, see [showStyledDialog].
Future<T?> showStyledSideSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  bool isAtEnd = true,
  Style? style,
  Style? titleStyle,
  String? semanticLabel,
  bool isScrollable = true,
  bool enableDrag = true,
  bool barrierDismissible = true,
  Color barrierColor = const Color(0x66000000),
  bool? morphs,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final page = PageStyles.of(context, to: navigator.context);
  final look = _lookOf(pageOf(context), style, isAtEnd: isAtEnd);
  final growth = growthIn(context, navigator: navigator, morphs: morphs);
  late final _SideSheetRoute<T> route;
  return navigator.push(
    route = _SideSheetRoute(
      growth: growth,
      width: _widthOf(context, look),
      edge: isAtEnd ? RawSheetEdge.end : RawSheetEdge.start,
      minGap: _gap,
      motion: rawMotionOf(look.motion),
      closeMotion: rawMotionOf(look.hidden?.motion ?? look.motion),
      barrierColor: barrierColor,
      barrierDismissible: barrierDismissible,
      dragToClose: enableDrag,
      semanticLabel: semanticLabel ?? title,
      builder: (context, details) => LikePage(
        styles: page,
        child: _SideSheet(
          growth: growth,
          details: details,
          onWidthChanged: route._takeWidth,
          title: title,
          isAtEnd: isAtEnd,
          style: style,
          titleStyle: titleStyle,
          isScrollable: isScrollable,
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

/// How much of the page there is at least beside a sheet.
const _gap = 56.0;

Style _lookOf(BuildContext context, Style? own, {required bool isAtEnd}) {
  final base = BaseLook.of(context);
  final corner = Radius.circular((base.radius * 2).clamp(0, 28));
  final isLeft = isAtEnd == (Directionality.of(context) == TextDirection.rtl);
  return lookOf(
    context,
    base: base,
    plain: Style(
      width: 360,
      padding: const EdgeInsets.all(24),
      color: base.surface,
      shape: RoundedRectangleBorder(
        borderRadius: isLeft
            ? BorderRadius.horizontal(right: corner)
            : BorderRadius.horizontal(left: corner),
      ),
      shadows: BaseLook.shadows,
      textStyle: TextStyle(color: base.onSurface),
      motion: base.slowMotion,
    ),
    part: (theme) => theme.sideSheet,
    own: own,
  );
}

/// How much space a sheet with this [look] takes, with its margin.
double _widthOf(BuildContext context, Style look) {
  final margin = (look.margin ?? EdgeInsets.zero).resolve(
    Directionality.of(context),
  );
  final widest = max(look.minWidth ?? 0, look.maxWidth ?? double.infinity);
  return look.width!.clamp(look.minWidth ?? 0, widest) + margin.horizontal;
}

/// The route of ui_core, for a sheet that can get another width.
class _SideSheetRoute<T> extends RawSideSheetRoute<T> {
  _SideSheetRoute({
    required this.growth,
    required this._width,
    required super.edge,
    required super.minGap,
    required super.motion,
    required super.closeMotion,
    required super.barrierColor,
    required super.barrierDismissible,
    required super.dragToClose,
    required super.semanticLabel,
    required super.builder,
  });

  final Growth? growth;
  double _width;

  @override
  double get width => _width;

  @override
  Simulation createSimulation({required bool forward}) =>
      forward || growth == null
      ? super.createSimulation(forward: forward)
      : backToButton(controller!, () => super.createSimulation(forward: false));

  // In a browser, the tab key would leave the app at the end of the sheet.
  @override
  TraversalEdgeBehavior get traversalEdgeBehavior =>
      TraversalEdgeBehavior.closedLoop;

  /// The sheet moves to its new width by itself. After that, a finger has to
  /// know how far it can push it.
  void _takeWidth(double width) {
    if (width == _width) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _width = width;
      if (isActive) changedExternalState();
    });
  }
}

class _SideSheet extends StatefulWidget {
  const _SideSheet({
    required this.growth,
    required this.details,
    required this.onWidthChanged,
    required this.title,
    required this.isAtEnd,
    required this.style,
    required this.titleStyle,
    required this.isScrollable,
    required this.child,
  });

  final Growth? growth;
  final RawSideSheetDetails details;
  final ValueChanged<double> onWidthChanged;
  final String? title;
  final bool isAtEnd, isScrollable;
  final Style? style, titleStyle;
  final Widget child;

  @override
  State<_SideSheet> createState() => _SideSheetState();
}

class _SideSheetState extends State<_SideSheet> {
  late final _way = SheetWay(widget.details.animation);

  @override
  void dispose() {
    _way.dispose();
    widget.growth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _SideSheet(
      :growth,
      :details,
      :title,
      :isAtEnd,
      :style,
      :isScrollable,
    ) = widget;
    final look = _lookOf(context, style, isAtEnd: isAtEnd);
    widget.onWidthChanged(_widthOf(context, look));
    final isLeft = details.side == AxisDirection.left;
    final media = MediaQuery.of(context);
    final sheet = OverflowBox(
      // On the way to another width, it stays at its edge of the screen.
      alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
      minWidth: 0,
      maxWidth: max(0, media.size.width - _gap),
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: MediaQuery(
          data: mediaInside(
            media
                .removeViewInsets(removeBottom: true)
                // A notch at the other side of the screen isn't in the way.
                .removePadding(removeLeft: !isLeft, removeRight: isLeft),
            look.margin,
            Directionality.of(context),
          ),
          child: Place(
            look: Style(margin: look.margin, motion: look.motion),
            child: Surface(
              look: lookInside(look)
                  .merge(const Style(height: double.infinity)),
              open: growth == null ? null : _way,
              growth: growth,
              isScrollable: isScrollable,
              isPrimary: true,
              title: switch (title) {
                final title? => SurfaceTitle(title, style: widget.titleStyle),
                null => null,
              },
              closeButton: StyledIconButton(
                onPressed: details.close,
                semanticLabel: RawWidgetsLocalizations.of(context)
                    .closeButtonTooltip,
                icon: const StyledGlyph(RawGlyph.close),
              ),
              // The color goes on behind the content, up to the edges of the
              // screen.
              child: SafeArea(top: title == null, child: widget.child),
            ),
          ),
        ),
      ),
    );
    return growth == null
        ? sheet
        : InPlace(way: _way, growth: growth, edge: details.side, child: sheet);
  }
}
