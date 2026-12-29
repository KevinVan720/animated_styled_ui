import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/widgets.dart';

/// Something that can turn into something else around the same content, such as
/// a box that becomes a button.
///
/// What is in there keeps its state, for example what somebody has written in a
/// field. It also moves to its new look, and doesn't start again with it.
class SameContent extends StatefulWidget {
  /// Creates something with a content.
  const SameContent({super.key, required this.builder});

  /// Builds all of it. The content has to have the key that this gets. The
  /// [Opener] is for its box, see `Part.opener`. Also a box that isn't a button
  /// needs that, because the content is somewhere else without it.
  final Widget Function(BuildContext context, Key content, Opener opener)
  builder;

  @override
  State<SameContent> createState() => _SameContentState();
}

class _SameContentState extends State<SameContent> {
  final _content = GlobalKey();
  final _opener = Opener();

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _content, _opener);
}
