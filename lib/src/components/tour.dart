import 'dart:async';

import 'package:animated_styled_ui/src/above.dart';
import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/icon_button.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/spotlight.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One step of a [StyledTour].
@immutable
class StyledTourStep with Diagnosticable {
  /// Creates a step.
  const StyledTourStep({
    this.target,
    required this.title,
    this.message,
    this.placement = const RawPopoverPlacement(
      align: RawPopoverAlign.center,
      gap: 8,
      margin: 16,
    ),
    this.shape,
  });

  /// The key of the widget that this is about. Without one, the card is in the
  /// middle of the page, for example with a last word.
  final GlobalKey? target;

  /// What the [target] is.
  final String title;

  /// What somebody can do with it.
  final String? message;

  /// Where the card is: below the [target], unless there is too little space.
  final RawPopoverPlacement placement;

  /// The shape of the hole around the [target]. Without this, it is the shape
  /// of the target itself, or a box with round corners if that has none.
  final ShapeBorder? shape;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(StringProperty('message', message, defaultValue: null))
      ..add(DiagnosticsProperty('target', target, defaultValue: null));
  }
}

/// Shows somebody a page, one thing after the other.
///
/// ```dart
/// StyledTour(
///   steps: [
///     StyledTourStep(
///       target: searchKey,
///       title: 'Search',
///       message: 'Find any note by its words.',
///     ),
///     const StyledTourStep(
///       title: 'All set',
///       message: 'You can see this again in the settings.',
///     ),
///   ],
///   step: step,
///   onStepChanged: (step) => setState(() => this.step = step),
///   child: const NotesPage(),
/// )
/// ```
///
/// The page gets darker around the [StyledTourStep.target], and a card beside
/// that says what it is for. For the next step, both move to the next target.
/// If that is in a list, the list scrolls to it, but it has to be built
/// already.
///
/// Nobody can use the page until this is over. The escape key, the back button
/// of a phone, and the cross in the card end it before the last step.
///
/// It covers the whole window, also if it is only around a part of a page. It
/// needs the navigator of the app around it.
class StyledTour extends StatefulWidget {
  /// Creates a tour of its [child].
  const StyledTour({
    super.key,
    required this.steps,
    required this.step,
    required this.onStepChanged,
    this.style,
    this.titleStyle,
    this.barrierColor = const Color(0x66000000),
    required this.child,
  });

  /// What there is to show, in this order.
  final List<StyledTourStep> steps;

  /// Which one of the [steps] somebody sees now. Without one, there is only the
  /// page.
  final int? step;

  /// Called with another step, or with null at the end.
  final ValueChanged<int?> onStepChanged;

  /// What the card looks like, on top of [StyledThemeData.tour]. Its
  /// [Style.motion] says how everything moves to the next target.
  final Style? style;

  /// What its title looks like, on top of [StyledThemeData.tourTitle].
  final Style? titleStyle;

  /// The color in front of the page.
  final Color barrierColor;

  /// The page.
  final Widget child;

  @override
  State<StyledTour> createState() => _StyledTourState();
}

