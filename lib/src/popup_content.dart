import 'package:animated_styled_ui/src/own_places.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:flutter/widgets.dart';

/// Where the text style of the page that this [context] is on comes from.
///
/// That is what is around the whole page, and not around a title or a caption
/// on it. A page that says nothing about its texts has those of the app.
InheritedElement? _textOfPage(BuildContext context) {
  InheritedElement? onPage, inApp;
  var isPage = false, isOutside = false;
  context.visitAncestorElements((around) {
    switch (around.widget) {
      // A dialog is like a page for a menu in it.
      case OnPage(isPage: true) || _WithTexts():
        final text = around
            .getElementForInheritedWidgetOfExactType<DefaultTextStyle>();
        if (isOutside) {
          inApp = text;
        } else {
          onPage = text;
          isPage = true;
        }
        return text == null;
      case DefaultTextStyle(:final style)
          when style.decorationStyle != TextDecorationStyle.double:
        if (isOutside) {
          inApp = around as InheritedElement;
          return false;
        }
        onPage = around as InheritedElement;
      case Navigator():
        isOutside = true;
    }
    return true;
  });
  // On a page that says nothing, this could be that of a title.
  return isPage || inApp == null || _sizeOf(onPage) <= 1.2 * _sizeOf(inApp)
      ? onPage ?? inApp
      : inApp;
}

double _sizeOf(InheritedElement? text) => switch (text?.widget) {
  DefaultTextStyle(:final style) => style.fontSize ?? 14,
  _ => 0,
};

/// The text style of the page that this [context] is on, for something in front
/// of it. Its color is the one here.
TextStyle textOfPage(BuildContext context) {
  final here = context.getInheritedWidgetOfExactType<DefaultTextStyle>()?.style;
  final page = switch (_textOfPage(context)?.widget) {
    DefaultTextStyle(:final style) => style,
    _ => here,
  };
  return (page ?? const TextStyle()).copyWith(color: here?.color);
}

/// Is around everything in a popup, and in anything else in front of a page.
///
/// What opens it can be in a title, where the letters are large and all texts
/// have only one line. Those of a menu or an alert are like the texts of the
/// page, and have as many lines as they need. It can also be in a list that has
/// scrolled, but a menu starts at its first item.
class PopupContent extends StatelessWidget {
  /// Creates the content of a popup.
  const PopupContent({super.key, this.style, required this.child});

  /// The text style of the page, if this isn't on it.
  final TextStyle? style;

  /// What is in the popup.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final here = DefaultTextStyle.of(context);
    if (style == null) {
      if (_textOfPage(context) case final page?) {
        context.dependOnInheritedElement(page);
      }
    }
    return DefaultTextStyle(
      style: style ?? textOfPage(context),
      textHeightBehavior: here.textHeightBehavior,
      child: _WithTexts(
        child: Ground(
          color: null,
          texts: AllThemes.textsOf(context),
          ink: AllThemes.inkOf(context),
          child: OwnPlaces(child: child),
        ),
      ),
    );
  }
}

/// Is around everything that has the text style of a page, right below that.
class _WithTexts extends StatelessWidget {
  const _WithTexts({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
