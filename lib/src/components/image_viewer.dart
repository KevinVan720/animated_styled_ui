import 'dart:math' show max;
import 'dart:ui' show lerpDouble;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/icon_button.dart';
import 'package:animated_styled_ui/src/components/progress_ring.dart';
import 'package:animated_styled_ui/src/components/status_view.dart';
import 'package:animated_styled_ui/src/flying_picture.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/keep_toasts_above.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/turned.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows some pictures in front of the whole app, one at a time.
///
/// ```dart
/// final last = await showStyledImageViewer(
///   context: context,
///   images: const [
///     RawViewerImage(
///       NetworkImage('https://example.com/bison.jpg'),
///       title: 'Bison calf',
///       caption: 'Yellowstone',
///     ),
///     RawViewerImage(
///       NetworkImage('https://example.com/geyser.jpg'),
///       title: 'Geyser',
///     ),
///   ],
/// );
/// ```
///
/// A swipe or an arrow key goes to the next picture. A pinch, a double tap or
/// the wheel of a mouse makes it larger. The escape key, the back button, or a
/// finger that pulls the picture away closes the viewer. The future completes
/// with the index of the last picture then.
///
/// It starts with the one at the [initialIndex], and tells [onIndexChanged]
/// about all others. If there is a [StyledThumbnail] of it on the page, the
/// picture opens out of that, and goes back into the one of the last picture.
///
/// The names of the pictures are in a bar above them, together with what the
/// [actionsBuilder] adds for the picture with this index, such as some
/// [StyledIconButton]s. All of them are small in a bar below. A tap on the
/// picture hides both bars.
///
/// The [style] is what is behind the pictures, on top of
/// [StyledThemeData.imageViewer]. The [barStyle] is that of both bars, on top of
/// [StyledThemeData.imageViewerBar], and the [titleStyle] that of the name of a
/// picture, on top of [StyledThemeData.imageViewerTitle]. The [itemStyle] is
/// that of each small picture, on top of [StyledThemeData.imageViewerItem]. The
/// one that somebody sees is in the state [WidgetState.selected].
Future<int?> showStyledImageViewer({
  required BuildContext context,
  required List<RawViewerImage> images,
  int initialIndex = 0,
  List<Widget> Function(BuildContext context, int index)? actionsBuilder,
  ValueChanged<int>? onIndexChanged,
  Style? style,
  Style? barStyle,
  Style? titleStyle,
  Style? itemStyle,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final styles = _Styles(
    behind: style,
    bar: barStyle,
    title: titleStyle,
    item: itemStyle,
  );
  final Style(:motion, :hidden) = styles.behindIn(pageOf(context));
  // A picture gets as large as it can be. So it doesn't swing.
  RawMotion straight(StyleMotion? motion) =>
      rawMotionOf(motion == null ? null : steady(motion));
  final bars = _Bars();
  final startsLike = SmallPicture.of(images, initialIndex)?.look;
  late final _ViewerRoute route;
  route = _ViewerRoute(
    page: PageStyles.of(context, to: navigator.context),
    bars: bars,
    // The app can take a picture out of its own list while somebody sees it.
    images: [...images],
    initialIndex: initialIndex,
    onIndexChanged: onIndexChanged,
    motion: straight(motion),
    closeMotion: straight(hidden?.motion ?? motion),
    paddingOf: (context, size) =>
        bars.spaceIn(context, size, hasLower: route.images.length > 1),
    loadingBuilder: (context, progress) =>
        _InsteadOfIt(child: StyledProgressRing(value: progress)),
    errorBuilder: (context, retry) => _InsteadOfIt(
      child: StyledStatusView.error(
        title: RawWidgetsLocalizations.of(context).imageErrorLabel,
        onRetry: retry,
      ),
    ),
    layoutBuilder: (context, details, pictures) => _Viewer(
      details: details,
      whenOpen: route.whenOpen,
      startsLike: startsLike,
      pictures: pictures,
      bars: bars,
      styles: styles,
      actionsBuilder: actionsBuilder,
    ),
  );
  return navigator.push(route);
}

/// From this width on, there is space for buttons beside a picture.
const _wide = 700.0;

/// How high the bars are, as soon as they are there. The pictures are between
/// them.
class _Bars extends ChangeNotifier {
  /// How high the upper one, which is `true`, and the lower one are now, and how
  /// much space the pictures leave for them.
  final _heights = <bool, double>{}, _spaces = <bool, double>{};

  /// The bars that can get higher without moving the pictures.
  final _kept = <bool>{};

  bool _isZoomed = false;
  bool _isGone = false;

  /// Whether there is only a part of a picture to see. If that moved, ui_core
  /// would show all of it again. So until then, it stays where it is.
  set isZoomed(bool value) {
    _isZoomed = value;
    for (final MapEntry(key: isUpper, value: height) in _heights.entries) {
      if (value) {
        _kept.add(isUpper);
      } else if (height == _spaces[isUpper]) {
        _kept.remove(isUpper);
      }
    }
  }

  void set({required bool isUpper, required double height}) {
    _heights[isUpper] = height;
    if (!_kept.contains(isUpper)) _move(isUpper);
  }

  /// Called when a bar has come to rest. From then on, it is as high as it is
  /// for a whole picture.
  void rest({required bool isUpper}) {
    if (!_isZoomed && _kept.remove(isUpper)) _move(isUpper);
  }

  void _move(bool isUpper) {
    if (_isGone || _spaces[isUpper] == _heights[isUpper]) return;
    _spaces[isUpper] = _heights[isUpper]!;
    notifyListeners();
  }

  /// The space around the pictures.
  EdgeInsets space = EdgeInsets.zero;

  /// The same for a screen of this [size].
  EdgeInsets spaceIn(
    BuildContext context,
    Size size, {
    required bool hasLower,
  }) {
    final edges = MediaQuery.paddingOf(context);
    final (side, gap) = size.width > _wide ? (72.0, 16.0) : (0.0, 0.0);
    const usual = 56.0;
    return space = EdgeInsets.fromLTRB(
      max(side, edges.left),
      (_spaces[true] ?? edges.top + usual) + gap,
      max(side, edges.right),
      (_spaces[false] ?? edges.bottom + (hasLower ? usual : 0)) + gap,
    );
  }

  @override
  void dispose() {
    _isGone = true;
    super.dispose();
  }
}

/// The route of ui_core, with the look of the page that opens it.
class _ViewerRoute extends RawImageViewerRoute {
  _ViewerRoute({
    required this.page,
    required this.bars,
    required super.images,
    required super.initialIndex,
    required super.onIndexChanged,
    required super.motion,
    required super.closeMotion,
    required super.paddingOf,
    required super.loadingBuilder,
    required super.errorBuilder,
    required super.layoutBuilder,
  });

  final PageStyles page;
  final _Bars bars;

  /// What somebody has asked for while it was still opening.
  final _asked = <VoidCallback>[];

  /// Goes to another picture. While the first one opens out of a small one,
  /// ui_core doesn't have the others yet. So this waits until it is there.
  void whenOpen(VoidCallback go) {
    final open = animation!;
    if (open.isCompleted) return go();
    _asked.add(go);
    if (_asked.length > 1) return;
    void onChanged(AnimationStatus status) {
      open.removeStatusListener(onChanged);
      final asked = [..._asked];
      _asked.clear();
      if (status != AnimationStatus.completed) return;
      for (final go in asked) {
        go();
      }
    }

    open.addStatusListener(onChanged);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => LikePage(
    styles: page,
    child: ListenableBuilder(
      listenable: bars,
      builder: (context, _) =>
          super.buildPage(context, animation, secondaryAnimation),
    ),
  );

  @override
  void dispose() {
    bars.dispose();
    super.dispose();
  }
}

/// The styles of the parts, and what each of them looks like with that.
class _Styles {
  const _Styles({
    required this.behind,
    required this.bar,
    required this.title,
    required this.item,
  });

  final Style? behind, bar, title, item;

  Style behindIn(BuildContext context) {
    final page = pageLookOf(context);
    return lookOf(
      context,
      base: BaseLook.of(context),
      plain: Style(
        color: page.color,
        textStyle: page.textStyle,
        motion: page.motion,
        hidden: const Style(opacity: 0),
      ),
      part: (theme) => theme.imageViewer,
      own: behind,
    );
  }

  /// The look of a bar on something that looks like [base].
  Style barIn(
    BuildContext context,
    BaseLook base, {
    required bool isUpper,
    required Set<WidgetState> states,
  }) {
    Border line(double opacity) {
      final side = BorderSide(color: base.tint(opacity));
      return isUpper ? Border(bottom: side) : Border(top: side);
    }

    return lookOf(
      context,
      base: base,
      // The buttons in there keep their size.
      followsDensity: false,
      plain: Style(
        minHeight: isUpper ? base.density.height(56, least: base.target) : null,
        padding: const EdgeInsets.all(8),
        color: base.page.withValues(alpha: 0),
        shape: line(0),
        motion: base.slowMotion,
        scrolledUnder: Style(color: base.page, shape: line(0.12)),
        hidden: Style(opacity: 0, offset: Offset(0, isUpper ? -8 : 8)),
      ),
      part: (theme) => theme.imageViewerBar,
      own: bar,
      states: states,
    );
  }

  Style titleIn(BuildContext context, BaseLook base) => lookOf(
    context,
    base: base,
    plain: Style(
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      motion: base.motion,
    ),
    kind: (theme) => theme.titles,
    part: (theme) => theme.imageViewerTitle,
    own: title,
  );

  Style itemIn(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      lookOf(
        context,
        base: base,
        plain: Style(
          // Together with the margin, a finger can hit each of them.
          width: max(36, base.target - 4),
          height: max(40, base.target),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          color: base.tint(0.08),
          shape: base.corners(0.5),
          clipBehavior: Clip.antiAlias,
          opacity: 0.55,
          motion: base.slowMotion,
          hovered: const Style(opacity: 0.85),
          focused: base.focusRing,
          selected: const Style(width: 52, opacity: 1),
        ),
        part: (theme) => theme.imageViewerItem,
        own: item,
        states: states,
      );
}

/// Everything in the viewer.
class _Viewer extends StatelessWidget {
  const _Viewer({
    required this.details,
    required this.whenOpen,
    required this.startsLike,
    required this.pictures,
    required this.bars,
    required this.styles,
    required this.actionsBuilder,
  });

  final RawImageViewerDetails details;

  /// Does something as soon as all of it is open.
  final ValueSetter<VoidCallback> whenOpen;

  /// What the small picture looked like that it opens out of.
  final Style? startsLike;

  final Widget pictures;
  final _Bars bars;
  final _Styles styles;
  final List<Widget> Function(BuildContext context, int index)? actionsBuilder;

  @override
  Widget build(BuildContext context) {
    final RawImageViewerDetails(
      :images,
      :index,
      :count,
      :hasMouse,
      :showsControls,
    ) = details;
    final behind = styles.behindIn(context);
    final base = BaseLook.of(context).inside(behind);
    final isZoomed = bars.isZoomed = details.zoomOut != null;
    final states = {if (isZoomed) WidgetState.scrolledUnder};
    Widget bar({required bool isUpper, required Widget child}) => Positioned(
      left: 0,
      right: 0,
      top: isUpper ? 0 : null,
      bottom: isUpper ? null : 0,
      child: _Bar(
        look: styles.barIn(context, base, isUpper: isUpper, states: states),
        base: base,
        states: states,
        isUpper: isUpper,
        isShown: showsControls,
        bars: bars,
        child: child,
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BaseLook.isLight(base.page)
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Part.opening(
            look: lookInside(behind),
            open: details.presence,
            child: const SizedBox.expand(),
          ),
          Part(
            look: Style(textStyle: behind.textStyle, motion: behind.motion),
            appears: false,
            ground: base.page,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: FlyingPicture(
                    images: images,
                    index: index,
                    startsLike: startsLike,
                    padding: bars.space,
                    child: Stack(fit: StackFit.expand, children: [pictures]),
                  ),
                ),
                for (final isNext in const [false, true])
                  PositionedDirectional(
                    start: isNext ? null : 16,
                    end: isNext ? 16 : null,
                    top: 0,
                    bottom: 0,
                    child: _SideButton(
                      onPressed: switch (isNext
                          ? details.next
                          : details.previous) {
                        final go? => () => whenOpen(go),
                        null => null,
                      },
                      isNext: isNext,
                      isShown:
                          showsControls &&
                          hasMouse &&
                          count > 1 &&
                          MediaQuery.widthOf(context) > _wide,
                    ),
                  ),
                bar(
                  isUpper: true,
                  child: _Title(
                    details: details,
                    styles: styles,
                    actionsBuilder: actionsBuilder,
                  ),
                ),
                if (count > 1)
                  bar(
                    isUpper: false,
                    child: _SmallPictures(
                      details: details,
                      whenOpen: whenOpen,
                      styles: styles,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What is there as long as there is no picture. It fades in.
class _InsteadOfIt extends StatelessWidget {
  const _InsteadOfIt({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Part(
    look: Style(
      motion: BaseLook.of(context).slowMotion,
      hidden: const Style(opacity: 0),
    ),
    child: child,
  );
}

/// Something that goes away while somebody only wants to see the picture.
class _Control extends StatelessWidget {
  const _Control({required this.isShown, required this.child});

  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !isShown,
    child: ExcludeFocus(
      excluding: !isShown,
      child: ExcludeSemantics(excluding: !isShown, child: child),
    ),
  );
}

/// One of the two bars, with the space for the edges of a phone.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.look,
    required this.base,
    required this.states,
    required this.isUpper,
    required this.isShown,
    required this.bars,
    required this.child,
  });

  final Style look;
  final BaseLook base;
  final Set<WidgetState> states;
  final bool isUpper;
  final bool isShown;
  final _Bars bars;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final margin = look.margin?.resolve(Directionality.of(context));
    final isFloating = margin != null && margin != EdgeInsets.zero;
    Widget safe(Widget child) =>
        SafeArea(top: isUpper, bottom: !isUpper, child: child);
    final inside = lookInside(look, isWide: true);
    final box = Place(
      look: look,
      child: MovingBox(
        style: inside,
        states: states,
        hidden: !isShown,
        ground: base.inside(inside).page,
        onEnd: () => bars.rest(isUpper: isUpper),
        child: isFloating ? child : safe(child),
      ),
    );
    return _Control(
      isShown: isShown,
      child: _Height(
        onChanged: (height) => bars.set(isUpper: isUpper, height: height),
        child: isFloating ? safe(box) : box,
      ),
    );
  }
}

/// Says how high something is, after each frame where that changes.
class _Height extends SingleChildRenderObjectWidget {
  const _Height({required this.onChanged, required super.child});

  final ValueChanged<double> onChanged;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeight(onChanged);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderHeight).onChanged = onChanged;
}

class _RenderHeight extends RenderProxyBox {
  _RenderHeight(this.onChanged);

  ValueChanged<double> onChanged;
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == _height) return;
    _height = size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_height case final height? when attached) onChanged(height);
    });
  }
}