class _StyledTourState extends State<StyledTour>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController.unbounded(vsync: this);
  final _scroll = ScrollController(debugLabel: 'StyledTour');

  /// The step that there is to see. While the tour goes away, it is still the
  /// last one, also if the app has no [_steps] any more.
  int? _shown;
  List<StyledTourStep> _steps = const [];
  bool _isClosing = false;

  /// Whether there was another step before, since the card is there.
  bool _hasMoved = false;

  /// The styles of the page, and the look of the card.
  late PageStyles _page;
  late Style _look;

  int? get _step => switch (widget.step) {
    final step? when step >= 0 && step < widget.steps.length => step,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void didUpdateWidget(StyledTour oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  @override
  void dispose() {
    _open.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _update() {
    switch ((_step, _shown)) {
      case (null, null):
        break;
      case (_?, null):
        // The page has to be there before.
        WidgetsBinding.instance.addPostFrameCallback((_) => _start());
      case (null, _?):
        if (_isClosing) return;
        _isClosing = true;
        _move(0, _look.hidden?.motion).whenComplete(_end).ignore();
      case (final step?, final last?):
        if (step != last) _hasMoved = true;
        _shown = step;
        _steps = widget.steps;
        if (_isClosing) _move(1);
        _isClosing = false;
    }
  }

  TickerFuture _move(double to, [StyleMotion? motion]) =>
      rawMotionOf(motion ?? _look.motion)
          .drive(_open, to, mode: RawMotionScope.of(context));

  void _start() {
    final step = _step;
    if (!mounted || step == null || _shown != null) return;
    _page = PageStyles.of(context, to: context);
    _look = _lookIn(pageOf(context));
    setState(() {
      _shown = step;
      _steps = widget.steps;
      _hasMoved = false;
    });
    _move(1);
  }

  void _end() {
    if (!mounted || !_isClosing) return;
    setState(() {
      _shown = null;
      _isClosing = false;
    });
  }

  /// While the tour goes away, its buttons are still there for a moment.
  void _go(int? step) {
    if (_step != null) widget.onStepChanged(step);
  }

  Style _lookIn(BuildContext context) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: plainSurface(base).merge(
        Style(
          maxWidth: 320,
          padding: const EdgeInsets.all(16),
          motion: base.slowMotion,
          hidden: const Style(opacity: 0, scale: 0.96),
        ),
      ),
      kind: (theme) => theme.popups,
      part: (theme) => theme.tour,
      own: widget.style,
    );
  }

  @override
  Widget build(BuildContext context) => RawTour(
    step: _shown,
    steps: [
      for (final step in _steps)
        // It only knows its name. The card finds its place by itself, so that
        // it can move there from anywhere.
        RawTourStep(
          semanticLabel: step.title,
          placement: const RawPopoverPlacement(
            margin: 0,
            maxWidth: double.infinity,
          ),
        ),
    ],
    onStepChanged: _go,
    barrierBuilder: (context, hole, radius) => const SizedBox.shrink(),
    cardBuilder: (context, tour) => LikePage(
      styles: _page,
      child: Builder(builder: (context) => _buildCard(context, tour)),
    ),
    child: PopScope<Object?>(
      canPop: _step == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(null);
      },
      child: widget.child,
    ),
  );

  Widget _buildCard(BuildContext context, RawTourDetails tour) {
    final StyledTourStep(:target, :title, :message, :placement, :shape) =
        _steps[tour.step];
    final look = _look = _lookIn(context);
    final motion = look.motion;
    final words = RawWidgetsLocalizations.of(context);
    final direction = Directionality.of(context);
    final media = MediaQuery.of(context);
    // RawTour announces every step, but not on Android. There, a screen reader
    // reads what changes in the card.
    final isLive = _hasMoved && !media.supportsAnnounce;
    return Spotlight(
      step: (tour.step, target),
      target: target,
      shape: shape,
      placement: placement,
      alignment: (look.selfAlignment ?? Alignment.center).resolve(direction),
      margin:
          media.padding +
          media.viewInsets +
          (look.margin?.resolve(direction) ?? EdgeInsets.all(placement.margin)),
      color: widget.barrierColor,
      open: _open,
      motion: motion,
      child: MediaQuery(
        data: media.removePadding(
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
        ),
        // The keys scroll the message, and not the page.
        child: PrimaryScrollController(
          controller: _scroll,
          child: Surface(
            look: lookInside(look),
            open: _open,
            isScrollable: false,
            isPrimary: true,
            title: _Title(
              title,
              isLive: isLive,
              style: widget.titleStyle,
              motion: motion,
            ),
            closeButton: StyledIconButton(
              onPressed: tour.skip,
              semanticLabel: words.tourSkipButtonLabel,
              icon: const StyledGlyph(RawGlyph.close),
            ),
            child: Above(
              // The space below it goes away with it.
              texts: Semantics(
                liveRegion: isLive,
                child: _Fading(message, spaceBelow: 12, motion: motion),
              ),
              buttons: _Buttons(tour, isLive: isLive, motion: motion),
            ),
          ),
        ),
      ),
    );
  }
}

