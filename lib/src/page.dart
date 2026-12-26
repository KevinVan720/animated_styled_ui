import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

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

  /// Where to look for the page.
  final BuildContext context;

  /// What the page is in.
  final BuildContext to;

  BuildContext _page;
  late CapturedThemes _themes;
  late List<Object?> _seen;

  void _read() {
    _themes = InheritedTheme.capture(from: _page, to: to);
    _seen = _look();
  }

  /// The styles that our components need. If another one changes, such as the
  /// theme of Material, the texts usually change with it.
  List<Object?> _look() => [
    _page.getInheritedWidgetOfExactType<DefaultTextStyle>(),
    _page.getInheritedWidgetOfExactType<IconTheme>(),
    ...?_page.getInheritedWidgetOfExactType<AllThemes>()?.themes,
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
    KeyedSubtree(key: _child, child: widget.child),
  );
}
