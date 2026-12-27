import 'dart:math' show max;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/app_bar.dart';
import 'package:animated_styled_ui/src/keep_toasts_above.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/page_foot.dart';
import 'package:animated_styled_ui/src/page_layout.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/shrinking_bar.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawStatusBarScrollToTop, RawToasterKeepClear;

/// A page of an app.
///
/// ```dart
/// StyledScaffold(
///   appBar: const StyledAppBar(title: 'Notes'),
///   body: ListView(children: notes),
///   floatingButton: StyledButton.floating(
///     onPressed: addNote,
///     icon: const Icon(addIcon),
///     semanticLabel: 'New note',
///   ),
/// )
/// ```
///
/// Nothing on it is behind the notch or the keyboard, and the messages of
/// `showStyledToast` stay above its [footer] and its [floatingButton]. If
/// somebody taps on the status bar of an iPhone, the page scrolls to its top.
/// For that, its scroll view may not have a controller of its own.
///
/// In a sheet or a dialog, it has the color of that, and it is only as high as
/// it has to be.
class StyledScaffold extends StatefulWidget {
  /// Creates a page.
  const StyledScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.footer,
    this.floatingButton,
    this.style,
  });

  /// What is at the top, which is usually a [StyledAppBar]. If that is large,
  /// it gets small while the [body] scrolls.
  final Widget? appBar;

  /// What the page is about.
  ///
  /// At the bottom of the screen, a list goes on behind the system's own bar.
  /// Anything else that is there belongs into the [footer] or into a
  /// [SafeArea].
  final Widget body;

  /// What stays at the bottom, also above the keyboard, such as a button to
  /// save something. A `StyledNavigationBar` goes down to the edge of the
  /// screen, and the keyboard covers it.
  final Widget? footer;

  /// A button in front of the [body]. A list ends above it.
  ///
  /// With a [ListView.padding] of its own, a list doesn't know about the button
  /// and the edges of the screen any more. Then add [MediaQuery.paddingOf] to
  /// that, which has space for both.
  final Widget? floatingButton;

  /// What the page looks like, on top of [StyledThemeData.page].
  final Style? style;

  @override
  State<StyledScaffold> createState() => _StyledScaffoldState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<Style>('style', style, defaultValue: null),
    );
  }
}

class _StyledScaffoldState extends State<StyledScaffold> {
  /// The bar and the body are somewhere else below a large title.
  final _bar = GlobalKey(), _body = GlobalKey();

  bool get _isLarge => switch (widget.appBar) {
    StyledAppBar(:final isLarge) => isLarge,
    _ => false,
  };

  /// Whether the bar gets lower along with a list. After a large title, that
  /// goes on until the bar has got as low as without one. So it doesn't open
  /// above a list that has scrolled.
  late bool _canShrink = _isLarge;

  void _onSmall() {
    if (mounted && !_isLarge) setState(() => _canShrink = false);
  }

