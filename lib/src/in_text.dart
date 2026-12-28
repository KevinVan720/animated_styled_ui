import 'package:animated_styled_ui/src/around_popup.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Something that can also be in the middle of a text. There it looks like the
/// words around it, and is as large as they are.
class InText extends StatelessWidget {
  /// Creates something for a place that can be in a text.
  const InText({super.key, required this.child});

  /// What can be there.
  final Widget child;

  /// Whether there is a text around this [context].
  static bool isAround(BuildContext context) => _around(context) != null;

  static RenderParagraph? _around(BuildContext context) {
    RenderParagraph? text;
    context.visitAncestorElements((element) {
      if (element is RenderObjectElement) {
        if (element.renderObject case final RenderParagraph around) {
          text = around;
        }
      }
      // A popup is not in the text that its button is in.
      return text == null && element.widget is! InPopup;
    });
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final text = _around(context);
    if (text == null) return child;
    final words = _styleIn(text.text, context);
    final around = RestingTextStyle.of(context);
    // Most texts have the color of what is around them.
    final isLikeOutside =
        words?.color == DefaultTextStyle.of(context).style.color;
    return DefaultTextStyle.merge(
      style: words,
      child: RestingTextStyle(
        style: around
            .merge(words)
            .copyWith(color: isLikeOutside ? around.color : null),
        // The text already makes everything in it larger.
        child: MediaQuery.withNoTextScaling(child: child),
      ),
    );
  }

  /// The style of the words around it in a [text].
  TextStyle? _styleIn(InlineSpan text, BuildContext context) {
    // If that changes, the text doesn't have to build this again.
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
}

/// Something with a look of its own that can also be in the middle of a text,
/// such as a key. It doesn't look like the words around it, but gets larger
/// along with them.
class GrowsWithText extends StatelessWidget {
  /// Creates something for a place that can be in a text.
  const GrowsWithText({super.key, required this.builder});

  /// Builds what can be there.
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => InText.isAround(context)
      // The text already makes everything in it larger.
      ? MediaQuery.withNoTextScaling(child: Builder(builder: builder))
      : builder(context);
}
