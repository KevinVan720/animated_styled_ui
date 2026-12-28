import 'dart:math' show max, min;

import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/menu_button.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/steady_button.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One of the pages in a [StyledBreadcrumb].
@immutable
class StyledCrumb with Diagnosticable {
  /// Creates a part of the way to a page.
  const StyledCrumb({required this.label, this.onPressed});

  /// Its name.
  final String label;

  /// Goes back to this page. The last one is the page itself, so it doesn't
  /// need this.
  final VoidCallback? onPressed;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(
        FlagProperty('enabled', value: onPressed != null, ifFalse: 'disabled'),
      );
  }
}

/// Where somebody is, such as in a folder in a folder.
///
/// ```dart
/// StyledBreadcrumb(
///   crumbs: [
///     StyledCrumb(label: 'Files', onPressed: openFiles),
///     StyledCrumb(label: 'Pictures', onPressed: openPictures),
///     const StyledCrumb(label: 'Summer'),
///   ],
/// )
/// ```
///
/// If there is too little space for all of them, those in the middle go into a
/// menu.
class StyledBreadcrumb extends StatelessWidget {
  /// Creates the way to a page.
  const StyledBreadcrumb({
    super.key,
    required this.crumbs,
    this.crumbStyle,
    this.semanticLabel,
  });

  /// The pages on the way, from the first one to the one that is open.
  final List<StyledCrumb> crumbs;

  /// What each of them looks like, on top of [StyledThemeData.crumb]. The page
  /// that is open is in the state [WidgetState.selected].
  final Style? crumbStyle;

  /// What a screen reader calls all of them.
  final String? semanticLabel;

  Style _look(BuildContext context, BaseLook base, Set<WidgetState> states) =>
      lookOf(
        context,
        base: base,
        plain: Style(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          color: base.tint(0),
          shape: base.corners(0.75),
          textStyle: TextStyle(
            color: base.tint(0.7),
            fontWeight: FontWeight.w500,
          ),
          motion: base.motion,
          focused: base.focusRing,
          selected: Style(textStyle: TextStyle(color: base.ink)),
        ),
        part: (theme) => theme.crumb,
        own: crumbStyle,
        states: states,
        answersTo: answersToPress,
      );

  /// How large the arrows are, how much space they have, and how large the dots
  /// are that stand for the menu.
  static const _arrow = 14.0, _between = 18.0, _dots = 18.0;

  /// How much there is to see of the last one at least, before the first one
  /// goes into the menu, too.
  static const _leastLast = 96.0;

