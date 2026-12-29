part of '../stint_styled.dart';

/// How far the content of a page is from its edges.
const _margin = 20.0;

/// A page of the app: a bar with its title, maybe tabs below that, and a content
/// that scrolls. In a wide window, all of it is in the middle.
class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    this.mark,
    this.facts,
    this.onBack,
    this.actions = const [],
    this.tabs,
    this.isWhole = false,
    this.scrolls = true,
    this.isFilled = false,
    this.footer,
    required this.body,
  });

  final String title;

  /// The picture of what the page is about, before its title.
  final Widget? mark;

  final String? facts;

  /// Goes to the page before this one, if there is one.
  final VoidCallback? onBack;

  final List<Widget> actions;

  final Widget? tabs;

  /// Whether it is as wide as the window. Otherwise, its lines stay short enough
  /// to be read.
  final bool isWhole;

  /// Whether all of the [body] scrolls. Otherwise, it is as high as the page.
  final bool scrolls;

  /// Whether the [body] goes on to the edges of the page, because it scrolls by
  /// itself and has margins in there. So a finger at the edge can scroll it, too.
  final bool isFilled;

  /// What stays at the bottom while the content scrolls.
  final Widget? footer;

  final Widget body;

  /// How wide a page is at most, with its margins.
  static const _maxWidth = 1184.0;

  @override
  Widget build(BuildContext context) {
    // A chat without anything beside it is only as wide as its messages.
    final column = PageColumn.widthOf(context);
    return WidePage(
      builder: (context, beside, width) {
        final most = isWhole
            ? column ?? width
            : min(column ?? _maxWidth, width);
        final edge =
            beside +
            EdgeInsetsDirectional.symmetric(
              horizontal: max(0, (width - most) / 2).floorToDouble(),
            );
        return StyledScaffold(
          appBar: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StyledAppBar(
                // Its line goes on to the edges of the window.
                style: Style(padding: edge + _barPadding(context)),
                title: title,
                subtitle: facts,
                leading: _leading(context),
                actions: actions,
              ),
              if (tabs case final tabs?)
                Padding(
                  padding:
                      edge +
                      const EdgeInsetsDirectional.symmetric(
                        horizontal: _margin,
                      ),
                  child: tabs,
                ),
            ],
          ),
          // A small button can reach over the end of its line. So a finger that
          // gets there, and not to the line itself, still presses it.
          body: scrolls
              ? SingleChildScrollView(
                  child: StintRoom(
                    padding:
                        edge +
                        const EdgeInsetsDirectional.fromSTEB(
                          _margin,
                          16,
                          _margin,
                          32,
                        ),
                    child: body,
                  ),
                )
              : StintRoom(
                  padding: isFilled
                      ? edge
                      : edge +
                            const EdgeInsetsDirectional.fromSTEB(
                              _margin,
                              16,
                              _margin,
                              0,
                            ),
                  child: body,
                ),
          footer: switch (footer) {
            final footer? => Padding(
              padding:
                  edge +
                  const EdgeInsetsDirectional.fromSTEB(
                    _margin,
                    12,
                    _margin,
                    12,
                  ),
              child: footer,
            ),
            null => null,
          },
        );
      },
    );
  }

  /// The words and the boxes in the bar are above those of the page. There are 8
  /// pixels before a title, and around the sign on a button without a box.
  EdgeInsetsDirectional _barPadding(BuildContext context) =>
      EdgeInsetsDirectional.fromSTEB(
        onBack != null || mark == null ? _margin - 8 : _margin,
        8,
        actions.isEmpty || actions.last is StyledButton ? _margin : _margin - 8,
        8,
      );

  Widget? _leading(BuildContext context) {
    final back = switch (onBack) {
      final onBack? => _SignButton(
        LucideIcons.arrowLeftDir,
        label: context.words.back,
        onPressed: onBack,
      ),
      null => null,
    };
    if (mark == null) return back;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [?back, ?mark],
      ),
    );
  }
}

/// The parts of a page or of a place, with how much is in each of them.
class _Views extends StatelessWidget {
  const _Views(this.views, {super.key});

  final StudioViews views;

