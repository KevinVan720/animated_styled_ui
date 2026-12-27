import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/icon_button.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/scrolled_under.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/title_row.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawGlyph, RawRoutePresentation;

/// The bar at the top of a page, with its name and with what somebody can do
/// there.
///
/// ```dart
/// StyledScaffold(
///   appBar: StyledAppBar(
///     title: 'Notes',
///     actions: [
///       StyledIconButton(
///         onPressed: addNote,
///         semanticLabel: 'New note',
///         icon: const Icon(addIcon),
///       ),
///     ],
///   ),
///   body: const NoteList(),
/// )
/// ```
///
/// On a page that somebody came to from another one, it has a back button. In
/// a sheet, and in a dialog that takes the whole screen, that is a button to
/// close it.
///
/// As soon as something has scrolled below it, there is a line between both.
/// This also works in the `Scaffold` of Material.
class StyledAppBar extends StatelessWidget {
  /// Creates a bar.
  const StyledAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.isLarge = false,
    this.style,
    this.titleStyle,
  });

  /// The name of the page.
  final String? title;

  /// Something short about the page, below its [title].
  final String? subtitle;

  /// What is before the [title], in place of the back button.
  final Widget? leading;

  /// What somebody can do on this page, such as some [StyledIconButton]s.
  ///
  /// If one of them can go away, it needs a key.
  final List<Widget> actions;

  /// Whether the [title] is large, and below the other things in the bar.
  ///
  /// In a `StyledScaffold`, it gets small while the page scrolls.
  final bool isLarge;

  /// What the bar looks like, on top of [StyledThemeData.appBar]. While
  /// something has scrolled below it, it is in the state
  /// [WidgetState.scrolledUnder].
  final Style? style;

  /// What the [title] looks like, on top of [StyledThemeData.appBarTitle].
  ///
  /// Its [Style.selfAlignment] can put it in the middle of the bar.
  final Style? titleStyle;

  @override
  Widget build(BuildContext context) => ScrolledUnder(
    builder: (context, isUnder) =>
        _Bar(this, states: {if (isUnder) WidgetState.scrolledUnder}),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title, defaultValue: null))
      ..add(StringProperty('subtitle', subtitle, defaultValue: null))
      ..add(FlagProperty('isLarge', value: isLarge, ifTrue: 'large'));
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.bar, {required this.states});

  final StyledAppBar bar;
  final Set<WidgetState> states;

  @override
  Widget build(BuildContext context) {
    final StyledAppBar(:title, :subtitle, :actions, :isLarge) = bar;
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      // An app chooses the padding of a page, and the title is always above
      // that. So only the height can change.
      followsDensity: false,
      plain: Style(
        minHeight: base.density.height(56, least: base.target),
        padding: const EdgeInsets.all(8),
        shape: Border(bottom: BorderSide(color: base.tint(0))),
        motion: base.motion,
        scrolledUnder: Style(
          shape: Border(bottom: BorderSide(color: base.tint(0.12))),
        ),
      ),
      part: (theme) => theme.appBar,
      own: bar.style,
      states: states,
    );
    final inside = base.inside(look);
    final titleLook = lookOf(
      context,
      base: inside,
      plain: Style(
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        motion: base.motion,
      ),
      kind: (theme) => theme.titles,
      part: (theme) => theme.appBarTitle,
      own: bar.titleStyle,
      states: states,
    );
    final alignment =
        titleLook.selfAlignment ?? AlignmentDirectional.centerStart;
    final leading = bar.leading ?? _exitOf(context);

    /// One line of text that can change.
    Widget line(String? text) => Changing(
      value: text,
      alignment: alignment,
      motion: base.slowMotion,
      child: text == null
          ? const SizedBox.shrink()
          : Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    // The space for the notch of a phone is in the bar, unless that floats.
    final margin = look.margin?.resolve(Directionality.of(context));
    final isFloating = margin != null && margin != EdgeInsets.zero;
    final height = look.height ?? look.minHeight ?? 0;
    final row = Gliding(
      // This is what the space around it leaves, and that moves, too.
      places: [height - paddingOf(context, look).vertical],
      motion: look.motion,
      builder: (context, height) => Gliding(
        places: [isLarge ? 1 : 0],
        motion: base.slowMotion,
        builder: (context, large) => ListenableBuilder(
          listenable: Listenable.merge([height, large]),
          builder: (context, _) => ComeAndGo(
            direction: Axis.horizontal,
            builder: (context, actions) => TitleRow(
              height: height.values.first,
              alignment: alignment,
              largeFraction: max(0, large.values.first),
              titleScale: _largeScale(context, 28 / 17),
              subtitleScale: _largeScale(context, 15 / 13),
              leading: ComeAndGo(
                direction: Axis.horizontal,
                children: [
                  if (leading != null)
                    KeyedSubtree(key: const PartKey('leading'), child: leading),
                ],
              ),
              title: Semantics(
                container: title != null,
                header: title != null,
                headingLevel: title != null ? usualHeadingLevel : null,
                namesRoute: title != null && !_isApple ? true : null,
                label: title,
                excludeSemantics: true,
                child: Part(look: _placeless(titleLook), child: line(title)),
              ),
              subtitle: Semantics(
                container: subtitle != null,
                label: subtitle,
                excludeSemantics: true,
                child: Part(
                  look: lookOf(
                    context,
                    base: inside,
                    plain: Style(
                      textStyle: TextStyle(
                        fontSize: look.textStyle?.fontSize ?? 13,
                        color: inside.tint(0.7),
                      ),
                      motion: base.motion,
                    ),
                    part: (theme) => null,
                  ),
                  child: line(subtitle),
                ),
              ),
              actions: actions,
            ),
            children: [
              for (final (index, action) in actions.indexed)
                Padding(
                  key: PartKey(action.key ?? index),
                  padding: const EdgeInsetsDirectional.only(start: 4),
                  child: action,
                ),
            ],
          ),
        ),
      ),
    );

    Widget safe(Widget child) => SafeArea(bottom: false, child: child);
    final box = Place(
      look: look,
      child: Part(
        // The row in it has its height, and gets lower by itself.
        look: lookInside(look, hasHeight: false),
        states: states,
        ground: inside.page,
        child: isFloating ? row : safe(row),
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: BaseLook.isLight(inside.page)
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: isFloating ? safe(box) : box,
      ),
    );
  }

  static bool get _isApple =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  /// The title has its place in the whole bar, and not only in its own box.
  static Style _placeless(Style look) =>
      lookInside(look).merge(Style(margin: look.margin));

  /// The button that goes back to the page before this one.
  static Widget? _exitOf(BuildContext context) {
    final place = RawRoutePresentation.of(context);
    final label = place.dismissLabel(context);
    if (label == null) return null;
    return StyledIconButton(
      semanticLabel: label,
      onPressed: () => Navigator.maybePop(context),
      icon: StyledGlyph(
        place == RawRoutePresentation.sheet ? RawGlyph.close : RawGlyph.back,
      ),
    );
  }

  /// How much larger a text is in a large bar. If somebody has large letters
  /// anyway, they don't have to get that much larger.
  static double _largeScale(BuildContext context, double scale) {
    final letters = MediaQuery.textScalerOf(context).scale(14) / 14;
    return max(1, scale * min(1, 1.3 / letters));
  }
}