  @override
  Widget build(BuildContext context) {
    if (crumbs.isEmpty) return const SizedBox.shrink();
    final base = BaseLook.of(context);
    final look = _look(context, base, const {});
    final open = _look(context, base, const {WidgetState.selected});
    Extent around(Extent content, Style look) =>
        tapExtentOf(context, content, look, target: base.target);

    final last = crumbs.length - 1;
    final extents = [
      for (final (index, crumb) in crumbs.indexed)
        around(
          textExtentOf(context, crumb.label, index == last ? open : look)!,
          index == last ? open : look,
        ),
    ];
    final widths = [for (final extent in extents) extent.size.width];
    final height = extents.map((extent) => extent.size.height).reduce(max);
    final menu = around((
      size: const Size.square(_dots),
      baseline: 0,
    ), look).size.width;

    // Those from the first one up to the second one are in the menu, and this
    // is how wide everything before the last one is.
    (int, int, double) fold(double space) {
      var (from, to) = (1, 1);
      double before() => [
        ...widths.take(from),
        if (to > from) menu,
        ...widths.take(last).skip(to),
      ].fold(0, (sum, width) => sum + width + _between);
      while (to < last && before() + widths.last > space) {
        to++;
      }
      if (last > 0 && before() + min(widths.last, _leastLast) > space) {
        (from, to) = (0, last);
      }
      return (from, to, before());
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: semanticLabel == null ? null : SemanticsRole.navigation,
      label: semanticLabel,
      child: Measurable(
        size: Size(fold(double.infinity).$3 + widths.last, height),
        widthIn: (maxWidth) =>
            min(maxWidth, fold(maxWidth + 0.1).$3 + widths.last),
        baseline: [
          for (final Extent(:size, :baseline) in extents)
            (height - size.height) / 2 + baseline,
        ].reduce(min),
        child: LayoutBuilder(
          builder: (context, limits) {
            final (from, to, before) = fold(limits.maxWidth + 0.1);
            return ComeAndGo(
              // Some devices start an app before they know how large it is.
              // Then nothing comes out of the menu when they do.
              key: PartKey(limits.maxWidth == 0),
              direction: Axis.horizontal,
              // While the window gets smaller, they can be too wide for it.
              builder: (context, children) => UnconstrainedBox(
                constrainedAxis: Axis.vertical,
                alignment: AlignmentDirectional.centerStart,
                clipBehavior: Clip.hardEdge,
                child: Row(mainAxisSize: MainAxisSize.min, children: children),
              ),
              children: [
                for (var index = 0; index <= last; index++) ...[
                  if (index == from && to > from) ...[
                    if (index > 0) _separator(look, 'menu'),
                    _place(
                      const PartKey('menu'),
                      look,
                      _menu(context, base, crumbs.sublist(from, to)),
                    ),
                  ],
                  if (index < from || index >= to) ...[
                    if (index > 0) _separator(look, index),
                    ConstrainedBox(
                      key: PartKey((index, crumbs[index].label)),
                      constraints: BoxConstraints(
                        maxWidth: index == last
                            ? max(0, limits.maxWidth - before)
                            : double.infinity,
                      ),
                      child: _place(
                        null,
                        index == last ? open : look,
                        _crumb(base, crumbs[index], isOpen: index == last),
                      ),
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// Everything around a [button]. It has the same size on its way out, too.
  Widget _place(Key? key, Style look, Widget button) => Place(
    key: key,
    look: look,
    child: Hug(child: RawTapTargetPadding(child: button)),
  );

  Widget _separator(Style look, Object before) => Part(
    key: PartKey(('separator', before)),
    look: Style(
      width: _between,
      textStyle: TextStyle(color: look.textStyle?.color),
      motion: look.motion,
    ),
    child: const Hug(child: StyledGlyph(RawGlyph.chevronEnd, size: _arrow)),
  );

  Widget _crumb(BaseLook base, StyledCrumb crumb, {required bool isOpen}) =>
      SteadyButton(
        role: RawButtonRole.link,
        label: crumb.label,
        isCurrent: isOpen,
        onPressed: isOpen ? null : crumb.onPressed,
        builder: (context, states) => _box(context, base, {
          ...states,
          if (isOpen) WidgetState.selected,
        }, Text(crumb.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
      );

  Widget _menu(BuildContext context, BaseLook base, List<StyledCrumb> crumbs) {
    final label = RawWidgetsLocalizations.of(context).moreButtonTooltip;
    return StyledMenuButton.custom(
      semanticLabel: label,
      // This is only a text among others.
      morphs: false,
      items: [
        for (final StyledCrumb(:label, :onPressed) in crumbs)
          StyledMenuItem(label: label, onPressed: onPressed),
      ],
      buttonBuilder: (context, toggle, isOpen) => RawButton(
        semanticLabel: label,
        expanded: isOpen,
        onPressed: toggle,
        builder: (context, states, _) => _box(
          context,
          base,
          {...states, if (isOpen) WidgetState.hovered},
          SaysIfOpen(
            isOpen,
            toggle: toggle,
            child: const StyledGlyph(RawGlyph.more, size: _dots),
          ),
        ),
      ),
    );
  }

  Widget _box(
    BuildContext context,
    BaseLook base,
    Set<WidgetState> states,
    Widget child,
  ) => Part(
    look: lookInside(_look(context, base, states)),
    states: states,
    child: Hug(child: child),
  );
}