  @override
  Widget build(BuildContext context) {
    final StudioViews(:names, :counts, :badges) = views;
    final words = context.words, small = context.kit.text(context).small;
    return LayoutBuilder(
      builder: (context, constraints) {
        final style = DefaultTextStyle.of(context).style
            .copyWith(fontWeight: FontWeight.w600);
        double widthOf(Iterable<String> texts) => widthOfAll(context, [
          for (final text in texts) TextSpan(text: text),
        ], style);
        // Without enough space for all of it, the counts go first.
        const beside = 28.0, before = 8.0;
        final badge = before + MediaQuery.textScalerOf(context).scale(20);
        final widest = [
          for (final (index, name) in names.indexed)
            widthOf([name]) + (badges.containsKey(index) ? badge : 0),
        ].reduce(max);
        final space = constraints.maxWidth - beside * names.length;
        final hasCounts =
            counts != null &&
            widthOf([...names, ...counts]) + before * names.length <= space;
        return StyledTabBar(
          // Its line is as long as the page is wide.
          style: const Style(width: double.infinity),
          semanticLabel: views.label,
          selectedIndex: views.open,
          onChanged: views.onChanged,
          // On a phone, they share the width of the page. In a window, that would
          // be far too much for two words.
          isScrollable: !context.isPhone || widest * names.length > space,
          tabs: [
            for (final (index, name) in names.indexed)
              StyledTab(
                label: name,
                badge: switch (badges[index]) {
                  (final count, _) => StyledBadge(
                    count: count,
                    tone: StyledTone.accent,
                  ),
                  null when hasCounts => Text(counts[index], style: small),
                  null => null,
                },
                semanticLabel: [
                  name,
                  if (badges[index] case (_, final label)) label,
                  if (hasCounts) counts[index],
                ].join(words.listSeparator),
              ),
          ],
        );
      },
    );
  }
}

/// The box around an accordion. Its titles begin where those of a list do. In a
/// look with a box for each of its parts, there is none around all of them.
class _Folds extends StatelessWidget {
  const _Folds({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => StyledCard(
    style: StyledTheme.of(context).disclosure?.margin == null
        ? const Style(padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4))
        : Style(
            padding: EdgeInsets.zero,
            color: context.surface.withValues(alpha: 0),
            side: BorderSide.none,
            shadows: const [],
            clipBehavior: Clip.none,
          ),
    child: child,
  );
}

/// A card. A finger that gets between the end of a line in it and its edge still
/// presses the small button there.
class _Card extends StatelessWidget {
  const _Card({this.vertical = 16, this.side, required this.child});

  /// The space above and below the [child].
  final double vertical;

  /// The line around it, if that is another one than usual.
  final BorderSide? side;

  final Widget child;

  @override
  Widget build(BuildContext context) => StyledCard(
    style: Style(padding: EdgeInsets.zero, side: side),
    child: StintRoom(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: vertical),
      child: child,
    ),
  );
}

/// Things below each other, as wide as there is space.
class _Stack extends StatelessWidget {
  const _Stack(this.children, {this.spacing = 24});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: spacing,
    children: children,
  );
}

/// How wide a box is in letters. With letters twice as large, only half as many
/// fit into it.
double _lettersIn(BuildContext context, BoxConstraints box) =>
    box.maxWidth / MediaQuery.textScalerOf(context).scale(1);

/// A title in the middle of a page. It looks like all others of the look.
class _Heading extends StatelessWidget {
  const _Heading(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.kit
        .text(context)
        .title
        .copyWith(fontSize: size, height: 1.2),
  );
}

/// A button with a sign, and its name in a tooltip.
class _SignButton extends StatelessWidget {
  const _SignButton(
    this.icon, {
    required this.label,
    this.hint,
    required this.onPressed,
    this.isSmall = false,
  });

  final IconData icon;
  final String label;

  /// What the tooltip says, if that isn't the [label].
  final String? hint;

  final VoidCallback? onPressed;
  final bool isSmall;

  /// The size of a small one, and of its sign.
  static const smallSize = 32.0, smallSign = 18.0;

  @override
  Widget build(BuildContext context) {
    final button = StyledIconButton(
      icon: Icon(icon, size: isSmall ? smallSign : 20),
      semanticLabel: label,
      showTooltip: hint == null,
      onPressed: onPressed,
      style: isSmall
          ? const Style(
              minWidth: smallSize,
              minHeight: smallSize,
              padding: EdgeInsets.all((smallSize - smallSign) / 2),
            )
          : null,
    );
    return switch (hint) {
      final hint? => StyledTooltip(message: hint, child: button),
      null => button,
    };
  }
}

/// Opens [builder] at the bottom of a phone, or in the middle of a window.
Future<T?> _openSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  double width = 460,
}) => context.isPhone
    ? showStyledBottomSheet<T>(
        context: context,
        morphs: true,
        title: title,
        builder: (context) => SingleChildScrollView(child: builder(context)),
      )
    : showStyledDialog<T>(
        context: context,
        morphs: true,
        title: title,
        style: Style(width: width),
        builder: (context) => SingleChildScrollView(child: builder(context)),
      );

