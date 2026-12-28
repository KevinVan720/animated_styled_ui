import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../app.dart';
import '../group.dart';

/// Something that is different after each tap on it.
Widget _tapped(Widget Function(bool isOther) builder) => Keeper(
  false,
  builder: (isOther, onChanged) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerUp: (_) => onChanged(!isOther),
    child: builder(isOther),
  ),
);

/// Everything that shows texts and numbers that change.
final texts = Group(
  onPage: {
    'swap': () => _tapped(
      (isOther) => StyledSwap(
        value: isOther,
        builder: (context, isOther) =>
            Text(isOther ? 'Everything is saved' : 'Saving'),
      ),
    ),
    'swap in a button': () => Keeper(
      false,
      builder: (isPlaying, onChanged) => StyledButton(
        onPressed: () => onChanged(!isPlaying),
        icon: StyledSwap(
          value: isPlaying,
          builder: (context, isPlaying) =>
              StyledGlyph(isPlaying ? RawGlyph.remove : RawGlyph.add),
        ),
        child: StyledSwap(
          value: isPlaying,
          builder: (context, isPlaying) => Text(isPlaying ? 'Pause' : 'Play'),
        ),
      ),
    ),
    'counter': () => _tapped(
      (isOther) => StyledCounter(
        isOther ? 1397 : 984,
        style: const Style(textStyle: TextStyle(fontSize: 32)),
      ),
    ),
    'counter in a badge': () => _tapped(
      (isOther) => StyledCounter(
        isOther ? 128 : 97,
        style: const Style(
          color: red,
          shape: StadiumBorder(),
          minWidth: 36,
          minHeight: 20,
          textStyle: TextStyle(fontSize: 12),
        ),
      ),
    ),
    'counter in a text': () => _tapped(
      (isOther) => Text.rich(
        TextSpan(
          text: 'There are ',
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: StyledCounter(isOther ? 12 : 9),
            ),
            const TextSpan(text: ' seats.'),
          ],
        ),
      ),
    ),
    'arriving text': () => _tapped(
      (isOther) => StyledArrivingText(
        isOther ? 'The first train leaves at six, and ' : 'The first train ',
        done: false,
      ),
    ),
    'arriving text at its end': () => _tapped(
      (isOther) => StyledArrivingText.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'It is '),
            const TextSpan(
              text: 'free ',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const TextSpan(text: 'until '),
            if (isOther) ...const [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: StyledGlyph(RawGlyph.calendar, size: 14),
              ),
              TextSpan(text: ' Sunday.'),
            ],
          ],
        ),
        done: isOther,
      ),
    ),
    'code block': () => _tapped(
      (isOther) => StyledCodeBlock(
        isOther ? 'final a = 1;\nshow(a);' : 'show(2);',
        label: isOther ? 'main.dart' : 'Dart',
        lineNumbers: true,
      ),
    ),
    'code block without a label': () => _tapped(
      (isOther) => StyledCodeBlock(
        isOther ? 'dart run' : 'flutter pub add animated_styled_ui',
      ),
    ),
    'changed lines': () => _tapped(
      (isOther) => StyledCodeBlock.lines(
        [
          const RawCodeLine('one();'),
          RawCodeLine(
            'two();',
            change: isOther ? RawLineChange.added : RawLineChange.removed,
          ),
          if (isOther)
            const RawCodeLine('three();', change: RawLineChange.added),
        ],
        lineNumbers: true,
        wrap: true,
      ),
    ),
  },
  parts: const {
    'swap': ThemePart('swap', texts: ['Saving']),
    'counter': ThemePart('counter', texts: ['9', '8', '4']),
    'arrivingText': ThemePart('arriving text'),
    'arrivingCursor': ThemePart(
      'arriving text',
      kind: PartKind.mark,
      usual: Style(width: 7, height: 7),
    ),
    'codeBlock': ThemePart(
      'code block',
      usual: Style(
        padding: EdgeInsets.all(12),
        textStyle: TextStyle(fontSize: 13),
      ),
      texts: ['show(2);'],
    ),
    'codeLabel': ThemePart(
      'code block',
      usual: Style(textStyle: TextStyle(fontSize: 12.5)),
      texts: ['Dart'],
    ),
    'codeLine': ThemePart(
      'changed lines',
      kind: PartKind.indicator,
      texts: ['one();'],
    ),
  },
  moves: {
    'swap': (tapAt(210, 210), tapAt(210, 210)),
    'swap in a button': (tapAt(210, 210), tapAt(210, 210)),
    'counter': (tapAt(210, 210), tapAt(210, 210)),
    'counter in a badge': (tapAt(210, 210), tapAt(210, 210)),
    'counter in a text': (tapAt(210, 210), tapAt(210, 210)),
    'arriving text': (tapAt(210, 210), tapAt(210, 210)),
    'arriving text at its end': (tapAt(210, 210), tapAt(210, 210)),
    'code block': (tapAt(210, 210), tapAt(210, 210)),
    'code block without a label': (tapAt(210, 210), tapAt(210, 210)),
    'changed lines': (tapAt(210, 210), tapAt(210, 210)),
  },
);
