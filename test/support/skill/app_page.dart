import 'dart:math' show max;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

/// The frame of every page. Its title and its content begin on the same line,
/// also in the middle of a wide window.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.title,
    this.actions = const [],
    this.floatingButton,
    this.footer,
    this.maxWidth = 1120,
    this.aside,
    required this.child,
  });

  final String? title;
  final List<Widget> actions;
  final Widget? floatingButton;

  /// Stays at the bottom, also above the keyboard, such as a button to save.
  final Widget? footer;

  /// About 1120 for a page with several parts, and 640 for a list, a form or a
  /// text.
  final double maxWidth;

  /// What is beside the [child] in a wide window, and above it in a narrow one.
  final Widget? aside;

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final side = max(16.0, (width - maxWidth) / 2);
      // Large letters need more space.
      final letters = MediaQuery.textScalerOf(context).scale(14) / 14;
      return StyledScaffold(
        appBar: StyledAppBar(
          title: title,
          actions: actions,
          // A title and an icon have 8 pixels around them, and a box doesn't.
          style: Style(
            padding: EdgeInsetsDirectional.fromSTEB(
              side - 8,
              8,
              actions.lastOrNull is StyledButton ? side : side - 8,
              8,
            ),
          ),
        ),
        floatingButton: floatingButton,
        footer: footer == null
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StyledSeparator(),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: side,
                      vertical: 12,
                    ),
                    child: footer,
                  ),
                ],
              ),
        // The body of a scaffold doesn't scroll by itself. This list is as wide
        // as the page, so a mouse beside the content scrolls it, too.
        body: ListView(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: side, vertical: 16),
              child: aside == null
                  ? child
                  : TwoColumns(
                      isWide: width >= 900 * letters,
                      aside: aside!,
                      child: child,
                    ),
            ),
          ],
        ),
      );
    },
  );
}

/// Something beside something else, or above it. Both keep their state if the
/// window gets wider.
class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key,
    required this.isWide,
    required this.aside,
    required this.child,
  });

  final bool isWide;
  final Widget aside, child;

  @override
  Widget build(BuildContext context) {
    Widget column(String name, Widget content, {required int flex}) => Expanded(
      key: ValueKey(name),
      flex: isWide ? flex : 0,
      // The tab key goes to the end of one column before it goes to the other.
      child: FocusTraversalGroup(
        policy: FocusTraversalGroup.of(context),
        child: content,
      ),
    );
    final main = column('main', child, flex: 3);
    return Flex(
      direction: isWide ? Axis.horizontal : Axis.vertical,
      crossAxisAlignment: isWide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      spacing: isWide ? 24 : 16,
      children: [
        if (isWide) main,
        column('aside', aside, flex: 2),
        if (!isWide) main,
      ],
    );
  }
}