/// The files of a project in their folders.
class _FileTree extends StatelessWidget {
  const _FileTree(this.files, {required this.chosen, required this.onChosen});

  final List<ProjectFile> files;
  final ProjectFile chosen;
  final ValueChanged<ProjectFile> onChosen;

  static String _pathOf(ProjectFile file) =>
      '${file.folder.$1}/${file.name.$1}';

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final byPath = {for (final file in files) _pathOf(file): file};
    final folders = {for (final file in files) file.folder.$1: file.folder};
    return StyledCard(
      style: const Style(padding: EdgeInsets.all(8)),
      child: StyledTree<String>(
        semanticLabel: words.files,
        roots: [...folders.keys],
        initiallyExpanded: {...folders.keys},
        childrenOf: (node) => [
          for (final MapEntry(key: path, value: file) in byPath.entries)
            if (file.folder.$1 == node) path,
        ],
        labelOf: (node) => words.text(byPath[node]?.name ?? folders[node]!),
        iconOf: (node) => Icon(
          _signs[switch (byPath[node]) {
            final file? => fileSign(file.kind),
            null => StudioSign.folder,
          }],
          size: 18,
        ),
        selected: _pathOf(chosen),
        onActivate: (node) {
          if (byPath[node] case final file?) onChosen(file);
        },
      ),
    );
  }
}

/// The picture of a file, or its kind. On its way, a ring over that shows how far
/// it is.
class _FileMark extends StatelessWidget {
  const _FileMark(this.file);

  final Attachment file;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 36,
    child: Stack(
      fit: StackFit.expand,
      children: [
        StyledContainer(
          startsHidden: false,
          style: Style(
            color: DefaultTextStyle.of(context).style.color!
                .withValues(alpha: 0.08),
            shape: context.tileOf(24),
            clipBehavior: Clip.antiAlias,
            opacity: file.uploading ? 0.5 : 1,
          ),
          child: AttachmentPicture(
            file,
            fit: BoxFit.cover,
            fallback: Center(child: Icon(_signOf(file), size: 18)),
          ),
        ),
        if (file.uploading)
          Center(
            child: StyledProgressRing(
              value: file.sent,
              style: const Style(width: 24, height: 24),
            ),
          ),
      ],
    ),
  );

  static IconData _signOf(Attachment file) =>
      file.kind == AttachmentKind.document
      ? LucideIcons.fileText
      : LucideIcons.image;
}

/// The files of a task, one at a time.
class _FileViewer extends StatefulWidget {
  const _FileViewer({
    required this.files,
    required this.first,
    required this.onRemoved,
  });

  final List<Attachment> files;
  final int first;
  final ValueChanged<Attachment> onRemoved;

  @override
  State<_FileViewer> createState() => _FileViewerState();
}

class _FileViewerState extends State<_FileViewer> {
  late final _pager = RawCarouselController(initialPage: widget.first);

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.crew.c, words = controller.words;
    final text = context.kit.text(context);
    final files = widget.files;
    return ViewerKeys(
      pager: _pager,
      count: files.length,
      child: ListenableBuilder(
        listenable: _pager,
        builder: (context, _) {
          final file = files[_pager.page.clamp(0, files.length - 1)];
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3.4,
                child: StyledCarousel(
                  controller: _pager,
                  semanticLabel: words.attachments,
                  itemCount: files.length,
                  itemBuilder: (context, index) => _picture(files[index]),
                ),
              ),
              Text(words.text(file.name), style: text.name),
              Text(
                [
                  words.fileSize(file.size),
                  words.addedBy(
                    controller.personName(file.person),
                    file.at,
                    controller.repository.now(),
                  ),
                ].join(words.dot),
                style: text.quiet,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: StintPair(
                  first: context.kit.button(
                    context,
                    words.removeFile,
                    () {
                      Navigator.pop(context);
                      widget.onRemoved(file);
                    },
                    act: StudioAct.danger,
                    wide: true,
                  ),
                  second: context.kit.button(
                    context,
                    words.close,
                    () => Navigator.pop(context),
                    wide: true,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _picture(Attachment file) {
    final words = context.words;
    return Semantics(
      label: words.text(file.name),
      image: file.picture != null,
      child: StyledContainer(
        startsHidden: false,
        style: Style(
          color: DefaultTextStyle.of(context).style.color!
              .withValues(alpha: 0.06),
          shape: context.tileOf(40),
          clipBehavior: Clip.antiAlias,
        ),
        child: AttachmentPicture(
          file,
          fit: BoxFit.contain,
          fallback: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(_FileMark._signOf(file), size: 40),
                Text(
                  '${fileType(file)}${words.dot}${words.noPreview}',
                  style: context.kit.text(context).quiet,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
