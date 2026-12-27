import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawGlyph;

/// The icon for what something is about, in the color of that.
class ToneIcon extends StatelessWidget {
  const ToneIcon._(this.tone, this.role);

  /// The icon of a [tone], or null if there is nothing special about that.
  static ToneIcon? of(StyledTone tone) => switch (tone) {
    StyledTone.neutral || StyledTone.accent => null,
    StyledTone.info => ToneIcon._(tone, RawGlyph.info),
    StyledTone.success => ToneIcon._(tone, RawGlyph.success),
    StyledTone.warning => ToneIcon._(tone, RawGlyph.warning),
    StyledTone.error => ToneIcon._(tone, RawGlyph.error),
  };

  /// What it stands for.
  final StyledTone tone;

  /// Which icon that is.
  final RawGlyph role;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    return StyledGlyph(
      role,
      color: base.readable(base.toneColor(tone), contrast: 3),
    );
  }
}
