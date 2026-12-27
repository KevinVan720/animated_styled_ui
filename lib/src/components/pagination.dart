import 'dart:math' show min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/lane.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/measurable.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/steady_button.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// The numbers of the pages of a long list, between two arrows.
///
/// ```dart
/// StyledPagination(
///   page: page,
///   pageCount: (results.length / 20).ceil(),
///   onPageChanged: (page) => setState(() => this.page = page),
/// )
/// ```
///
/// If there are many pages, there are only the first one, the last one, and
/// those around the current one. The less space there is, the fewer they are.
/// In the end, there is only something like "3 of 12".
class StyledPagination extends StatelessWidget {
  /// Creates the numbers of some pages.
  const StyledPagination({
    super.key,
    required this.page,
    required this.pageCount,
    required this.onPageChanged,
    this.buttonStyle,
    this.semanticLabel,
  }) : assert(
         page >= 0 && (page < pageCount || page == 0),
         'The first page is 0, and the last one is pageCount - 1.',
       );

  /// The current page. The first one is 0.
  final int page;

  /// How many pages there are.
  final int pageCount;

  /// Called with the page that somebody wants to see. Without this, nobody can
  /// use the buttons.
  final ValueChanged<int>? onPageChanged;

  /// What each button looks like, on top of [StyledThemeData.pageButton].
  ///
  /// That of the current page is in the state [WidgetState.selected]. Its box
  /// moves there from the page before. How it does that is the [Style.motion]
  /// of this state.
  final Style? buttonStyle;

  /// What a screen reader calls all of them, for example "Results".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    final looks = _looks(context);
    final (size: cell, :baseline) = looks.cell;
    final all = min(pageCount, 7) + 2, some = min(pageCount, 5) + 2;
    return Measurable(
      size: Size(cell.width * all, cell.height),
      baseline: baseline,
      widthIn: (maxWidth) => [
        cell.width * all,
        cell.width * some,
        2 * (cell.width + _gap) +
            textExtentOf(context, _position(words), const Style())!.size.width,
      ].firstWhere((width) => width <= maxWidth + 0.1, orElse: () => maxWidth),
      child: LayoutBuilder(
        builder: (context, limits) {
          bool fits(int count) => cell.width * count <= limits.maxWidth + 0.1;
          return RawPagination(
            page: page,
            count: pageCount,
            onChanged: onPageChanged,
            window: RawPageWindow(siblings: fits(all) ? 1 : 0),
            semanticLabel: semanticLabel,
            // Its gaps would be new ones whenever they get larger or smaller.
            itemBuilder: (context, details) => details.item.isGap
                ? const SizedBox()
                : looks.button(
                    details.states,
                    Text(words.formatDecimal(details.item.first + 1)),
                  ),
            layoutBuilder: (context, parts) => fits(some)
                ? _numbers(looks, words, parts)
                : _short(looks, words),
          );
        },
      ),
    );
  }

  /// The space around the text if there is no space for numbers.
  static const _gap = 8.0;

  /// Which one of all pages it is.
  String _position(RawWidgetsLocalizations words) =>
      words.positionLabel(page + 1, pageCount);

  /// All buttons are as wide as the largest number needs. So the arrows stay
  /// where they are while somebody taps one of them again and again.
  _Looks _looks(BuildContext context) {
    final largest = RawWidgetsLocalizations.of(context)
        .formatDecimal(int.parse('8' * '$pageCount'.length));
    _Looks at(double minWidth) => _Looks(
      context,
      own: buttonStyle,
      isEnabled: onPageChanged != null,
      minWidth: minWidth,
      largest: largest,
    );
    final looks = at(36);
    final width = looks.extentOf(largest).size.width + 8;
    return width <= 36 ? looks : at(width);
  }

  /// The numbers, with the box of the current one behind them.
  Widget _numbers(
    _Looks looks,
    RawWidgetsLocalizations words,
    RawPaginationParts parts,
  ) {
    final motion = looks.current.motion;
    return Hug(
      child: Gliding(
        places: [page.toDouble()],
        motion: motion,
        builder: (context, place) => ComeAndGo(
          direction: Axis.horizontal,
          motion: motion,
          builder: (context, children) => Lane(
            place: place,
            indicator: looks.box(words.formatDecimal(page + 1)),
            children: children,
          ),
          children: [
            _arrow(looks, words, isNext: false),
            for (final (index, item) in parts.places.indexed)
              if (item.isGap)
                looks.place(
                  PartKey(item.first < page ? 'before' : 'after'),
                  looks.gap(),
                )
              else
                looks.place(PartKey(item.first), parts.items[index]),
            _arrow(looks, words, isNext: true),
          ],
        ),
      ),
    );
  }

  /// Which one of all pages it is, between the arrows.
  Widget _short(_Looks looks, RawWidgetsLocalizations words) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _arrow(looks, words, isNext: false),
      Flexible(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _gap),
          child: Changing(
            value: page,
            order: page,
            motion: looks.current.motion,
            child: Text(_position(words), textAlign: TextAlign.center),
          ),
        ),
      ),
      _arrow(looks, words, isNext: true),
    ],
  );

  /// The arrow to the page after this one, or before it. On the last page, it
  /// keeps the focus. The one of ui_core doesn't do that.
  Widget _arrow(
    _Looks looks,
    RawWidgetsLocalizations words, {
    required bool isNext,
  }) {
    final target = isNext ? page + 1 : page - 1;
    return looks.place(
      PartKey(isNext ? 'next' : 'previous'),
      SteadyButton.always(
        label: isNext ? words.nextPageTooltip : words.previousPageTooltip,
        onPressed: onPageChanged == null || target < 0 || target >= pageCount
            ? null
            : () => onPageChanged!(target),
        builder: (context, states) => looks.button(
          states,
          StyledGlyph(isNext ? RawGlyph.chevronEnd : RawGlyph.chevronStart),
        ),
      ),
    );
  }
}