  @override
  void didUpdateWidget(StyledScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isLarge) _canShrink = true;
  }

  final _buttonHeight = ValueNotifier(0.0);

  /// How far the button is from the edges, and a list from the button.
  static const _space = 16.0;

  @override
  void dispose() {
    _buttonHeight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledScaffold(:appBar, :footer, :floatingButton) = widget;
    final base = BaseLook.of(context);
    final behind = Behind.of(context);
    final look = switch (behind) {
      Behind.surface => lookOf(
        context,
        base: base,
        plain: Style(
          textStyle: TextStyle(color: base.ink),
          motion: base.slowMotion,
        ),
        part: (theme) => null,
        own: widget.style,
      ),
      _ => pageLookOf(
        context,
        own: widget.style,
        isPainted: behind == Behind.page,
      ),
    };
    final ground = base.inside(look).page;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final padding = MediaQuery.paddingOf(context);

    /// Something that can come and go. It gets the same limits as all of this.
    Widget changing(String name, Widget? child, {Key? key}) => ComeAndGo(
      key: key,
      builder: (context, children) => children.isEmpty
          // An empty stack would be as large as possible.
          ? const SizedBox.shrink()
          : Stack(fit: StackFit.passthrough, children: children),
      children: [
        if (child != null) KeyedSubtree(key: PartKey(name), child: child),
      ],
    );

    final bar = changing('bar', appBar, key: _bar);
    final body = _BodySpace(
      hasBar: appBar != null,
      hasFooter: footer != null,
      hasButton: floatingButton != null,
      buttonHeight: _buttonHeight,
      child: KeyedSubtree(key: _body, child: widget.body),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BaseLook.isLight(ground)
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: Part(
        look: look,
        appears: false,
        ground: ground,
        child: OnPage(
          isPage: behind != Behind.surface,
          child: RawStatusBarScrollToTop(
            child: ScrollNotificationObserver(
              child: Padding(
                padding: EdgeInsets.only(bottom: keyboard),
                child: PageLayout(
                  fillsHeight: ModalRoute.of(context) is! PopupRoute,
                  buttonSpace: EdgeInsets.only(
                    left: padding.left + _space,
                    right: padding.right + _space,
                    bottom: _space + (footer == null ? padding.bottom : 0),
                  ),
                  buttonHeight: _buttonHeight,
                  // Its key can't take it out of the layout directly.
                  bar: _canShrink ? null : KeyedSubtree(child: bar),
                  body: MediaQuery.removeViewInsets(
                    context: context,
                    removeBottom: true,
                    child: _canShrink
                        ? ShrinkingBar(
                            bar: bar,
                            motion: base.slowMotion,
                            onSmall: _isLarge ? null : _onSmall,
                            body: body,
                          )
                        : body,
                  ),
                  foot: RawToasterKeepClear(
                    child: KeepToastsAbove(
                      child: changing(
                        'footer',
                        footer == null ? null : PageFoot(child: footer),
                      ),
                    ),
                  ),
                  button: _Button(child: floatingButton),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tells the body of a page how much of it is covered. All of that moves along
/// with what comes and goes.
class _BodySpace extends StatefulWidget {
  const _BodySpace({
    required this.hasBar,
    required this.hasFooter,
    required this.hasButton,
    required this.buttonHeight,
    required this.child,
  });

  final bool hasBar, hasFooter, hasButton;
  final ValueNotifier<double> buttonHeight;
  final Widget child;

  @override
  State<_BodySpace> createState() => _BodySpaceState();
}

class _BodySpaceState extends State<_BodySpace> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.buttonHeight,
    builder: (context, buttonHeight, _) => Gliding(
      places: [
        widget.hasBar ? 1 : 0,
        widget.hasFooter ? 1 : 0,
        widget.hasButton && buttonHeight > 0
            ? buttonHeight + 2 * _StyledScaffoldState._space
            : 0,
      ],
      motion: BaseLook.of(context).slowMotion,
      builder: (context, space) => ListenableBuilder(
        listenable: space,
        builder: (context, child) {
          final [bar, foot, button] = space.values;
          final data = MediaQuery.of(context), padding = data.padding;
          // The system's own bar is below the foot, but also below the button.
          final bottom = padding.bottom * (1 - foot);
          return Padding(
            padding: EdgeInsets.only(
              left: padding.left,
              top: max(0, padding.top * (1 - bar)),
              right: padding.right,
            ),
            child: MediaQuery(
              data: data
                  .removePadding(
                    removeLeft: true,
                    removeTop: true,
                    removeRight: true,
                  )
                  .copyWith(
                    padding: EdgeInsets.only(bottom: max(0, bottom + button)),
                  ),
              child: child!,
            ),
          );
        },
        child: widget.child,
      ),
    ),
  );
}

/// The button in front of a page, which can come and go.
class _Button extends StatefulWidget {
  const _Button({required this.child});

  final Widget? child;

  @override
  State<_Button> createState() => _ButtonState();
}

class _ButtonState extends State<_Button> {
  /// The last one stays until nobody can see it any more.
  late Widget? _shown = widget.child;
  bool _isFirst = true;

  @override
  void didUpdateWidget(_Button oldWidget) {
    super.didUpdateWidget(oldWidget);
    _isFirst = false;
    _shown = widget.child ?? _shown;
  }

  @override
  Widget build(BuildContext context) {
    if (_shown == null) return const SizedBox.shrink();
    return RawToasterKeepClear(
      child: KeepToastsAbove(
        child: MovingBox(
          style: Style(
            motion: motionIn(context, BaseLook.of(context).slowMotion),
            hidden: closedLookIn(context, const Style(opacity: 0, scale: 0.7)),
          ),
          startsHidden: !_isFirst,
          hidden: widget.child == null,
          onEnd: () {
            if (widget.child == null) setState(() => _shown = null);
          },
          child: _shown,
        ),
      ),
    );
  }
}
