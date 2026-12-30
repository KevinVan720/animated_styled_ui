import 'dart:math' show max;

import 'package:animated_styled_ui/src/components/dialog.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/sheet_way.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/surface_header.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Opens a sheet that comes from the bottom of the screen. In a wide window, it
/// is in the middle, like a dialog.
///
/// ```dart
/// final color = await showStyledBottomSheet<Color>(
///   context: context,
///   title: 'Color',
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
/// If there is too little space, the content scrolls below the [title]. With an
/// [isScrollable] of false, it has to do that itself: a [ListView] without a
/// controller also moves the sheet. Without a title, the [semanticLabel] is
/// what a screen reader calls the sheet.
///
/// The [style] goes on top of [StyledThemeData.sheet], the [titleStyle] on top
/// of [StyledThemeData.dialogTitle], and the [handleStyle] on top of
/// [StyledThemeData.sheetHandle].
///
/// If it [morphs], it doesn't slide onto the screen. It grows out of what
/// somebody has just pressed, see [showStyledDialog].
///
/// The bottom of a wide window is far away from what opens the sheet, and a
/// mouse doesn't pull anything down. So if the window is at least [dialogFrom]
/// wide, the sheet is in the middle, up to 560 wide. There, it looks as
/// [StyledThemeData.dialog] says, with the [style] on top of that, and it has no
/// handle. It is as high as its content, up to the last of the
/// [heightFractions]. When somebody makes the window wider or narrower, the
/// sheet moves to its new place. With null, it always is at the bottom.
Future<T?> showStyledBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  double? dialogFrom = 600,
  List<double>? heightFractions,
  Style? style,
  Style? titleStyle,
  Style? handleStyle,
  String? semanticLabel,
  bool isScrollable = true,
  bool showDragHandle = true,
  bool enableDrag = true,
  bool barrierDismissible = true,
  Color barrierColor = const Color(0x66000000),
  bool? morphs,
}) => openSheet(
  context: context,
  morphs: morphs,
  dialogFrom: dialogFrom,
  lookOf: (context, {required isDialog}) => isDialog
      ? dialogLookOf(
          context,
          style,
          size: const Style(width: double.infinity, maxWidth: 560),
        )
      : _lookOf(context, style),
  title: title,
  heightFractions: heightFractions,
  titleStyle: titleStyle,
  handleStyle: handleStyle,
  semanticLabel: semanticLabel,
  isScrollable: isScrollable,
  hasHandle: showDragHandle,
  enableDrag: enableDrag,
  barrierDismissible: barrierDismissible,
  barrierColor: barrierColor,
  builder: builder,
);

/// What a sheet looks like, at the bottom of the screen or in the middle.
typedef LookOfSheet = Style Function(
  BuildContext context, {
  required bool isDialog,
});

