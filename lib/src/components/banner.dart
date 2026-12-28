import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_ui/src/tone_icon.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawGlyph, RawWidgetsLocalizations;

/// A message in a page that stays there while it matters.
///
/// ```dart
/// StyledBanner(
///   isShown: isOffline,
///   tone: StyledTone.warning,
///   title: 'You are offline',
///   message: 'Your changes are saved as soon as you are back.',
///   actions: [
///     StyledButton.secondary(onPressed: retry, child: const Text('Retry')),
///   ],
/// )
/// ```
///
/// It makes space for itself when it appears, so nothing around it jumps. With
/// [isShown], it also goes away like that. A screen reader says at once what is
/// in it.
///
/// To say that something is done, use `showStyledToast`.
class StyledBanner extends StatefulWidget {
  /// Creates a message.
  const StyledBanner({
    super.key,
    this.isShown = true,
    this.icon,
    this.tone = StyledTone.neutral,
    this.title,
    this.message,
    this.actions = const [],
    this.onDismissed,
    this.style,
    this.titleStyle,
  }) : assert(title != null || message != null, 'It has to say something.');

  /// Whether the message matters now. Otherwise, it takes no space.
  ///
  /// If somebody has closed it, it stays away until there is a new [title] or
  /// [message], or until this is false and true again.
  final bool isShown;

  /// What is beside the texts, such as an [Icon]. Without this, it is the icon
  /// of the [tone], if there is one for that.
  final Widget? icon;

  /// What the message means. It gives the box its color.
  final StyledTone tone;

  /// What it is about, in a few words.
  final String? title;

  /// More about that.
  final String? message;

  /// What somebody can do about it, such as a `StyledButton`. This is beside
  /// the texts, or below them if there is too little space.
  final List<Widget> actions;

  /// Called after somebody has closed the message with the button for that.
  /// Without this, there is no such button.
  final VoidCallback? onDismissed;

  /// What the box looks like, on top of [StyledThemeData.banner]. Its
  /// [Style.hidden] says how it appears and goes away.
  final Style? style;

  /// What the title looks like, on top of [StyledThemeData.bannerTitle].
  final Style? titleStyle;

  @override
  State<StyledBanner> createState() => _StyledBannerState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('isShown', value: isShown, ifFalse: 'not shown'))
      ..add(EnumProperty('tone', tone, defaultValue: StyledTone.neutral))
      ..add(StringProperty('title', title, defaultValue: null))
      ..add(StringProperty('message', message, defaultValue: null));
  }
}

class _StyledBannerState extends State<StyledBanner> {
  final _area = FocusNode(
    debugLabel: 'StyledBanner',
    canRequestFocus: false,
    skipTraversal: true,
  );

  /// Whether it appears in front of somebody. If everything around it is new,
  /// too, it is just there.
  late bool _appears = _isAddedTo(context);

  /// Whether there is anything to see, and whether somebody has closed it.
  late bool _isThere = widget.isShown;
  bool _isDismissed = false;

  /// What it shows. While it goes away, it stays as it was: an app often has
  /// no message any more as soon as it doesn't matter.
  late StyledBanner _shown = widget;

  static bool _isAddedTo(BuildContext context) {
    var isAdded = false;
    context.visitAncestorElements((element) {
      if (element is! RenderObjectElement ||
          element is SingleChildRenderObjectElement) {
        return true;
      }
      isAdded = switch (element) {
        // A list builds its rows while somebody scrolls. They can't move then.
        Element(
          widget: Flex() || Stack() || Wrap(),
          renderObject: final RenderBox box,
        ) =>
          box.hasSize,
        _ => false,
      };
      return false;
    });
    return isAdded;
  }

  @override
  void initState() {
    super.initState();
    if (_isThere && _appears) _tell();
  }

