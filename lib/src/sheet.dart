import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Opens a sheet that comes from the bottom of the screen.
///
/// ```dart
/// final color = await showStyledSheet<Color>(
///   context: context,
///   semanticLabel: 'Color',
///   builder: (context) => ColorList(
///     onChosen: (color) => Navigator.pop(context, color),
///   ),
/// );
/// ```
///
/// As in Flutter's `showModalBottomSheet`, [Navigator.pop] closes it, and the
/// future completes with what you pass to that. It also closes with a finger, a
/// tap above it, the escape key and the back button.
///
/// It is in front of the whole app, so also of a bar at the bottom.
///
/// The sheet is as high as its content. With [heightFractions], it rests at
/// these heights instead, and a finger moves it from one to the next. They are
/// fractions of the space for a sheet and its margin, such as `[0.5, 1]`, and
/// it opens at the first one.
///
/// If there is too little space, the content scrolls. With an [isScrollable] of
/// false, it has to do that itself: a [ListView] without a controller also
/// moves the sheet.
///
/// The [style] goes on top of [StyledThemeData.sheet], and the [handleStyle] on
/// top of [StyledThemeData.sheetHandle].
Future<T?> showStyledSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<double>? heightFractions,
  Style? style,
  Style? handleStyle,
  String? semanticLabel,
  bool isScrollable = true,
  bool showDragHandle = true,
  bool enableDrag = true,
  bool barrierDismissible = true,
  Color barrierColor = const Color(0x66000000),
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final page = PageStyles.of(context, to: navigator.context);
  final Style(:motion, :hidden) = _lookOf(pageOf(context), style);
  return navigator.push(
    RawBottomSheetRoute<T>(
      snapSizes: heightFractions,
      enableDrag: enableDrag,
      useSafeArea: true,
      motion: rawMotionOf(motion),
      closeMotion: rawMotionOf(hidden?.motion ?? motion),
      barrierColor: barrierColor,
      barrierDismissible: barrierDismissible,
      semanticLabel: semanticLabel,
      builder: (context, details) => LikePage(
        styles: page,
        child: _SheetBox(
          details: details,
          style: style,
          handleStyle: handleStyle,
          isScrollable: isScrollable,
          hasHandle: showDragHandle,
          onTapBeside: barrierDismissible ? details.close : null,
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

Style _lookOf(BuildContext context, Style? own) {
  final base = BaseLook.of(context);
  final corner = Radius.circular((base.radius * 2).clamp(0, 28));
  return lookOf(
    context,
    base: base,
    plain: Style(
      width: double.infinity,
      maxWidth: 640,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      selfAlignment: Alignment.bottomCenter,
      color: base.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: corner),
      ),
      shadows: BaseLook.shadows,
      textStyle: TextStyle(color: base.onSurface),
      motion: base.slowMotion,
    ),
    part: (theme) => theme.sheet,
    own: own,
  );
}

class _SheetBox extends StatefulWidget {
  const _SheetBox({
    required this.details,
    required this.style,
    required this.handleStyle,
    required this.isScrollable,
    required this.hasHandle,
    required this.onTapBeside,
    required this.child,
  });

  final RawBottomSheetDetails details;
  final Style? style, handleStyle;
  final bool isScrollable, hasHandle;
  final VoidCallback? onTapBeside;
  final Widget child;

  @override
  State<_SheetBox> createState() => _SheetBoxState();
}

class _SheetBoxState extends State<_SheetBox> {
  final _sheet = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final _SheetBox(:details, :hasHandle, :isScrollable) = widget;
    final words = RawWidgetsLocalizations.of(context);
    var look = _lookOf(context, widget.style);
    final base = BaseLook.of(context).inside(look);
    final fillsHeight = details.snapSizes.isNotEmpty;
    if (fillsHeight) look = look.merge(const Style(height: double.infinity));
    // Then a tap on the handle closes it. Otherwise, it goes on to the next
    // height.
    final hasOneHeight = details.snapSizes.length < 2;
    final sheet = Place(
      look: look,
      child: KeyedSubtree(
        key: _sheet,
        child: PrimaryScrollController(
          controller: details.scrollController,
          // On a computer, a list only takes it if it is told to. There could
          // be several of them beside each other.
          automaticallyInheritForPlatforms: isScrollable
              ? TargetPlatform.values.toSet()
              : const {
                  TargetPlatform.android,
                  TargetPlatform.iOS,
                  TargetPlatform.fuchsia,
                },
          child: Surface(
            look: lookInside(look),
            isScrollable: isScrollable,
            fillsHeight: fillsHeight,
            header: hasHandle
                ? RawBottomSheetDragHandle(
                    semanticLabel: hasOneHeight
                        ? words.modalBarrierDismissLabel
                        : null,
                    builder: (context, states) => Part(
                      look: lookOf(
                        context,
                        base: base,
                        plain: _plainHandle(base),
                        part: (theme) => theme.sheetHandle,
                        own: widget.handleStyle,
                        states: states,
                      ),
                      states: states,
                    ),
                  )
                : null,
            // The color goes on below the content, down to the edge of the
            // screen.
            child: SafeArea(top: false, child: widget.child),
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      // Whoever scrolls to the top with a screen reader doesn't want to push
      // the sheet away with that. Without this, ui_core would do it.
      onScrollDown: () {},
      onScrollUp: () {},
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (widget.onTapBeside case final close?)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: close,
                // Something else says it if there is a handle, or if the
                // sheet doesn't take the whole screen.
                child: hasHandle || !hasOneHeight
                    ? null
                    : _Beside(
                        sheet: _sheet,
                        child: Semantics(
                          sortKey: const OrdinalSortKey(1),
                          label: words.modalBarrierDismissLabel,
                          onTap: close,
                        ),
                      ),
              ),
            ),
          Semantics(
            container: true,
            explicitChildNodes: true,
            sortKey: const OrdinalSortKey(0),
            child: sheet,
          ),
        ],
      ),
    );
  }
}

/// What is above a [sheet]. For a screen reader, it ends where the sheet
/// begins.
class _Beside extends SingleChildRenderObjectWidget {
  const _Beside({required this.sheet, required super.child});

  final GlobalKey sheet;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBeside(sheet);
}

class _RenderBeside extends RenderProxyBox {
  _RenderBeside(this.sheet);

  final GlobalKey sheet;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.isSemanticBoundary = true;
  }

  @override
  Rect get semanticBounds {
    final box = sheet.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return super.semanticBounds;
    final top = globalToLocal(box.localToGlobal(Offset.zero)).dy;
    return Rect.fromLTRB(0, 0, size.width, top.clamp(0, size.height));
  }
}

Style _plainHandle(BaseLook base) => Style(
  width: 36,
  height: 4,
  margin: const EdgeInsets.symmetric(vertical: 10),
  color: base.tint(0.3),
  shape: const StadiumBorder(),
  motion: base.motion,
  hovered: Style(color: base.tint(0.5)),
  dragged: Style(color: base.tint(0.6), width: 44),
  focused: base.focusRing,
);
