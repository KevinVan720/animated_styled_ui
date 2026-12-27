import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../app.dart';
import '../group.dart';
import '../photo.dart';

/// Turns something into something else, and back, wherever somebody taps on it.
Widget _changing(Widget Function(bool isOther) builder) => Keeper(
  false,
  builder: (isOther, onChanged) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerUp: (_) => onChanged(!isOther),
    child: builder(isOther),
  ),
);

final _tap = tapAt(210, 210);

/// Small things that say what something is, such as a chip or an avatar.
final marks = Group(
  onPage: {
    'chip': () => Keeper(
      false,
      builder: (value, onChanged) =>
          StyledChip(label: 'Open now', selected: value, onSelected: onChanged),
    ),
    'chip that somebody can remove': () => Keeper(
      false,
      builder: (value, onChanged) => StyledChip(
        label: 'Music',
        icon: const Icon(IconData(0x266a)),
        selected: value,
        onSelected: onChanged,
        onDeleted: () {},
      ),
    ),
    'chip with a cross': () => StyledChip(label: 'Music', onDeleted: () {}),
    'disabled chip': () => const StyledChip(label: 'Music'),
    'chip that changes': () => Keeper(
      true,
      builder: (value, onChanged) => StyledChip(
        label: value ? 'One' : 'Another',
        selected: value,
        onSelected: onChanged,
        onDeleted: value ? null : () {},
      ),
    ),
    'chip group': () => StyledChipGroup(
      children: [
        for (final label in const ['One', 'Two', 'Three'])
          StyledChip(label: label, onSelected: (_) {}, onDeleted: () {}),
      ],
    ),
    'chip group that changes': () => _changing(
      (isOther) => StyledChipGroup(
        children: [
          for (final label
              in isOther
                  ? const ['Music', 'Art', 'Food']
                  : const ['Food', 'Books', 'Music'])
            StyledChip(label: label, onSelected: (_) {}),
        ],
      ),
    ),
    'tag': () => const StyledTag(label: 'Draft'),
    'tag with an icon': () => const StyledTag(
      label: 'Paid',
      icon: Icon(IconData(0x2713)),
      tone: StyledTone.success,
    ),
    'tag that changes': () => _changing(
      (isOther) => StyledTag(
        label: isOther ? 'Published' : 'New',
        tone: isOther ? StyledTone.success : StyledTone.neutral,
      ),
    ),
    'badge': () => const StyledBadge(count: 12),
    'dot': () => const StyledBadge(tone: StyledTone.accent),
    'badge of an icon': () => const StyledBadge(
      count: 250,
      semanticLabel: 'More than 99 messages',
      child: StyledGlyph(RawGlyph.info),
    ),
    'badge that changes': () =>
        _changing((isOther) => StyledBadge(count: isOther ? 10 : 9)),
    'badge that comes and goes': () => _changing(
      (isOther) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Mail'),
          StyledBadge(
            count: isOther ? 0 : 3,
            style: const Style(margin: EdgeInsets.symmetric(horizontal: 6)),
          ),
          StyledBadge(
            count: isOther ? 0 : 3,
            child: const StyledGlyph(RawGlyph.info),
          ),
        ],
      ),
    ),
    'avatar': () => const StyledAvatar(name: 'Ada Lovelace'),
    'avatar with a picture': () =>
        const StyledAvatar(name: 'Alan Turing', image: Photo(blue)),
    'avatar with an icon': () =>
        const StyledAvatar(name: 'Support', child: StyledGlyph(RawGlyph.info)),
    'avatar that changes': () => _changing(
      (isOther) => StyledAvatar(
        name: 'Grace Hopper',
        image: isOther ? const Photo(green) : null,
        size: isOther ? 48 : 32,
      ),
    ),
    'avatar group': () => const StyledAvatarGroup(
      avatars: [
        StyledAvatar(name: 'Ada Lovelace'),
        StyledAvatar(name: 'Alan Turing', image: Photo(blue)),
        StyledAvatar(name: 'Grace Hopper'),
        StyledAvatar(name: 'Edsger Dijkstra'),
        StyledAvatar(name: 'Barbara Liskov'),
        StyledAvatar(name: 'Donald Knuth'),
      ],
    ),
    'avatar group that changes': () => _changing(
      (isOther) => StyledAvatarGroup(
        avatars: [
          if (isOther) const StyledAvatar(name: 'Ada Lovelace'),
          const StyledAvatar(name: 'Alan Turing'),
          const StyledAvatar(name: 'Grace Hopper'),
        ],
        max: 2,
      ),
    ),
  },
  parts: const {
    'chip': ThemePart(
      'chip',
      usual: Style(
        minHeight: 32,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        textStyle: TextStyle(fontSize: 13),
      ),
      texts: ['Open now'],
      textsIn: {
        'chip that somebody can remove': ['Music'],
      },
      hasMargin: true,
    ),
    'tag': ThemePart(
      'tag',
      usual: Style(
        minHeight: 22,
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        textStyle: TextStyle(fontSize: 12),
      ),
      texts: ['Draft'],
    ),
    'badge': ThemePart(
      'badge',
      usual: Style(
        minWidth: 18,
        minHeight: 18,
        padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        textStyle: TextStyle(fontSize: 11),
      ),
      texts: ['12'],
    ),
    'avatar': ThemePart(
      'avatar',
      kind: PartKind.mark,
      texts: ['AL'],
      textsIn: {
        'avatar group': ['ED', '+2'],
      },
    ),
  },
  moves: {
    'chip': (_tap, _tap),
    'chip that changes': (tapOn('One'), tapOn('Another')),
    'chip group that changes': (_tap, _tap),
    'tag that changes': (_tap, _tap),
    'badge that changes': (_tap, _tap),
    'badge that comes and goes': (_tap, _tap),
    'avatar that changes': (_tap, _tap),
    'avatar group that changes': (_tap, _tap),
  },
);
