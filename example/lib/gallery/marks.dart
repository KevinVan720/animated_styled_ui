import 'dart:convert';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../section.dart';
import 'demo.dart';

/// Some soft colors, in place of a photo.
final _photo = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAADCAIAAAA2iEnWAAAAHklEQVR42mP4f3PB/81VDJ8q'
    '5m+LP88QnfdQ324eAIW+C0diDuIrAAAAAElFTkSuQmCC',
  ),
);

const _team = ['Ada', 'Grace', 'Alan', 'Edsger', 'Barbara', 'Donald', 'Radia'];

final markDemos = [
  Demo(
    'Chip',
    'Turns one filter on or off.',
    (context) => Kept(
      const {'Open now'},
      builder: (filters, onChanged) => StyledChipGroup(
        children: [
          for (final filter in const ['Open now', 'Nearby', 'Vegan', 'Quiet'])
            StyledChip(
              label: filter,
              selected: filters.contains(filter),
              onSelected: (isOn) => onChanged(
                isOn ? {...filters, filter} : filters.difference({filter}),
              ),
            ),
        ],
      ),
    ),
  ),
  Demo(
    'Chip that can be removed',
    'Stands for something that somebody has chosen.',
    (context) => Kept(
      _team,
      builder: (people, onChanged) => StyledChipGroup(
        children: [
          for (final name in people)
            StyledChip(
              label: name,
              onDeleted: () => onChanged([...people]..remove(name)),
            ),
          if (people.length < _team.length)
            StyledIconButton(
              icon: const Icon(Icons.undo),
              semanticLabel: 'All again',
              onPressed: () => onChanged(_team),
            ),
        ],
      ),
    ),
  ),
  Demo(
    'Tag',
    'Says what something is. Nobody can tap on it.',
    (context) => const Items([
      StyledTag(label: 'Draft'),
      StyledTag(label: 'New', tone: StyledTone.accent),
      StyledTag(
        label: 'Paid',
        icon: Icon(Icons.check),
        tone: StyledTone.success,
      ),
      StyledTag(label: 'Due today', tone: StyledTone.warning),
      StyledTag(label: 'Failed', tone: StyledTone.error),
    ]),
  ),
  Demo(
    'Badge',
    'A number or a dot that says that there is something new.',
    (context) => Kept(
      3,
      builder: (count, onChanged) => Items([
        StyledBadge(
          count: count,
          semanticLabel: '$count new messages',
          child: const Icon(Icons.mail_outline, size: 28),
        ),
        const StyledBadge(
          tone: StyledTone.success,
          semanticLabel: 'Online',
          child: StyledAvatar(name: 'Ada Lovelace'),
        ),
        StyledButton.secondary(
          onPressed: () => onChanged(count + 1),
          child: const Text('Send one'),
        ),
        StyledButton.plain(
          onPressed: () => onChanged(0),
          child: const Text('Read all'),
        ),
      ]),
    ),
  ),
  Demo(
    'Avatar',
    'The picture of a person, or the first letters of the name.',
    (context) => Items([
      const StyledAvatar(name: 'Ada Lovelace', size: 28),
      const StyledAvatar(name: 'Grace Hopper'),
      StyledAvatar(name: 'Alan Turing', image: _photo),
      const StyledAvatar(
        name: 'Assistant',
        size: 56,
        child: Icon(Icons.auto_awesome),
      ),
    ]),
  ),
  Demo(
    'Avatar group',
    'Everybody who belongs to something.',
    (context) => Kept(
      3,
      builder: (count, onChanged) => Items([
        StyledAvatarGroup(
          avatars: [
            for (final name in _team.take(count)) StyledAvatar(name: name),
          ],
        ),
        StyledButton.secondary(
          onPressed: count == _team.length ? null : () => onChanged(count + 1),
          child: const Text('Invite'),
        ),
        StyledButton.plain(
          onPressed: count == 1 ? null : () => onChanged(count - 1),
          child: const Text('Leave'),
        ),
      ]),
    ),
  ),
];
