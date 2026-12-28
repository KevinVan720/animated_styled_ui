import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../shapes.dart';

/// What Daisy can cut out.
enum Kind {
  star(Size(112, 112), points: 5),
  flower(Size(112, 112), points: 7),
  heart(Size(112, 103)),
  cloud(Size(132, 86)),
  moon(Size(100, 100)),
  drop(Size(80, 110)),
  bolt(Size(77, 110));

  const Kind(this.size, {this.points = 0});

  final Size size;

  /// How many corners it has, or petals. 0 means that nobody can change it.
  final int points;

  String get nameOfPoints => this == flower ? 'petals' : 'corners';
}

/// The colors that she can mix.
const colors = {
  'red': Color(0xFFEF4444),
  'orange': Color(0xFFF97316),
  'yellow': Color(0xFFFBBF24),
  'green': Color(0xFF22C55E),
  'blue': Color(0xFF3B82F6),
  'purple': Color(0xFF8B5CF6),
  'pink': Color(0xFFEC4899),
};

/// Something that Daisy has cut out.
@immutable
class Drawing {
  const Drawing(
    this.kind, {
    required this.color,
    this.points = 0,
    this.isRound = false,
    this.turns = 0,
  });

  final Kind kind;

  /// One of the [colors].
  final String color;

  /// How many corners or petals there are, if the [kind] has some.
  final int points;

  final bool isRound;

  /// How far it leans to the right. 1 is a whole turn.
  final double turns;

  Style get style => Style(
    width: kind.size.width,
    height: kind.size.height,
    color: colors[color],
    shape: switch (kind) {
      Kind.star => StarShapeBorder(
        corners: points,
        cornerRadius: isRound ? 6 : 0,
        insetRadius: isRound ? 6 : 0,
      ),
      Kind.flower => Petals(count: points, depth: 26),
      Kind.heart => heart,
      Kind.cloud => cloud,
      Kind.moon => moon,
      Kind.drop => drop,
      Kind.bolt => bolt,
    },
    turns: turns,
  );

  /// The lines of code for the same [style].
  List<String> get code => [
    'Style(',
    '  width: ${kind.size.width.round()},',
    '  height: ${kind.size.height.round()},',
    '  color: Color(0x'
        '${colors[color]!.toARGB32().toRadixString(16).toUpperCase()}),',
    ...switch (kind) {
      Kind.star when isRound => [
        '  shape: StarShapeBorder(',
        '    corners: $points,',
        '    cornerRadius: 6,',
        '    insetRadius: 6,',
        '  ),',
      ],
      Kind.star => [
        '  shape: StarShapeBorder(',
        '    corners: $points,',
        '  ),',
      ],
      Kind.flower => ['  shape: Petals(count: $points, depth: 26),'],
      _ => ['  shape: ${kind.name},'],
    },
    if (turns != 0) '  turns: ${turns.toStringAsFixed(2)},',
    ')',
  ];

  /// The same code, with everything that is not like it was [before].
  List<RawCodeLine> changesFrom(Drawing? before) {
    if (before == null) return [for (final line in code) RawCodeLine(line)];
    final (old, now) = (before.code, code);
    final lines = <RawCodeLine>[];
    var i = 0;
    for (final line in now) {
      final place = old.indexOf(line, i);
      if (place < 0) {
        lines.add(RawCodeLine(line, change: RawLineChange.added));
        continue;
      }
      // What was above it is gone. That comes before what is new.
      lines
        ..insertAll(lines.lastIndexWhere((it) => it.change == null) + 1, [
          for (final line in old.sublist(i, place))
            RawCodeLine(line, change: RawLineChange.removed),
        ])
        ..add(RawCodeLine(line));
      i = place + 1;
    }
    return lines;
  }
}

/// A small picture of a [drawing], for something that leads to it.
class SmallDrawing extends StatelessWidget {
  const SmallDrawing(this.drawing, {super.key, this.size = 18});