  @override
  void didUpdateWidget(StyledBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isShown) {
      if (oldWidget.isShown) _leave();
      return;
    }
    final isNew =
        !oldWidget.isShown ||
        (widget.title, widget.message) != (_shown.title, _shown.message);
    _shown = widget;
    if (!isNew) return;
    if (!_isThere) _isThere = _appears = true;
    // Whoever has closed the last message hasn't seen this one yet.
    _isDismissed = false;
    _tell();
  }

  @override
  void dispose() {
    _area.dispose();
    super.dispose();
  }

  void _tell() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    tellOnComputer(context, [?widget.title, ?widget.message].join('\n'));
  });

  /// Whoever uses the keys goes on with what comes next.
  void _leave() {
    if (_area.hasFocus) _area.nextFocus();
    // Whoever wants less motion doesn't have to look at a gap.
    if (!canSlide(context)) _isThere = false;
  }

  void _dismiss() {
    setState(() {
      _isDismissed = true;
      _leave();
    });
    if (!_isThere) widget.onDismissed?.call();
  }

  void _onEnd() {
    if (widget.isShown && !_isDismissed) return;
    setState(() => _isThere = false);
    if (_isDismissed) widget.onDismissed?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isThere) return const SizedBox.shrink();
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.all(16),
        // It isn't translucent. Otherwise, its shadows could be seen through it.
        color: BaseLook.blend(
          _shown.tone == StyledTone.neutral
              ? base.tint(0.07)
              : base.toneColor(_shown.tone).withValues(alpha: 0.12),
          base.page,
        ),
        shape: base.corners(1.25),
        motion: base.slowMotion,
      ),
      part: (theme) => theme.banner,
      own: _shown.style,
    );
    final inside = base.inside(look);
    final (padding, textPadding) = _spaceIn(context, look);
    final style = ComeAndGo.styleIn(context, motion: look.motion);
    return MovingBox(
      style: style.copyWith(hidden: style.hidden!.merge(look.hidden)),
      startsHidden: _appears,
      hidden: !widget.isShown || _isDismissed,
      onEnd: _onEnd,
      child: Place(
        look: look,
        usualWidth: 480,
        child: Part(
          look: lookInside(look, isWide: true).merge(Style(padding: padding)),
          appears: false,
          ground: inside.page,
          child: IconsLikeText(
            child: Focus(
              focusNode: _area,
              includeSemantics: false,
              child: _content(context, look, inside, textPadding),
            ),
          ),
        ),
      ),
    );
  }

  /// All of it beside each other. The icon and the cross are in line with the
  /// first of the texts.
  Widget _content(
    BuildContext context,
    Style look,
    BaseLook inside,
    EdgeInsets textPadding,
  ) {
    final StyledBanner(:tone, :title, :message, :actions, :onDismissed) =
        _shown;
    final titleLook = lookOf(
      context,
      base: inside,
      plain: Style(
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        motion: inside.motion,
      ),
      kind: (theme) => theme.titles,
      part: (theme) => theme.bannerTitle,
      own: _shown.titleStyle,
    );
    final fontSize =
        (title == null ? null : titleLook.textStyle?.fontSize) ??
        look.textStyle?.fontSize ??
        lettersOf(context).fontSize ??
        14;
    Widget changing(Object? value, Widget child) => Changing(
      value: value,
      alignment: AlignmentDirectional.topStart,
      motion: look.motion,
      child: child,
    );

    final texts = MovingBox(
      style: Style(padding: textPadding, motion: look.motion),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: ComeAndGo(
          motion: look.motion,
          children: [
            if (title != null)
              Part(
                key: const PartKey('title'),
                look: titleLook,
                child: changing(title, Text(title)),
              ),
            if (message != null)
              Padding(
                key: const PartKey('message'),
                padding: EdgeInsets.only(top: title == null ? 0 : 2),
                child: changing(message, Text(message)),
              ),
          ],
        ),
      ),
    );
    final buttons = ComeAndGo(
      crossAxisAlignment: CrossAxisAlignment.start,
      motion: look.motion,
      children: [
        if (actions.isNotEmpty)
          Wrap(
            key: const PartKey('actions'),
            spacing: 8,
            runSpacing: 8,
            children: actions,
          ),
      ],
    );
    return ComeAndGo(
      direction: Axis.horizontal,
      motion: look.motion,
      builder: (context, children) => Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (final child in children)
            child.key == const PartKey('texts')
                ? Expanded(key: child.key, child: child)
                : child,
        ],
      ),
      children: [
        if (_shown.icon ?? ToneIcon.of(tone) case final icon?)
          InLine(
            key: const PartKey('icon'),
            fontSize: fontSize,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: IconTheme.merge(
                data: IconThemeData(
                  color: inside.readable(inside.toneColor(tone), contrast: 3),
                ),
                child: changing(icon is Icon ? icon.icon : tone, icon),
              ),
            ),
          ),
        Beside(
          key: const PartKey('texts'),
          isAtEnd: false,
          spaceBelow: _spaceAround,
          texts: texts,
          button: buttons,
        ),
        if (onDismissed != null)
          InLine(
            key: const PartKey('close'),
            fontSize: fontSize,
            child: InnerButton(
              icon: const StyledGlyph(RawGlyph.close),
              semanticLabel: RawWidgetsLocalizations.of(context)
                  .closeButtonLabel,
              onPressed: _dismiss,
            ),
          ),
      ],
    );
  }

  /// How much of the space above and below the texts a button beside them can
  /// have, too.
  static const _spaceAround = 8.0;

  /// The padding of the box, and the one of the texts in it.
  (EdgeInsets box, EdgeInsets texts) _spaceIn(
    BuildContext context,
    Style look,
  ) {
    final padding = paddingOf(context, look);
    var texts = EdgeInsets.only(
      top: min(_spaceAround, padding.top),
      bottom: min(_spaceAround, padding.bottom),
    );
    var box = padding - texts;
    if (_shown.onDismissed != null) {
      // The cross in the button is as far from the edge as the texts. The first
      // line is in the middle of the button.
      final target = BaseLook.of(context).target;
      final isMirrored = Directionality.of(context) == TextDirection.rtl;
      final side = max(0.0, (isMirrored ? box.left : box.right) - 11);
      box = isMirrored ? box.copyWith(left: side) : box.copyWith(right: side);
      texts = EdgeInsets.symmetric(vertical: (target - 16) / 2);
    }
    return (box, texts);
  }
}