/// Opens something at the bottom of the screen, or in the middle of a window
/// that is at least [dialogFrom] wide, that looks as [lookOf] says.
Future<T?> openSheet<T>({
  required BuildContext context,
  required bool? morphs,
  required double? dialogFrom,
  required LookOfSheet lookOf,
  String? title,
  List<double>? heightFractions,
  Style? titleStyle,
  Style? handleStyle,
  String? semanticLabel,
  required bool isScrollable,
  bool hasHandle = false,
  required bool enableDrag,
  required bool barrierDismissible,
  required Color barrierColor,
  required WidgetBuilder builder,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final page = PageStyles.of(context, to: navigator.context);
  final isDialog =
      dialogFrom != null && MediaQuery.widthOf(navigator.context) >= dialogFrom;
  final Style(:motion, :hidden) = lookOf(pageOf(context), isDialog: isDialog);
  final growth = growthIn(context, navigator: navigator, morphs: morphs);
  return navigator.push(
    _SheetRoute(
      growth: growth,
      dialogFrom: dialogFrom,
      snapSizes: heightFractions,
      enableDrag: enableDrag,
      motion: rawMotionOf(motion),
      closeMotion: rawMotionOf(hidden?.motion ?? motion),
      barrierColor: barrierColor,
      barrierDismissible: barrierDismissible,
      semanticLabel: semanticLabel ?? title,
      builder: (context, details) => LikePage(
        styles: page,
        child: _SheetBox(
          growth: growth,
          details: details,
          lookOf: lookOf,
          title: title,
          titleStyle: titleStyle,
          handleStyle: handleStyle,
          isScrollable: isScrollable,
          hasHandle: hasHandle,
          onTapBeside: barrierDismissible ? details.close : null,
          child: Builder(builder: builder),
        ),
      ),
      useSafeArea: true,
    ),
  );
}

/// The route of ui_core, for a sheet that can go back to a button.
class _SheetRoute<T> extends RawBottomSheetRoute<T> {
  _SheetRoute({
    required this.growth,
    required super.dialogFrom,
    required super.snapSizes,
    required super.enableDrag,
    required super.motion,
    required super.closeMotion,
    required super.barrierColor,
    required super.barrierDismissible,
    required super.semanticLabel,
    required super.builder,
    required super.useSafeArea,
  });

  final Growth? growth;

  @override
  Simulation createSimulation({required bool forward}) =>
      forward || growth == null
      ? super.createSimulation(forward: forward)
      : backToButton(controller!, () => super.createSimulation(forward: false));

  /// ui_core would also let it fade in the middle. But there, it already opens
  /// as its style says.
  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => canSlide(context)
      ? child
      : super.buildTransitions(context, animation, secondaryAnimation, child);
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
      // It only slides, unless a style wants more than that.
      hidden: const Style(),
    ),
    part: (theme) => theme.sheet,
    own: own,
  );
}

class _SheetBox extends StatefulWidget {
  const _SheetBox({
    required this.growth,
    required this.details,
    required this.lookOf,
    required this.title,
    required this.titleStyle,
    required this.handleStyle,
    required this.isScrollable,
    required this.hasHandle,
    required this.onTapBeside,
    required this.child,
  });

  final Growth? growth;
  final RawBottomSheetDetails details;
  final LookOfSheet lookOf;
  final String? title;
  final Style? titleStyle, handleStyle;
  final bool isScrollable, hasHandle;
  final VoidCallback? onTapBeside;
  final Widget child;

  @override
  State<_SheetBox> createState() => _SheetBoxState();
}

class _SheetBoxState extends State<_SheetBox> {
  final _sheet = GlobalKey();

  /// Somebody who begins to want less motion gets another animation.
  late final _shown = ProxyAnimation(widget.details.animation);
  late final _way = SheetWay(_shown);

  /// Whether it has just got to the other place, because somebody has made the
  /// window wider or narrower.
  bool _isElsewhere = false;

  /// Whether the handle is still closing, because the sheet has moved to the
  /// middle.
  bool _isHandleGoing = false;

  @override
  void didUpdateWidget(_SheetBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final RawBottomSheetDetails(:animation, :isDialog) = widget.details;
    _shown.parent = animation;
    _isElsewhere = isDialog != oldWidget.details.isDialog;
    if (_isElsewhere) _isHandleGoing = isDialog;
  }