/// The name of the picture, and what somebody can do with it.
class _Title extends StatelessWidget {
  const _Title({
    required this.details,
    required this.styles,
    required this.actionsBuilder,
  });

  final RawImageViewerDetails details;
  final _Styles styles;
  final List<Widget> Function(BuildContext context, int index)? actionsBuilder;

  @override
  Widget build(BuildContext context) {
    final RawImageViewerDetails(:index, :count, :image, :hasMouse) = details;
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);

    /// One line of text that can change.
    Widget line(String? text) => Changing(
      value: text,
      alignment: AlignmentDirectional.centerStart,
      motion: base.slowMotion,
      child: text == null
          ? const SizedBox.shrink()
          : Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    Widget button(
      String label,
      RawGlyph glyph,
      VoidCallback? onPressed, {
      required Object key,
    }) => StyledIconButton(
      key: PartKey(key),
      semanticLabel: label,
      onPressed: onPressed,
      icon: StyledGlyph(glyph),
    );
    final buttons = [
      ...?actionsBuilder?.call(context, index),
      if (hasMouse) ...[
        button(
          words.zoomOutTooltip,
          RawGlyph.remove,
          details.zoomOut,
          key: 'zoom out',
        ),
        button(
          words.zoomInTooltip,
          RawGlyph.add,
          details.zoomIn,
          key: 'zoom in',
        ),
      ],
      button(
        words.closeButtonLabel,
        RawGlyph.close,
        details.close,
        key: 'close',
      ),
    ];
    final others = [
      if (count > 1) words.positionLabel(index + 1, count),
      ?image.caption,
    ];
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The picture itself says its name, and which one it is.
                ExcludeSemantics(
                  child: Part(
                    look: styles.titleIn(context, base),
                    child: line(image.title),
                  ),
                ),
                Semantics(
                  label: image.caption,
                  excludeSemantics: true,
                  child: Part(
                    look: Style(
                      textStyle: TextStyle(
                        fontSize: 12.5,
                        color: base.paleText,
                      ),
                      motion: base.motion,
                    ),
                    child: line(others.isEmpty ? null : others.join(' · ')),
                  ),
                ),
              ],
            ),
          ),
        ),
        ComeAndGo(
          direction: Axis.horizontal,
          children: [
            for (final (index, button) in buttons.indexed)
              Padding(
                key: PartKey(button.key ?? index),
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: button,
              ),
          ],
        ),
      ],
    );
  }
}