  final Drawing drawing;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: FittedBox(child: StyledContainer(style: drawing.style)),
  );
}

/// What Daisy does for somebody.
typedef Order = ({List<String> steps, String answer, Drawing drawing});

/// Looks for all [words] that Daisy knows. If there is none, this is null.
///
/// She isn't an AI, so it is not hard to find something that she can't do.
Order? orderFrom(String words, {Drawing? now}) {
  final all = words.toLowerCase().split(RegExp('[^a-z0-9]+')).toSet();
  bool has(Set<String> some) => all.any(some.contains);

  final kind = Kind.values
      .where((kind) => has({kind.name, '${kind.name}s'}))
      .firstOrNull;
  final color = colors.keys.where(all.contains).firstOrNull;
  final number = all.map(int.tryParse).nonNulls.firstOrNull;
  final (rounder, sharper) = (
    has({'round', 'rounder', 'soft', 'softer'}),
    has({'sharp', 'sharper', 'pointed'}),
  );
  final (more, less) = (has({'more'}), has({'less', 'fewer'}));
  final tilt = has({'tilt', 'turn', 'lean'}) && kind == null;
  if (kind == null && now == null) return null;

  final what = kind ?? now!.kind;
  final isNew = what != now?.kind;
  final before = isNew ? what.points : now!.points;
  final points = what.points == 0
      ? 0
      : (number ??
                before +
                    (more
                        ? 2
                        : less
                        ? -2
                        : 0))
            .clamp(3, 16);
  final isRound = what == Kind.star
      ? rounder || (!sharper && !isNew && now!.isRound)
      : false;
  final drawing = Drawing(
    what,
    color: color ?? now?.color ?? 'yellow',
    points: points,
    isRound: isRound,
    turns: isNew ? 0 : now!.turns + (tilt ? 0.06 : 0),
  );
  final name = '${drawing.color} ${what.name}';
  final corners = '$points ${what.nameOfPoints}';
  final changes = <(String, String)>[
    if (isNew) ('Folding the paper', 'Here is your $name.'),
    if (isNew) ('Cutting out the ${what.name}', ''),
    if (!isNew && points != before)
      (
        points > before
            ? 'Cutting ${points - before} more ${what.nameOfPoints}'
            : 'Folding ${before - points} ${what.nameOfPoints} away',
        'Now it has $corners.',
      ),
    if (!isNew && isRound != now!.isRound)
      isRound
          ? ('Rounding $corners', 'Now nobody can hurt themselves.')
          : ('Sharpening $corners', 'Careful, it is sharp again!'),
    if (!isNew && drawing.color != now!.color)
      ('Mixing some ${drawing.color}', 'What a nice ${drawing.color}.'),
    if (tilt && !isNew) ('Turning it a little', 'It leans to the right now.'),
  ];
  // The same once more is another one.
  if (changes.isEmpty) return kind == null ? null : orderFrom(words);
  return (
    steps: [for (final (step, _) in changes) step],
    answer: [
      for (final (_, answer) in changes)
        if (answer.isNotEmpty) answer,
    ].join(' '),
    drawing: drawing,
  );
}

/// What somebody could ask for next.
List<String> ideasFor(Drawing? now) => switch (now) {
  null => const ['A yellow star', 'A pink heart', 'A blue cloud'],
  Drawing(kind: Kind.star, :final isRound, :final color) => [
    isRound ? 'Sharper' : 'Rounder',
    'More corners',
    color == 'blue' ? 'In orange' : 'In blue',
    'Now a flower',
  ],
  Drawing(kind: Kind.flower, :final color) => [
    'More petals',
    color == 'pink' ? 'In purple' : 'In pink',
    'Now a heart',
  ],
  Drawing(:final kind, :final color) => [
    color == 'red' ? 'In green' : 'In red',
    'Tilt it',
    kind == Kind.moon ? 'Now a star' : 'Now a moon',
  ],
};