/// What the buttons look like.
class _Looks {
  _Looks(
    this.context, {
    required this.own,
    required bool isEnabled,
    required this.minWidth,
    required this.largest,
  }) : base = BaseLook.of(context),
       _currentStates = {
         WidgetState.selected,
         if (!isEnabled) WidgetState.disabled,
       };

  final BuildContext context;
  final BaseLook base;
  final Style? own;

  /// How wide a button is without any style.
  final double minWidth;

  /// The number that needs the most space.
  final String largest;

  /// The states of the current page, as long as nobody touches it.
  final Set<WidgetState> _currentStates;

  /// The look of the current page, and that of any other one.
  late final current = _of(_currentStates), other = _of(const {});

  Style _of(Set<WidgetState> states) => lookOf(
    context,
    base: base,
    plain: Style(
      minWidth: minWidth,
      minHeight: 36,
      padding: const EdgeInsets.all(4),
      color: base.tint(0),
      shape: base.corners(),
      textStyle: const TextStyle(fontWeight: FontWeight.w500),
      textAlign: TextAlign.center,
      motion: base.motion,
      focused: base.focusRing,
      selected: Style(
        color: base.accent,
        textStyle: TextStyle(color: base.onAccent),
        motion: base.slowMotion,
      ),
      disabled: BaseLook.disabled,
    ),
    part: (theme) => theme.pageButton,
    own: own,
    states: states,
    answersTo: answersToPress,
  );

  /// How much space there has to be for a [number].
  Extent extentOf(String number) => textExtentOf(context, number, current)!;

  /// How much space a button takes, with all that is around it.
  late final Extent cell = tapExtentOf(
    context,
    extentOf(largest),
    other,
    target: base.target,
  );

  /// The inside of a button.
  Widget button(Set<WidgetState> states, Widget child) {
    final look = _of(states);
    return Part(
      look: states.contains(WidgetState.selected)
          ? _withoutBox(look, box: current)
          : lookInside(look),
      states: states,
      child: Hug(child: IconsLikeText(child: child)),
    );
  }

  /// What stands for the pages in between.
  Widget gap() {
    final states = _currentStates.difference({WidgetState.selected});
    return ExcludeSemantics(
      child: Part(
        look: _withoutBox(_of(states)),
        states: states,
        child: const Hug(
          child: IconsLikeText(child: StyledGlyph(RawGlyph.more)),
        ),
      ),
    );
  }

  /// What is behind the [number] of the current page.
  Widget box(String number) => Place(
    look: current,
    child: Hug(
      child: Part(
        look: lookInside(current)
            .merge(const Style(textStyle: TextStyle(color: Color(0x00000000)))),
        states: _currentStates,
        // It grows along with the texts of the buttons.
        child: Builder(
          builder: (context) => SizedBox.fromSize(
            size: textExtentOf(context, number, const Style())!.size,
          ),
        ),
      ),
    ),
  );

  /// Everything around a [button]. It has the same size on its way out, too.
  Widget place(Key? key, Widget button) => Place(
    key: key,
    look: other,
    child: Hug(child: RawTapTargetPadding(child: button)),
  );

  /// What is left of a [look] without what is behind the text. If that is
  /// different from the [box] that is there already, it stays.
  static Style _withoutBox(Style look, {Style? box}) {
    T? own<T>(T? Function(Style look) of) =>
        box == null || of(look) == of(box) ? null : of(look);
    return Style(
      width: look.width,
      height: look.height,
      minWidth: look.minWidth,
      maxWidth: look.maxWidth,
      minHeight: look.minHeight,
      maxHeight: look.maxHeight,
      padding: look.padding,
      childAlignment: look.childAlignment,
      color: own((look) => look.color),
      gradient: own((look) => look.gradient),
      image: own((look) => look.image),
      overlayColor: look.overlayColor,
      shape: look.shape,
      side: own((look) => look.side),
      shadows: own((look) => look.shadows),
      insetShadows: own((look) => look.insetShadows),
      outline: look.outline,
      clipBehavior: look.clipBehavior,
      opacity: look.opacity,
      offset: look.offset,
      offsetFraction: look.offsetFraction,
      scale: look.scale,
      turns: look.turns,
      transformAlignment: look.transformAlignment,
      textStyle: look.textStyle,
      textAlign: look.textAlign,
      mouseCursor: look.mouseCursor,
      motion: look.motion,
    );
  }
}