/// A button that goes to the picture before or after this one.
class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.onPressed,
    required this.isNext,
    required this.isShown,
  });

  final VoidCallback? onPressed;
  final bool isNext;
  final bool isShown;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    final look = ButtonBox.lookIn(
      context,
      const {},
      kind: ButtonKind.icon,
      style: null,
    );
    return Center(
      child: _Control(
        isShown: isShown,
        child: MovingBox(
          style: Style(
            motion: motionIn(context, base.slowMotion),
            hidden: const Style(opacity: 0),
          ),
          hidden: !isShown,
          child: StyledIconButton(
            semanticLabel: isNext
                ? words.nextImageTooltip
                : words.previousImageTooltip,
            onPressed: onPressed,
            // A large picture can be behind it.
            style: (look.color?.a ?? 0) == 0 && look.gradient == null
                ? Style(color: base.page.withValues(alpha: 0.8))
                : null,
            icon: StyledGlyph(
              isNext ? RawGlyph.chevronEnd : RawGlyph.chevronStart,
            ),
          ),
        ),
      ),
    );
  }
}

/// All pictures in a row. The one that somebody sees is wider than the others,
/// and always in the middle, if there are enough of them.
class _SmallPictures extends StatefulWidget {
  const _SmallPictures({
    required this.details,
    required this.whenOpen,
    required this.styles,
  });

