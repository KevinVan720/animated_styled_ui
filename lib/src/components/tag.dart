import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/in_text.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A word or two about something, such as "Draft" or "Paid".
///
/// ```dart
/// StyledTag(label: 'Paid', tone: StyledTone.success)
/// ```
///
/// Nobody can tap it. For something to turn on or to remove, there is a
/// `StyledChip`, and for a number a `StyledBadge`.
class StyledTag extends StatelessWidget {
  /// Creates a tag.
  const StyledTag({
    super.key,
    required this.label,
    this.icon,
    this.tone = StyledTone.neutral,
    this.style,
  });

  /// Its text. If it changes, the tag moves to its new size.
  final String label;

  /// What is before the text.
  final Widget? icon;

  /// What it means. This gives it its color.
  final StyledTone tone;

  /// What it looks like, on top of [StyledThemeData.tag].
  final Style? style;

  @override
  Widget build(BuildContext context) => GrowsWithText(builder: _build);

  Widget _build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      plain: plainTag(base, tone: tone),
      part: (theme) => theme.tag,
      own: style,
    );
    return Part(
      look: look,
      child: Hug(
        child: IconsLikeText(
          child: IconAndText(
            icon: icon,
            spacing: 4,
            motion: look.motion,
            child: Text(label),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(EnumProperty<StyledTone>('tone', tone));
  }
}

/// The look of a tag.
Style plainTag(BaseLook base, {StyledTone tone = StyledTone.neutral}) {
  final fill = base
      .toneColor(tone)
      .withValues(alpha: tone == StyledTone.neutral ? 0.08 : 0.14);
  return Style(
    minHeight: 22,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    color: fill,
    shape: base.corners(0.75),
    textStyle: TextStyle(
      color: base.inside(Style(color: fill)).toneText(tone),
      fontSize: 12,
      fontWeight: FontWeight.w500,
    ),
    motion: base.motion,
  );
}
