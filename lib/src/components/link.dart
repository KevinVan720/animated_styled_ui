import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/said_as.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Some words that open something else, such as another page.
///
/// ```dart
/// StyledLink(onPressed: openTerms, child: const Text('Terms'))
/// ```
///
/// It can also be in the middle of a text. There it has the font of the words
/// around it, and it stays together if the text has several lines:
///
/// ```dart
/// Text.rich(
///   TextSpan(
///     text: 'Please read our ',
///     children: [
///       WidgetSpan(
///         alignment: PlaceholderAlignment.baseline,
///         baseline: TextBaseline.alphabetic,
///         child: StyledLink(onPressed: openTerms, child: const Text('terms')),
///       ),
///       const TextSpan(text: ' first.'),
///     ],
///   ),
/// )
/// ```
///
/// For something that happens on the same page, there is a `StyledButton`.
class StyledLink extends StatelessWidget {
  /// Creates a link.
  const StyledLink({
    super.key,
    required this.onPressed,
    this.style,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  /// Opens what the link is about. Without it, the link is disabled, and there
  /// is no line below it.
  final VoidCallback? onPressed;

  /// What it looks like, on top of [StyledThemeData.link].
  ///
  /// The line below it has the color of its words. A [TextStyle.decoration] can
  /// change or remove it.
  final Style? style;

  /// What a screen reader says instead of the texts in the link.
  final String? semanticLabel;

  /// Lets you give the link the focus.
  final FocusNode? focusNode;

  /// Whether the link has the focus at the start.
  final bool autofocus;

  /// Its words, usually a [Text]. They should say what it opens.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = context.findAncestorRenderObjectOfType<RenderParagraph>();
    if (text == null) {
      return Place(
        look: _lookIn(context, _isDisabled),
        // Its words start where those above and below it start. Nobody opens it
        // by tapping beside them.
        child: Hug(
          alignment: AlignmentDirectional.centerStart,
          child: RawTapTargetPadding(
            alignment: AlignmentDirectional.centerStart,
            child: _button,
          ),
        ),
      );
    }
    final words = _styleIn(text.text, context);
    // Most texts have the color of what is around them.
    final isLikeOutside =
        words?.color == DefaultTextStyle.of(context).style.color;
    return DefaultTextStyle.merge(
      style: words,
      child: Ground(
        color: null,
        texts: isLikeOutside ? AllThemes.textsOf(context) : words?.color,
        ink: isLikeOutside ? AllThemes.inkOf(context) : words?.color,
        // The text already makes everything in it larger.
        child: MediaQuery.withNoTextScaling(
          child: Builder(
            builder: (context) =>
                Place(look: _lookIn(context, _isDisabled), child: _button),
          ),
        ),
      ),
    );
  }

  /// The style of the words around it in a [text].
  TextStyle? _styleIn(InlineSpan text, BuildContext context) {
    // If that changes, the text doesn't have to build the link again.
    DefaultTextStyle.of(context);
    final around = <Widget>{this};
    context.visitAncestorElements((element) {
      around.add(element.widget);
      return element.widget is! RichText;
    });
    TextStyle? find(InlineSpan span, TextStyle outer) {
      final style = outer.merge(span.style);
      if (span is WidgetSpan && around.contains(span.child)) return style;
      TextStyle? found;
      span.visitDirectChildren((child) {
        found = find(child, style);
        return found == null;
      });
      return found;
    }

    return find(text, const TextStyle()) ?? text.style;
  }

  Set<WidgetState> get _isDisabled => {
    if (onPressed == null) WidgetState.disabled,
  };

  Widget get _button => RawButton(
    onPressed: onPressed,
    role: RawButtonRole.link,
    focusNode: focusNode,
    autofocus: autofocus,
    builder: (context, states, child) => Part(
      look: lookInside(_lookIn(context, states)),
      states: states,
      child: SaidAs(semanticLabel, child: IconsLikeText(child: child!)),
    ),
    child: child,
  );

  Style _lookIn(BuildContext context, Set<WidgetState> states) {
    final base = BaseLook.of(context);
    Style look({Set<WidgetState> answersTo = const {}}) => lookOf(
      context,
      base: base,
      plain: Style(
        shape: base.corners(0.5),
        textStyle: TextStyle(
          color: base.accentText,
          decoration: TextDecoration.underline,
        ),
        motion: base.motion,
        focused: Style(
          // There is not much space between two words.
          outline: base.focusRing.outline?.copyWith(strokeAlign: 2),
        ),
        pressed: const Style(opacity: 0.6),
        disabled: BaseLook.disabled,
      ),
      part: (theme) => theme.link,
      own: style,
      states: states,
      answersTo: answersTo,
    );

    final plain = look(), text = plain.textStyle;
    // Without a line, something else has to answer to a mouse.
    if (text?.decoration == TextDecoration.none) {
      return look(answersTo: answersToPress);
    }
    if (text?.decorationColor != null) return plain;
    return plain.merge(
      Style(
        textStyle: TextStyle(
          decorationColor: text?.color?.withValues(
            alpha: states.contains(WidgetState.disabled)
                ? 0
                : states.contains(WidgetState.hovered) || base.wantsContrast
                ? 1
                : 0.5,
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      FlagProperty('enabled', value: onPressed != null, ifFalse: 'disabled'),
    );
  }
}
