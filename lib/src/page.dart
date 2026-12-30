import 'dart:math' show max;

import 'package:animated_styled_ui/src/key_signs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup_content.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The color of a page in the dark, if nobody has said anything about it.
const darkPage = Color(0xFF121214);

/// The color of the texts on a dark page, if nobody has said anything about it.
const lightText = Color(0xFFF2F2F5);

/// The same on a light page.
const darkText = Color(0xFF1B1B1F);

/// What a page looks like here: its color, its texts, and how it opens.
///
/// If something [isPainted] behind it that looks like this already, then these
/// are only the texts. A page with a pattern or a border would have it twice.
Style pageLookOf(BuildContext context, {Style? own, bool isPainted = false}) {
  final base = BaseLook.of(context);
  // While the theme changes, the texts around are on their way to it. These are
  // the colors at the end of that.
  Color? page;
  var texts = const TextStyle();
  for (final theme in StyledTheme.allOf(context)) {
    page = theme.pageColor ?? page;
    texts = texts.merge(theme.textStyle);
  }
  if (_hasStyle(context)) {
    // Without any color around, a dark page is darker than a card on it.
    page ??= AllThemes.groundOf(context) == null && BaseLook.isLight(base.ink)
        ? darkPage
        : base.page;
    texts = TextStyle(color: base.ink).merge(texts);
  } else {
    final isDark =
        MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark;
    page ??= isDark ? darkPage : BaseLook.white;
    texts = TextStyle(
      inherit: false,
      color: BaseLook.isLight(page) ? darkText : lightText,
      fontSize: 14,
      textBaseline: TextBaseline.alphabetic,
    ).merge(texts);
  }
  final isMirrored = Directionality.of(context) == TextDirection.rtl;
  final around = context.getInheritedWidgetOfExactType<DefaultTextStyle>();
  return lookOf(
    context,
    base: base,
    plain: Style(
      color: isPainted ? null : page,
      textStyle: withKeySigns(texts, around: around?.style),
      motion: base.slowMotion,
      hidden: Style(opacity: 0, offset: Offset(isMirrored ? -24 : 24, 0)),
    ),
    part: (theme) => isPainted
        ? switch (theme.page?.textStyle) {
            final texts? => Style(textStyle: texts),
            null => null,
          }
        : theme.page,
    own: own,
  );
}

/// What there is behind something, in the same route.
enum Behind {
  /// Nothing that is known. In an app with Material, a page is transparent if
  /// it doesn't have a color itself.
  nothing,

  /// A page, with everything that belongs to its look.
  page,

  /// Something else with a color of its own, such as a card or a sheet.
  surface;

  /// Finds out what is behind this [context].
  static Behind of(BuildContext context) {
    var isOnPage = false;
    Color? color;
    context.visitAncestorElements((element) {
      switch (element.widget) {
        case OnPage(:final isPage):
          isOnPage = isPage;
        case Ground(color: final ground?):
          color = ground;
          return false;
        case Overlay():
          return false;
      }
      return true;
    });
    // A theme in between can have another color for its pages.
    if (color == null || color != AllThemes.groundOf(context)) return nothing;
    return isOnPage ? page : surface;
  }
}

/// Is around everything that is directly on a page, in the box with its look.
class OnPage extends StatelessWidget {
  /// Creates what is on a page.
  const OnPage({super.key, this.isPage = true, required this.child});

  /// Whether this really is a page, and not something else with a color.
  final bool isPage;