/// A text that fades to the one of the next step.
class _Fading extends StatelessWidget {
  const _Fading(this.text, {this.spaceBelow = 0, required this.motion});

  final String? text;
  final double spaceBelow;
  final StyleMotion? motion;

  @override
  Widget build(BuildContext context) => Changing(
    value: text,
    alignment: AlignmentDirectional.topStart,
    motion: motion,
    child: SizedBox(
      width: double.infinity,
      child: switch (text) {
        final text? => Padding(
          padding: EdgeInsets.only(bottom: spaceBelow),
          child: Text(text),
        ),
        null => null,
      },
    ),
  );
}

class _Title extends StatefulWidget {
  const _Title(
    this.title, {
    required this.isLive,
    required this.style,
    required this.motion,
  });

  final String title;

  /// Whether a screen reader says it when it changes.
  final bool isLive;
  final Style? style;
  final StyleMotion? motion;

  @override
  State<_Title> createState() => _TitleState();
}

class _TitleState extends State<_Title> {
  /// Half of a second after the card has come, TalkBack goes to what is first on
  /// the page. If the tour is only around a part of the page, this isn't in the
  /// card. So this takes it there after that.
  Timer? _cursor;

  @override
  void initState() {
    super.initState();
    if (!isOnAndroid) return;
    _cursor = Timer(const Duration(milliseconds: 700), () {
      bringCursorTo(context);
    });
  }

  @override
  void dispose() {
    _cursor?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    headingLevel: usualHeadingLevel,
    liveRegion: widget.isLive,
    onDidGainAccessibilityFocus: _cursor?.cancel,
    child: Part(
      look: lookOf(
        context,
        base: BaseLook.of(context),
        plain: Style(
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          motion: widget.motion,
        ),
        kind: (theme) => theme.titles,
        part: (theme) => theme.tourTitle,
        own: widget.style,
      ),
      child: _Fading(widget.title, motion: widget.motion),
    ),
  );
}

/// How far the tour is, and what comes next.
class _Buttons extends StatefulWidget {
  const _Buttons(this.tour, {required this.isLive, required this.motion});

  final RawTourDetails tour;

  /// Whether a screen reader says the number of the step when it changes.
  final bool isLive;
  final StyleMotion? motion;

  @override
  State<_Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<_Buttons> {
  final _back = FocusNode(), _next = FocusNode();

  @override
  void didUpdateWidget(_Buttons oldWidget) {
    super.didUpdateWidget(oldWidget);
    // There is no way back any more, so that button goes away.
    if (widget.tour.isFirst && _back.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _next.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _back.dispose();
    _next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _Buttons(:tour, :isLive, :motion) = widget;
    final words = RawWidgetsLocalizations.of(context);
    return Beside(
      texts: tour.count == 1
          ? const SizedBox.shrink()
          : Changing(
              value: tour.stepLabel,
              order: tour.step,
              alignment: AlignmentDirectional.centerStart,
              motion: motion,
              child: Semantics(
                liveRegion: isLive,
                child: Text(
                  tour.stepLabel,
                  style: TextStyle(
                    color: BaseLook.of(context).paleText,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
      button: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
          MovingBox(
            hidden: tour.isFirst,
            startsHidden: tour.isFirst,
            style: Style(
              motion: motionIn(context, motion ?? const .spring()),
              hidden: const Style(opacity: 0),
            ),
            child: StyledButton.plain(
              focusNode: _back,
              onPressed: tour.back ?? () {},
              child: Text(words.backButtonTooltip),
            ),
          ),
          StyledButton(
            focusNode: _next,
            autofocus: true,
            onPressed: tour.next,
            child: Changing(
              value: tour.isLast,
              motion: motion,
              child: Text(
                tour.isLast ? words.doneButtonLabel : words.tourNextButtonLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