  @override
  void dispose() {
    _way.dispose();
    widget.growth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _SheetBox(:growth, :details) = widget;
    final isDialog = details.isDialog;
    var look = widget.lookOf(context, isDialog: isDialog);
    if (isDialog) {
      look = look.copyWith(margin: _farEnough(look.margin));
    } else if (_share != null) {
      look = look.merge(const Style(height: double.infinity));
    }
    // Whoever wants less motion only sees it there.
    if (_isElsewhere && !canSlide(context)) {
      look = look.copyWith(motion: StyleMotion.none);
    }
    return InPlace(
      way: _way,
      growth: growth,
      edge: AxisDirection.down,
      distance: isDialog ? _rise : null,
      child: _SheetRoom(
        sheet: _sheet,
        share: _share,
        isDialog: isDialog,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          // Whoever scrolls to the top with a screen reader doesn't want to push
          // the sheet away with that. Without this, ui_core would do it.
          onScrollDown: () {},
          onScrollUp: () {},
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              // In a window that is wider than the sheet, there is some space at
              // both sides of it. In the middle, that belongs to the barrier.
              if (widget.onTapBeside case final close? when !isDialog)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: close,
                  ),
                ),
              KeyedSubtree(
                key: const ValueKey('sheet'),
                child: _place(context, look),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// How much of the room it takes if it has some fractions. Otherwise, that is
  /// up to its content.
  Animation<double>? get _share => switch (widget.details) {
    RawBottomSheetDetails(snapSizes: []) => null,
    RawBottomSheetDetails(:final size) => size,
  };

  /// ui_core always leaves some space beside something in the middle. There,
  /// nobody can press anything that belongs to it.
  EdgeInsets _farEnough(EdgeInsetsGeometry? margin) {
    final EdgeInsets(:left, :top, :right, :bottom) = (margin ?? EdgeInsets.zero)
        .resolve(Directionality.of(context));
    return EdgeInsets.fromLTRB(
      max(_beside, left),
      max(_beside, top),
      max(_beside, right),
      max(_beside, bottom),
    );
  }

  Widget _place(BuildContext context, Style look) {
    final _SheetBox(:growth, :details, :isScrollable, :title) = widget;
    final base = BaseLook.of(context).inside(look);
    return Place(
      look: look,
      child: _ShareOfRoom(
        key: _sheet,
        share: _share,
        margin: look.margin?.vertical ?? 0,
        child: PrimaryScrollController(
          // The one of ui_core also pulls the sheet. The one of the route is
          // what the keys scroll, wherever the focus is.
          controller: details.isDialog
              ? PrimaryScrollController.of(context)
              : details.scrollController,
          child: MediaQuery(
            data: mediaInside(
              MediaQuery.of(context),
              look.margin,
              Directionality.of(context),
            ),
            child: Surface(
              look: lookInside(look),
              open: _way,
              growth: growth,
              isScrollable: isScrollable,
              isPrimary: true,
              title: switch (title) {
                final title? => SurfaceTitle(
                  title,
                  style: widget.titleStyle,
                  gap: 8,
                ),
                null => null,
              },
              handle: widget.hasHandle ? _handle(context, base, look) : null,
              // The color goes on below the content, down to the edge of the
              // screen.
              child: SafeArea(top: false, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }

  /// What a finger pulls. There is nothing to pull in the middle, so it goes
  /// away when the sheet moves there.
  Widget _handle(BuildContext context, BaseLook base, Style look) {
    final RawBottomSheetDetails(:isDialog, :snapSizes) = widget.details;
    Widget handle(BuildContext context, Set<WidgetState> states) =>
        RawTapTargetPadding(
          child: Part(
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
        );
    return LazyContainer(
      style: Style(
        motion: look.motion,
        hidden: const Style(height: 0, opacity: 0),
      ),
      hidden: isDialog,
      startsHidden: false,
      onEnd: _isHandleGoing
          ? () => setState(() => _isHandleGoing = false)
          : null,
      child: switch (isDialog) {
        true when !_isHandleGoing => null,
        true => handle(context, const {}),
        false => RawBottomSheetDragHandle(
          // With only one height, a tap closes it. Otherwise, it goes on to the
          // next one.
          semanticLabel: snapSizes.length < 2
              ? RawWidgetsLocalizations.of(context).modalBarrierDismissLabel
              : null,
          builder: handle,
        ),
      },
    );
  }
}

/// How much space ui_core leaves beside a sheet in the middle, and how far
/// below its place that begins.
const _beside = 16.0, _rise = 24.0;

/// All of the room that a [sheet] can have. The sheet itself knows its margin,
/// and where in the room it is, so it can also move from the bottom to the
/// middle.
///
/// But ui_core has to know how high the sheet is. That is how far it slides it,
/// and whoever pulls it down by half of that closes it.
class _SheetRoom extends SingleChildRenderObjectWidget {
  const _SheetRoom({
    required this.sheet,
    required this.share,
    required this.isDialog,
    required super.child,
  });

  final GlobalKey sheet;

  /// How much of the room ui_core gives to a sheet with some fractions.
  final Animation<double>? share;

  final bool isDialog;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSheetRoom(sheet, share, isDialog: isDialog);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSheetRoom)
        ..share = share
        ..isDialog = isDialog;
}

class _RenderSheetRoom extends RenderShiftedBox {
  _RenderSheetRoom(this.sheet, this._share, {required this._isDialog})
    : super(null);

  final GlobalKey sheet;

  /// Whenever this changes, there also is another height.
  Animation<double>? _share;
  set share(Animation<double>? value) {
    if (value == _share) return;
    _share = value;
    markNeedsLayout();
  }

  bool _isDialog;
  set isDialog(bool value) {
    if (value == _isDialog) return;
    _isDialog = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child!, constraints = this.constraints;
    // The space that ui_core leaves is a part of the margin.
    final beside = _isDialog ? _beside : 0.0;
    final room = constraints.maxHeight / (_share?.value ?? 1);
    child.layout(
      BoxConstraints(
        minWidth: constraints.minWidth + 2 * beside,
        maxWidth: constraints.maxWidth + 2 * beside,
        maxHeight: room + 2 * beside,
      ),
      parentUsesSize: true,
    );
    final Size(:width, :height) = child.size;
    final double top;
    if (_isDialog) {
      size = constraints.biggest;
      top = -((room - size.height) / 2).roundToDouble() - beside;
    } else {
      size = constraints.constrain(Size(width, height - _topIn(child)));
      top = size.height - height;
    }
    (child.parentData! as BoxParentData).offset = Offset(-beside, top);
  }

  /// Where the sheet begins in the [room]. Nobody can ask for that in the usual
  /// way during a layout.
  double _topIn(RenderBox room) {
    double top = 0;
    RenderObject? node = sheet.currentContext?.findRenderObject();
    while (node != null && node != room) {
      if (node.parentData case BoxParentData(:final offset)) top += offset.dy;
      node = node.parent;
    }
    return node == null ? 0 : top;
  }
}

/// Is only as high as the [share] of the room that a sheet has now.
class _ShareOfRoom extends SingleChildRenderObjectWidget {
  const _ShareOfRoom({
    super.key,
    required this.share,
    required this.margin,
    required super.child,
  });

  final Animation<double>? share;

  /// How much of the room is above and below the sheet.
  final double margin;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderShareOfRoom(share, margin);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderShareOfRoom)
        ..share = share
        ..margin = margin;
}

class _RenderShareOfRoom extends RenderProxyBox {
  _RenderShareOfRoom(this._share, this._margin);

  Animation<double>? _share;
  set share(Animation<double>? value) {
    if (value == _share) return;
    if (attached) {
      _share?.removeListener(markNeedsLayout);
      value?.addListener(markNeedsLayout);
    }
    _share = value;
    markNeedsLayout();
  }

  double _margin;
  set margin(double value) {
    if (value == _margin) return;
    _margin = value;
    markNeedsLayout();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _share?.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _share?.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void performLayout() {
    var constraints = this.constraints;
    if (_share case Animation(value: final share)) {
      final room = constraints.maxHeight + _margin;
      constraints = constraints.copyWith(
        maxHeight: max(constraints.minHeight, room * share - _margin),
      );
    }
    child!.layout(constraints, parentUsesSize: true);
    size = this.constraints.constrain(child!.size);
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