  /// What is on it.
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Where to look up the styles of the page that this [context] is about.
///
/// In an app with Material, the texts of a page get their style from its
/// `Scaffold`, but a page usually has a [context] above that. There, texts are
/// red and underlined, as a warning. In an app without any design system, they
/// may have no style at all there. Then this goes down to the first place where
/// they have one.
BuildContext pageOf(BuildContext context) {
  if (_hasStyle(context)) return context;
  BuildContext? page;
  void visit(Element element) {
    // The texts in a button say nothing about those of the page.
    if (page != null || element.widget is Place || element.widget is Part) {
      return;
    }
    // [InheritedTheme.capture] only finds what is above an element.
    if (!_hasStyle(element) || element.widget is InheritedWidget) {
      element.visitChildElements(visit);
    } else {
      page = element;
    }
  }

  context.visitChildElements(visit);
  return page ?? context;
}

/// The same [media] inside of something with a [margin]: a notch, or the line
/// at the bottom of a phone, covers less of that.
MediaQueryData mediaInside(
  MediaQueryData media,
  EdgeInsetsGeometry? margin,
  TextDirection direction,
) {
  if (margin == null) return media;
  final space = margin.resolve(direction);
  EdgeInsets less(EdgeInsets covered) => EdgeInsets.fromLTRB(
    max(0, covered.left - space.left),
    max(0, covered.top - space.top),
    max(0, covered.right - space.right),
    max(0, covered.bottom - space.bottom),
  );
  return media.copyWith(
    padding: less(media.padding),
    viewPadding: less(media.viewPadding),
  );
}

bool _hasStyle(BuildContext context) {
  final text = context.getInheritedWidgetOfExactType<DefaultTextStyle>();
  return text != null &&
      text.style.decorationStyle != TextDecorationStyle.double;
}

/// The themes and texts of a page, for something in front of it.
class PageStyles {
  /// Reads the styles of the page that this [context] is about.
  ///
  /// The place [to] which they go is above that page: its navigator, or the
  /// overlay in that.
  PageStyles.of(this.context, {required this.to}) : _page = pageOf(context) {
    _read();
  }

  /// Reads the styles at this [context] itself. This can also be done while
  /// something is built.
  PageStyles.at(this.context, {required this.to}) : _page = context {
    _read();
  }

  /// Where to look for the page.
  final BuildContext context;

  /// What the page is in.
  final BuildContext to;

  BuildContext _page;
  late CapturedThemes _themes;
  late TextStyle _texts;
  late List<Object?> _seen;

  void _read() {
    _themes = InheritedTheme.capture(from: _page, to: to);
    _texts = textOfPage(_page);
    _seen = _look();
  }

  /// The styles that our components need. If another one changes, such as the
  /// theme of Material, the texts usually change with it.
  List<Object?> _look() => [
    _page.getInheritedWidgetOfExactType<DefaultTextStyle>(),
    _page.getInheritedWidgetOfExactType<RestingTextStyle>()?.style,
    textOfPage(_page),
    _page.getInheritedWidgetOfExactType<IconTheme>(),
    ...?switch (_page.getInheritedWidgetOfExactType<AllThemes>()) {
      final around? => [around.ground, around.texts, ...around.themes],
      null => null,
    },
  ];

  /// Reads them again, and says whether there is anything new. If the page is
  /// gone, they stay as they were.
  bool _isNew() {
    if (!_page.mounted) {
      if (!context.mounted) return false;
      _page = pageOf(context);
    }
    if (!to.mounted || listEquals(_seen, _look())) return false;
    _read();
    return true;
  }
}

/// Gives something in front of a page the look of that page, also if it changes
/// later. A switch in a sheet can turn the whole app dark, for example.
class LikePage extends StatefulWidget {
  /// Creates the surroundings of something in front of a page.
  const LikePage({super.key, required this.styles, required this.child});

  /// What the page looks like.
  final PageStyles styles;

  /// What is in front of it.
  final Widget child;

  @override
  State<LikePage> createState() => _LikePageState();
}

class _LikePageState extends State<LikePage> {
  /// The page can have more themes than before. Nothing in here should start
  /// from the beginning then.
  final _child = GlobalKey();

  @override
  void initState() {
    super.initState();
    _lookSoon();
  }

  /// Something can only depend on what is above it. So this looks at the page
  /// after each frame that there is, without asking for more of them.
  void _lookSoon() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    if (widget.styles._isNew()) setState(() {});
    _lookSoon();
  });

  @override
  Widget build(BuildContext context) => widget.styles._themes.wrap(
    KeyedSubtree(
      key: _child,
      child: PopupContent(style: widget.styles._texts, child: widget.child),
    ),
  );
}
