import 'package:animated_styled_ui/src/beside.dart';
import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/in_header.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/reader.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The title of a part of a page.
///
/// ```dart
/// StyledSectionHeader(
///   title: 'Photos',
///   trailing: StyledButton.plain(
///     onPressed: showAll,
///     child: const Text('Show all'),
///   ),
/// )
/// ```
///
/// A screen reader can jump from one to the next.
class StyledSectionHeader extends StatelessWidget {
  /// Creates a title.
  const StyledSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.headingLevel,
    this.style,
  });

  /// The title.
  final String title;

  /// What is at its end, such as a button. If there is too little space, it is
  /// below the title.
  final Widget? trailing;

  /// Which level the title has in the outline of a page, from 1 to 6. A screen
  /// reader in a browser says it.
  final int? headingLevel;

  /// What it looks like, on top of [StyledThemeData.sectionHeader].
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final look = lookOf(
      context,
      base: BaseLook.of(context),
      plain: plainSectionHeader(BaseLook.of(context)),
      kind: (theme) => theme.titles,
      part: (theme) => theme.sectionHeader,
      own: style,
    );
    final title = Semantics(
      header: true,
      headingLevel: headingLevel ?? usualHeadingLevel,
      child: ChangingText(this.title),
    );
    return Part(
      look: look,
      ground: BaseLook.of(context).inside(look).page,
      child: ComeAndGo(
        // Only something at its end needs all of the width.
        builder: (context, children) => LimitedBox(
          maxWidth: children.isEmpty ? double.infinity : Place.fieldWidth,
          child: SizedBox(
            width: children.isEmpty ? null : double.infinity,
            child: Beside(
              texts: title,
              button: children.firstOrNull ?? const SizedBox.shrink(),
            ),
          ),
        ),
        children: [
          if (trailing case final trailing?)
            InHeader(key: const PartKey('trailing'), child: trailing),
        ],
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty('title', title));
  }
}

/// The look of the title of a part of a page.
Style plainSectionHeader(BaseLook base) => Style(
  padding: const EdgeInsets.only(bottom: 8),
  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
  motion: base.motion,
);