  final RawImageViewerDetails details;
  final ValueSetter<VoidCallback> whenOpen;
  final _Styles styles;

  @override
  State<_SmallPictures> createState() => _SmallPicturesState();
}

class _SmallPicturesState extends State<_SmallPictures>
    with SingleTickerProviderStateMixin {
  /// The first number is which one is wide now. On the way to another one, that
  /// is between two of them, and both are a part of that wider.
  ///
  /// The next ones are how wide each of them is, how wide the one is that
  /// somebody sees, and how high they are, with the space around them.
  Glide? _numbers;

  final _controller = ScrollController();

  /// How wide the screen was at the last time.
  double? _screen;

  double _widthOf(int index) {
    final [now, usual, chosen, _] = _numbers!.values;
    return lerpDouble(usual, chosen, max(0, 1 - (index - now).abs()))!;
  }

  void _onMove() {
    setState(() {});
    _showIt();
  }

  /// Brings it to the middle, as far as the row goes.
  void _showIt() {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    if (!position.hasContentDimensions) return;
    final [now, usual, chosen, _] = _numbers!.values;
    position.jumpTo(
      (now * usual + chosen / 2 - position.viewportDimension / 2).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  @override
  void dispose() {
    _numbers?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _SmallPictures(:details, :whenOpen, :styles) = widget;
    final RawImageViewerDetails(:images, :index, :count) = details;
    final base = BaseLook.of(context);
    final words = RawWidgetsLocalizations.of(context);
    Size sizeOf(Style look) {
      final margin = marginOf(context, look);
      return Size(
        (look.width ?? 0) + margin.horizontal,
        (look.height ?? 0) + margin.vertical,
      );
    }

    final look = styles.itemIn(context, base, const {});
    final usual = sizeOf(look);
    final chosen = sizeOf(
      styles.itemIn(context, base, const {WidgetState.selected}),
    );
    final numbers = [
      index.toDouble(),
      usual.width,
      chosen.width,
      max(usual.height, chosen.height),
    ];
    (_numbers ??= Glide(vsync: this, places: numbers, padding: EdgeInsets.zero)
          ..addListener(_onMove))
        .moveTo(numbers, EdgeInsets.zero, slideIn(context, look.motion));
    final [_, usualNow, chosenNow, heightNow] = _numbers!.values;
    if (_screen != (_screen = MediaQuery.widthOf(context))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showIt());
    }
    return KeepToastsAbove(
      child: Center(
        heightFactor: 1,
        child: SizedBox(
          width: usualNow * (count - 1) + chosenNow,
          height: heightNow,
          // The arrow keys go to all of them already.
          child: Focus(
            canRequestFocus: false,
            descendantsAreTraversable: false,
            includeSemantics: false,
            child: ListView.builder(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              clipBehavior: Clip.none,
              itemCount: count,
              itemExtentBuilder: (index, _) =>
                  index < count ? _widthOf(index) : null,
              itemBuilder: (context, item) => RawButton(
                onPressed: () => whenOpen(() => details.goTo(item)),
                semanticLabel:
                    images[item].semanticLabel ??
                    images[item].title ??
                    words.positionLabel(item + 1, count),
                semanticSelected: item == index,
                excludeSemantics: true,
                builder: (context, states, _) {
                  final all = {
                    ...states,
                    if (item == index) WidgetState.selected,
                  };
                  final look = styles.itemIn(context, base, all);
                  return Center(
                    child: Padding(
                      padding: marginOf(context, look),
                      child: Part(
                        look: lookInside(look, isWide: true),
                        states: all,
                        appears: false,
                        child: CoveringPicture(images[item]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
