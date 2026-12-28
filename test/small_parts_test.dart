@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core_test/small_parts.dart';

import 'support/fonts.dart';

/// An app that knows all languages.
Widget _app(
  Widget child, {
  required Brightness brightness,
  required Locale locale,
}) => StyledApp(
  debugShowCheckedModeBanner: false,
  brightness: brightness,
  locale: locale,
  supportedLocales: RawWidgetsLocalizations.supportedLocales,
  home: DefaultTextStyle.merge(
    style: const TextStyle(fontFamily: 'Roboto'),
    child: child,
  ),
);

/// What ui_core wants from the parts of a chat, and from everything else that
/// changes while somebody reads it.
void main() => testSmallParts(
  loadFonts: loadFonts,
  SmallParts(
    app: _app,
    swap: (value, builder) => StyledSwap(value: value, builder: builder),
    animatedRows: (items, builder) => StyledAnimatedRows<String>(
      items: items,
      itemBuilder: (context, item) => builder(context, item),
    ),
    counter: StyledCounter.new,
    arrivingText: (text, done) => StyledArrivingText(text, done: done),
    followEnd: (controller, newCount, child) => StyledFollowEnd(
      controller: controller,
      newCount: newCount,
      child: child,
    ),
    followEndAt: (controller, alignment, child) => StyledFollowEnd(
      controller: controller,
      alignment: alignment,
      child: child,
    ),
    followEndInset: (controller, alignment, inset, child) => StyledFollowEnd(
      controller: controller,
      alignment: alignment,
      style: Style(margin: inset),
      child: child,
    ),
    workMark: (state, size) => StyledWorkMark(
      state: state,
      style: Style(width: size, height: size),
    ),
    codeBlock: (lines, label) =>
        StyledCodeBlock.lines(lines, label: label, lineNumbers: true),
    soundBars: (levels, position, duration, onSeek) => StyledSoundBars(
      levels: levels,
      position: position,
      duration: duration,
      onSeek: onSeek,
    ),
    recording: StyledSoundBars.recording,
    timeline: (entries) => StyledTimeline(
      entries: [
        for (final (title, mark) in entries)
          StyledTimelineEntry(title: Text(title), icon: mark),
      ],
    ),
    surfaces: {
      'card': (child) => StyledCard(child: child),
      'list tile': (child) => StyledListTile(title: child),
      'list section': (child) => StyledListSection(children: [child]),
      'disclosure': (child) =>
          StyledDisclosure(title: 'More', expanded: true, child: child),
      'message bubble': (child) => StyledMessageBubble(text: 'x', child: child),
    },
    textField: StyledTextField.new,
  ),
);
