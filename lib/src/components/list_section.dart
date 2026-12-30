import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/card.dart';
import 'package:animated_styled_ui/src/components/section_header.dart';
import 'package:animated_styled_ui/src/corners.dart';
import 'package:animated_styled_ui/src/lazy_container.dart';
import 'package:animated_styled_ui/src/line.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_rows.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Some rows in a box, such as the settings for one thing.
///
/// ```dart
/// StyledListSection(
///   headerText: 'Network',
///   footerText: 'Known networks are joined on their own.',
///   children: [
///     StyledListTile(
///       title: const Text('Wi-Fi'),
///       trailing: StyledSwitch(value: hasWifi, onChanged: setWifi),
///     ),
///     StyledListTile(
///       title: const Text('Bluetooth'),
///       showArrow: true,
///       onPressed: openBluetooth,
///     ),
///   ],
/// )
/// ```
///
/// If rows can come and go, give each of them a [Widget.key]. Then a new one
/// opens, and one that is gone closes where it was.
///
/// All rows are built at once. For a list with hundreds of them, use a
/// [ListView] with a `StyledListTile` for each.
class StyledListSection extends StatelessWidget {
  /// Creates a box with rows.
  const StyledListSection({
    super.key,
    this.headerText,
    this.footerText,
    this.style,
    this.headerStyle,
    this.footerStyle,
    this.separatorStyle,
    required this.children,
  });

  /// What the rows are about. It is above the box, and a screen reader can jump
  /// to it. For one with a button, use a [StyledSectionHeader] instead.
  final String? headerText;

  /// What else there is to say about them. It is below the box.
  final String? footerText;

  /// What the box around the rows looks like, on top of
  /// [StyledThemeData.listSection].
  ///
  /// The rows reach its edges and have its corners. With a [Style.padding],
  /// they have their own.
  final Style? style;

  /// What the [headerText] looks like, on top of
  /// [StyledThemeData.sectionHeader].
  final Style? headerStyle;

  /// What the [footerText] looks like, on top of
  /// [StyledThemeData.sectionFooter].
  final Style? footerStyle;

  /// What the lines between the rows look like, on top of
  /// [StyledThemeData.separator].
  final Style? separatorStyle;

  /// The rows, usually some `StyledListTile`s.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: plainCard(base).merge(
        Style(
          width: double.infinity,
          padding: EdgeInsets.zero,
          shape: base.cornersAroundRows,
          clipBehavior: Clip.antiAlias,
        ),
      ),
      kind: (theme) => theme.boxes,
      part: (theme) => theme.listSection,
      own: style,
    );
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: ComeAndGo(
        children: [
          if (headerText case final text?)
            Part(
              key: const PartKey('header'),
              look: lookOf(
                context,
                base: base,
                plain: plainSectionHeader(base).merge(
                  const Style(padding: EdgeInsets.fromLTRB(12, 0, 12, 8)),
                ),
                kind: (theme) => theme.titles,
                part: (theme) => theme.sectionHeader,
                own: headerStyle,
              ),
              child: Semantics(
                header: true,
                headingLevel: usualHeadingLevel,
                child: ChangingText(text),
              ),
            ),
          Part(
            key: const PartKey('rows'),
            look: lookInside(look, isWide: true),
            ground: base.inside(look).page,
            child: MovingRows(
              motion: base.slowMotion,
              // While one of them moves in front of another, nobody should see
              // both. But only a plain color is the same everywhere.
              ground: switch (look) {
                Style(:final color?, gradient: null, image: null, painter: null)
                    when color.a == 1 =>
                  color,
                _ => null,
              },
              children: [
                for (final (index, child) in children.indexed)
                  _Row(
                    key: PartKey(child.key ?? index),
                    isFirst: index == 0,
                    separatorStyle: separatorStyle,
                    child: SectionItem(
                      look: _rowLook(
                        context,
                        look,
                        isFirst: index == 0,
                        isLast: index == children.length - 1,
                      ),
                      child: child,
                    ),
                  ),
              ],
            ),
          ),
          if (footerText case final text?)
            Part(
              key: const PartKey('footer'),
              look: lookOf(
                context,
                base: base,
                plain: Style(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  textStyle: TextStyle(fontSize: 12.5, color: base.tint(0.7)),
                  motion: base.motion,
                ),
                part: (theme) => theme.sectionFooter,
                own: footerStyle,
              ),
              child: ChangingText(text),
            ),
        ],
      ),
    );
  }

  /// What is different about a row at the edges of a box with this [look]. If
  /// there is some space between both, that is nothing.
  static Style _rowLook(
    BuildContext context,
    Style look, {
    required bool isFirst,
    required bool isLast,
  }) {
    if (paddingOf(context, look) != EdgeInsets.zero) return const Style();
    final shape = withCorners(
      context,
      look.shape,
      (corners) => BorderRadius.only(
        topLeft: isFirst ? corners.topLeft : Radius.zero,
        topRight: isFirst ? corners.topRight : Radius.zero,
        bottomLeft: isLast ? corners.bottomLeft : Radius.zero,
        bottomRight: isLast ? corners.bottomRight : Radius.zero,
      ),
    );
    return Style(
      shape:
          shape?.copyWith(side: BorderSide.none) ??
          const RoundedRectangleBorder(),
      focused: BaseLook.of(context).inside(look).focusLine(look),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('headerText', headerText, defaultValue: null))
      ..add(StringProperty('footerText', footerText, defaultValue: null));
  }
}

/// One of the rows, with a line above it.
class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.isFirst,
    required this.separatorStyle,
    required this.child,
  });

  final bool isFirst;
  final Style? separatorStyle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LazyContainer(
        style: ComeAndGo.styleIn(context),
        startsHidden: false,
        hidden: isFirst,
        // Whoever wants less motion only sees it fade. Then it would still need
        // its space.
        child: isFirst && !canSlide(context)
            ? const SizedBox.shrink()
            : Line(style: separatorStyle),
      ),
      child,
    ],
  );
}

/// Tells a row that it is in a [StyledListSection].
class SectionItem extends InheritedWidget {
  /// Creates the surroundings of a row.
  const SectionItem({super.key, required this.look, required super.child});

  /// What is different about the built-in look of the row.
  final Style look;

  /// What is different about a row in this [context], if it is in a section.
  static Style? lookOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SectionItem>()?.look;

  @override
  bool updateShouldNotify(SectionItem oldWidget) => look != oldWidget.look;
}
