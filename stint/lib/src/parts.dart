part of '../stint_styled.dart';

/// A page of the app: a bar with its title, and a content that scrolls.
///
/// In a window of more than 1440 pixels, it doesn't get wider any more. Then it
/// is in the middle of its space.
class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    this.subtitle,
    this.onBack,
    this.actions = const [],
    this.maxWidth = double.infinity,
    this.staysAtStart = false,
    this.footer,
    this.onRefresh,
    required this.child,
  });

  final String title;
  final String? subtitle;

  /// Goes to the page before this one, if there is one.
  final VoidCallback? onBack;

  final List<Widget> actions;

  /// How wide the content can become.
  final double maxWidth;

  /// Whether it fills a very wide window, too.
  final bool staysAtStart;

  /// What stays at the bottom while the content scrolls.
  final Widget? footer;

  /// Loads everything again. A finger can also pull the page down.
  final Future<void> Function()? onRefresh;

  final Widget child;

  @override
  Widget build(BuildContext context) => staysAtStart
      ? _build(context, EdgeInsetsDirectional.zero)
      : _InWideWindow(maxWidth: maxWidth, builder: _build);

  Widget _build(BuildContext context, EdgeInsetsDirectional beside) {
    Widget column(Widget child) => Align(
      alignment: AlignmentDirectional.topStart,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
    final content = SingleChildScrollView(
      padding: beside + const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 32),
      child: column(child),
    );
    return StyledScaffold(
      appBar: StyledAppBar(
        style: _InWideWindow.barStyle(beside),
        title: title,
        subtitle: subtitle,
        leading: switch (onBack) {
          final onBack? => StyledIconButton(
            icon: const Icon(LucideIcons.arrowLeftDir),
            semanticLabel: _wordsIn(context).back,
            onPressed: onBack,
          ),
          null => null,
        },
        actions: actions,
      ),
      body: switch (onRefresh) {
        final onRefresh? => StyledRefreshIndicator(
          onRefresh: onRefresh,
          child: content,
        ),
        null => content,
      },
      footer: switch (footer) {
        final footer? => Padding(
          padding:
              beside + const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
          child: column(footer),
        ),
        null => null,
      },
    );
  }
}

/// Finds out how much space there is beside a page in a wide window.
class _InWideWindow extends StatelessWidget {
  const _InWideWindow({required this.maxWidth, required this.builder});

  /// How wide the content of the page can become, without its margins.
  final double maxWidth;

  final Widget Function(BuildContext context, EdgeInsetsDirectional beside)
  builder;

  /// The title and the buttons of a bar stay at the edges of its page. Its line
  /// goes on to those of the window.
  static Style? barStyle(EdgeInsetsDirectional beside) => beside.horizontal == 0
      ? null
      : Style(padding: beside + const EdgeInsetsDirectional.all(8));

  @override
  Widget build(BuildContext context) => WidePage(
    narrower: maxWidth + 40,
    builder: (context, beside, _) => builder(context, beside),
  );
}

/// The words of the app in the language of the page.
StintWords _wordsIn(BuildContext context) =>
    context.findAncestorStateOfType<_WorkspaceState>()!.words;

/// A part of a page: its title, and a card with everything else.
class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    this.note,
    this.action,
    this.isInCard = true,
    required this.child,
  });

  final String title;

  /// Something short beside the title, such as how much is done.
  final String? note;

  /// A button at the end of the title.
  final Widget? action;

  /// Whether the [child] still needs a card around it. A list has its own.
  final bool isInCard;

  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StyledSectionHeader(
        title: title,
        trailing: action ?? (note == null ? null : _Note(note!)),
      ),
      isInCard ? StyledCard(child: child) : child,
    ],
  );
}

/// A text that is less important than the others around it.
class _Note extends StatelessWidget {
  const _Note(this.text, {this.size = 13});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: size,
      color: _faintIn(context),
      // All digits have the same width, so nothing moves if they change.
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

/// A title in the middle of a page. It looks like all others of the theme, and
/// also moves with them to another look.
class _Title extends StatelessWidget {
  const _Title(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => StyledContainer(
    style: Style(
      textStyle: TextStyle(
        fontSize: size,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
    ).merge(StyledTheme.of(context).titles),
    child: Text(text),
  );
}

/// The color of the texts here, but weaker. It still has enough contrast.
///
/// It belongs to the texts around it, so it moves with them to another look.
Color _faintIn(BuildContext context) =>
    DefaultTextStyle.of(context).style.color!.withValues(alpha: 0.7);

/// Things below each other, as wide as there is space.
class _Stack extends StatelessWidget {
  const _Stack({required this.children, this.spacing = 20});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: spacing,
    children: children,
  );
}

/// Two columns beside each other if there is space, or below each other.
class _Halves extends StatelessWidget {
  const _Halves({
    required this.isWide,
    this.flex = (1, 1),
    this.alignment = CrossAxisAlignment.start,
    required this.first,
    required this.second,
  });

  final bool isWide;
  final (int, int) flex;
  final CrossAxisAlignment alignment;
  final Widget first, second;

  @override
  Widget build(BuildContext context) => isWide
      ? Row(
          crossAxisAlignment: alignment,
          spacing: 28,
          children: [
            Expanded(flex: flex.$1, child: first),
            Expanded(flex: flex.$2, child: second),
          ],
        )
      : _Stack(children: [first, second]);
}

/// The width of a box in letters: with letters twice as large, half as many
/// fit into it.
double _roomIn(BuildContext context, BoxConstraints box) =>
    box.maxWidth / MediaQuery.textScalerOf(context).scale(1);

/// Opens [builder] at the bottom of a phone, or in the middle of a window.
Future<T?> _openSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  double width = 440,
}) => MediaQuery.widthOf(context) < 600
    ? showStyledBottomSheet<T>(
        context: context,
        title: title,
        builder: (context) => SingleChildScrollView(child: builder(context)),
      )
    : showStyledDialog<T>(
        context: context,
        title: title,
        style: Style(maxWidth: width),
        builder: (context) => SingleChildScrollView(child: builder(context)),
      );
